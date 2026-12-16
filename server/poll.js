'use strict';
/* 16 дек 2026: опрос «развивать ли Office Dreams дальше» (владелец: «спроси людей в игре и на канале»; текст одобрен им дословно).
 * - пост в канал (CHANNEL) уходит один раз сам, пока идёт опрос: строка резервируется до отправки, поэтому падение,
 *   перезапуск или потерянный ответ не дадут дубля; отказ повторяется через 10, 20, 40… мин, владельцу пишет бот
 *   (не ушёл / ушёл со ссылкой / Telegram не ответил — проверь сам, повторять не буду)
 * - под постом: «👍» (голос в базе, один на аккаунт Telegram, число на кнопке обновляется не чаще раза в минуту)
 *   и «✍️ Написать» (бот просит одно сообщение, до 500 знаков, не больше 3 правок на человека)
 * - в игре: окно с тем же текстом показывается каждому игроку один раз (тот же голос, тот же отзыв)
 * - обычные реакции 👍 на посте тоже считаются (message_reaction_count, бот — админ канала)
 * - владелец: /poll в боте — голоса, сколько из них настоящие игроки, отзывы
 * Отзывы видит только владелец (экранированы). Наружу ничего не пересылается.
 */
const POLL = {
  id: 'od-future-1',
  start: Date.parse('2026-12-16T13:00:00Z'),
  end: Date.parse('2026-12-19T22:00:00Z'), // конец 19 декабря по Киеву
  text: 'Привет! Это Office Dreams. Хотим понять, развивать ли игру дальше. Если хотите, чтобы она жила, нажмите 👍 или напишите, чего вам в ней не хватает. Если откликов не будет, бот станет удобным входом во все проекты yompix. Спасибо, что играете!',
};
const NOTE_MAX = 500, EDITS = 3, WAIT_MS = 30 * 60e3, RETRY_MS = 10 * 60e3, TRIES = 6, LABEL_MS = 60e3;

const inited = new WeakSet();
function init(ctx) {
  if (inited.has(ctx.db)) return;
  ctx.db.raw.exec(`CREATE TABLE IF NOT EXISTS poll_votes (poll TEXT, uid INTEGER, src TEXT, up INTEGER DEFAULT 0, note TEXT, edits INTEGER DEFAULT 0, at INTEGER, PRIMARY KEY (poll, uid));
    CREATE TABLE IF NOT EXISTS poll_post (poll TEXT PRIMARY KEY, status TEXT, msg_id INTEGER, at INTEGER, tries INTEGER DEFAULT 0, err TEXT, react_up INTEGER DEFAULT 0, react_all INTEGER DEFAULT 0, label INTEGER DEFAULT -1);
    CREATE TABLE IF NOT EXISTS poll_seen (poll TEXT, uid INTEGER, at INTEGER, PRIMARY KEY (poll, uid));`);
  inited.add(ctx.db);
}
const esc = (s) => String(s == null ? '' : s).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
const live = (now) => now >= POLL.start && now < POLL.end;
const waiting = new Map(); // uid → до какого времени ждём текст отзыва (после «✍️ Написать»)

function postLink(ctx, msgId) {
  const ch = String(ctx.cfg.channel || '');
  return /^@\w+$/.test(ch) && msgId ? 'https://t.me/' + ch.slice(1) + '/' + msgId : '';
}
function upCount(ctx) {
  init(ctx);
  return ctx.db.get('SELECT COUNT(*) AS n FROM poll_votes WHERE poll=? AND up=1', POLL.id).n;
}
function markup(ctx, n) {
  const row = [{ text: n > 0 ? '👍 ' + n : '👍', callback_data: 'poll:up' }];
  if (ctx.cfg.botUsername) row.push({ text: '✍️ Написать', url: `https://t.me/${ctx.cfg.botUsername}?start=poll` });
  return { inline_keyboard: [row] };
}
async function tellOwner(ctx, text) {
  const ids = [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
  await Promise.all(ids.map((id) => ctx.tg.call('sendMessage', { chat_id: id, text, parse_mode: 'HTML', link_preview_options: { is_disabled: true } }).catch(() => null)));
}

/* один голос «👍» на аккаунт Telegram, откуда бы ни пришёл */
function vote(ctx, uid, src, now) {
  init(ctx);
  if (!live(now)) return 'closed';
  if (!Number.isSafeInteger(uid) || uid <= 0) return 'bad';
  const r = ctx.db.get('SELECT up FROM poll_votes WHERE poll=? AND uid=?', POLL.id, uid);
  if (r && r.up) return 'dup';
  ctx.db.run(`INSERT INTO poll_votes(poll,uid,src,up,at) VALUES(?,?,?,1,?) ON CONFLICT(poll,uid) DO UPDATE SET up=1, at=excluded.at`, POLL.id, uid, src, now);
  return 'ok';
}
// текст отзыва: без управляющих символов, до 500 знаков (по символам, а не половинкам эмодзи), не больше 3 правок
function cleanNote(t) {
  const s = String(t == null ? '' : t).replace(/[\u0000-\u0008\u000b-\u001f\u007f​-‏‪-‮⁦-⁩]/g, '').replace(/\n{3,}/g, '\n\n').trim();
  return Array.from(s).slice(0, NOTE_MAX).join('');
}
function note(ctx, uid, src, text, now) {
  init(ctx);
  if (!live(now)) return 'closed';
  if (!Number.isSafeInteger(uid) || uid <= 0) return 'bad';
  const t = cleanNote(text);
  if (t.length < 2) return 'empty';
  const r = ctx.db.get('SELECT edits FROM poll_votes WHERE poll=? AND uid=?', POLL.id, uid);
  if (r && r.edits >= EDITS) return 'limit';
  ctx.db.run(`INSERT INTO poll_votes(poll,uid,src,note,edits,at) VALUES(?,?,?,?,1,?) ON CONFLICT(poll,uid) DO UPDATE SET note=excluded.note, edits=edits+1, at=excluded.at`, POLL.id, uid, src, t, now);
  return 'ok';
}

/* ---- в игре ---- */
function view(ctx, uid, now) {
  init(ctx);
  if (!live(now)) return { ok: true, poll: null };
  const r = ctx.db.get('SELECT up, note, edits FROM poll_votes WHERE poll=? AND uid=?', POLL.id, uid) || {};
  const seen = !!ctx.db.get('SELECT 1 AS x FROM poll_seen WHERE poll=? AND uid=?', POLL.id, uid);
  return { ok: true, poll: { id: POLL.id, text: POLL.text, up: !!r.up, note: !!r.note, canNote: (r.edits || 0) < EDITS, seen, max: NOTE_MAX } };
}
function act(ctx, uid, body, now) {
  init(ctx);
  const a = String((body && body.act) || '');
  if (a === 'seen') {
    if (live(now)) ctx.db.run('INSERT OR IGNORE INTO poll_seen(poll,uid,at) VALUES(?,?,?)', POLL.id, uid, now);
    return { ok: true };
  }
  if (a === 'up') { const r = vote(ctx, uid, 'game', now); if (r === 'ok') ctx.cache.pollLabel = 1; return { ok: r === 'ok' || r === 'dup', r }; }
  if (a === 'note') { const r = note(ctx, uid, 'game', body && body.note, now); return { ok: r === 'ok', r, err: r === 'ok' ? undefined : r }; }
  return { ok: false, err: 'bad' };
}

/* ---- в боте ---- */
async function onCallback(ctx, q, now) {
  const r = vote(ctx, q.from && q.from.id, 'channel', now);
  await ctx.tg.call('answerCallbackQuery', { callback_query_id: q.id,
    text: r === 'ok' ? 'Спасибо! Голос учтён 👍' : r === 'dup' ? 'Твой голос уже учтён, спасибо!' : r === 'closed' ? 'Опрос закончился, спасибо!' : 'Не получилось, попробуй ещё раз' }).catch(() => null);
  if (r === 'ok') ctx.cache.pollLabel = 1; // число на кнопке обновит tick (не чаще раза в минуту)
}
async function onStart(ctx, m, send, now) {
  if (!live(now)) return send(ctx, m.chat.id, 'Опрос уже закончился. Спасибо, что заглянул!');
  init(ctx);
  const r = ctx.db.get('SELECT edits FROM poll_votes WHERE poll=? AND uid=?', POLL.id, m.from.id);
  if (r && r.edits >= EDITS) return send(ctx, m.chat.id, 'Твой отзыв уже у нас. Спасибо!');
  waiting.set(m.from.id, now + WAIT_MS);
  return send(ctx, m.chat.id, '✍️ Напиши одним сообщением, чего тебе не хватает в Office Dreams (до 500 знаков). Твой ответ прочитает только автор игры.');
}
// обычный текст в личке: отзыв, только если человек сам нажал «✍️ Написать» за последние 30 мин
async function onText(ctx, m, send, now) {
  const until = waiting.get(m.from.id);
  if (!until) return false;
  waiting.delete(m.from.id);
  if (until < now || !m.text) return false;
  const r = note(ctx, m.from.id, 'bot', m.text, now);
  await send(ctx, m.chat.id, r === 'ok' ? '🙏 Спасибо! Записал.' : r === 'limit' ? 'Твой отзыв уже у нас. Спасибо!' : r === 'closed' ? 'Опрос уже закончился. Спасибо!' : 'Пустое сообщение не записал. Нажми «✍️ Написать» под постом ещё раз.');
  return true;
}
function onReactions(ctx, rc) {
  init(ctx);
  const row = ctx.db.get('SELECT msg_id FROM poll_post WHERE poll=?', POLL.id);
  if (!row || !row.msg_id || !rc || !rc.chat || rc.message_id !== row.msg_id) return;
  const ch = String(ctx.cfg.channel || '').replace(/^@/, '').toLowerCase();
  if (String(rc.chat.username || '').toLowerCase() !== ch && String(rc.chat.id) !== String(ctx.cfg.channel)) return;
  let up = 0, all = 0;
  for (const x of rc.reactions || []) { const n = Number(x.total_count) || 0; all += n; if (x.type && x.type.emoji === '👍') up += n; }
  ctx.db.run('UPDATE poll_post SET react_up=?, react_all=? WHERE poll=?', up, all, POLL.id);
}

/* ---- пост в канал ---- */
let busy = false;
async function tick(ctx, now = Date.now()) {
  if (!ctx.cfg.channel || busy) return null;
  busy = true;
  try {
    init(ctx);
    const row = ctx.db.get('SELECT * FROM poll_post WHERE poll=?', POLL.id);
    if (row && row.status === 'sent') { await refreshLabel(ctx, row, now); return null; }
    if (!live(now) || (row && row.status !== 'retry')) return null; // sending / unknown / failed / skip: не повторяем
    if (row && now - row.at < RETRY_MS * 2 ** (row.tries - 1)) return null;
    const tries = (row ? row.tries : 0) + 1;
    ctx.db.run(`INSERT INTO poll_post(poll,status,at,tries) VALUES(?,'sending',?,?) ON CONFLICT(poll) DO UPDATE SET status='sending', at=excluded.at, tries=excluded.tries`, POLL.id, now, tries);
    let r;
    try {
      r = await ctx.tg.call('sendMessage', { chat_id: ctx.cfg.channel, text: POLL.text, link_preview_options: { is_disabled: true }, reply_markup: markup(ctx, upCount(ctx)) });
    } catch (e) { r = { ok: false, description: String(e && e.message) }; }
    if (r && r.ok) {
      const id = (r.result && r.result.message_id) || null;
      ctx.db.run("UPDATE poll_post SET status='sent', msg_id=?, err=NULL, label=? WHERE poll=?", id, upCount(ctx), POLL.id);
      ctx.log && ctx.log('poll: posted in', ctx.cfg.channel, id);
      const link = postLink(ctx, id);
      await tellOwner(ctx, `✅ Опрос опубликован в ${esc(ctx.cfg.channel)}${tries > 1 ? ' (с ' + tries + '-й попытки)' : ''}.${link ? '\n' + link : ''}\n\nИтоги в любой момент: /poll`);
      return id;
    }
    const unknown = !!(r && r.network && /abort/i.test(r.description || ''));
    const st = unknown ? 'unknown' : tries >= TRIES ? 'failed' : 'retry', err = String((r && r.description) || 'no response').slice(0, 300);
    ctx.db.run("UPDATE poll_post SET status=?, err=? WHERE poll=? AND status='sending'", st, err, POLL.id);
    ctx.log && ctx.log('poll: telegram refused', st, err);
    if (st !== 'retry' || tries === 1) await tellOwner(ctx, st === 'unknown' ? '❓ Опрос: Telegram не ответил вовремя. Проверь канал, вышел ли пост; повторять не буду, чтобы не было дубля.'
      : st === 'failed' ? `❌ Опрос так и не ушёл в канал: ${esc(err)}` : `⚠️ Опрос не ушёл в канал: ${esc(err)}\nПопробую ещё через 10 минут и напишу, когда выйдет.`);
    return null;
  } finally { busy = false; }
}
// число на кнопке «👍 N»: правим пост не чаще раза в минуту и только когда число изменилось
async function refreshLabel(ctx, row, now) {
  if (!ctx.cache.pollLabel || !row.msg_id || (ctx.cache.pollLabelAt && now - ctx.cache.pollLabelAt < LABEL_MS)) return;
  const n = upCount(ctx);
  ctx.cache.pollLabel = 0; ctx.cache.pollLabelAt = now;
  if (n === row.label) return;
  const r = await ctx.tg.call('editMessageReplyMarkup', { chat_id: ctx.cfg.channel, message_id: row.msg_id, reply_markup: markup(ctx, n) }).catch(() => null);
  if (r && r.ok) ctx.db.run('UPDATE poll_post SET label=? WHERE poll=?', n, POLL.id);
}

/* ---- владельцу: /poll ---- */
function report(ctx, now) {
  init(ctx);
  const p = ctx.db.get('SELECT * FROM poll_post WHERE poll=?', POLL.id) || {};
  const by = (src) => ctx.db.get('SELECT COUNT(*) AS n FROM poll_votes WHERE poll=? AND up=1 AND src=?', POLL.id, src).n;
  const up = upCount(ctx);
  // «настоящие игроки» — голос с аккаунта, который открывал игру за последние 30 дней до опроса или во время него
  const players = ctx.db.get('SELECT COUNT(*) AS n FROM poll_votes v JOIN users u ON u.id=v.uid WHERE v.poll=? AND v.up=1 AND u.deleted=0 AND u.last_seen>?', POLL.id, POLL.start - 30 * 86400e3).n;
  const notes = ctx.db.all('SELECT v.uid, v.src, v.note, v.at, u.name, u.username FROM poll_votes v LEFT JOIN users u ON u.id=v.uid WHERE v.poll=? AND v.note IS NOT NULL ORDER BY v.at DESC LIMIT 15', POLL.id);
  const nNotes = ctx.db.get('SELECT COUNT(*) AS n FROM poll_votes WHERE poll=? AND note IS NOT NULL', POLL.id).n;
  const seen = ctx.db.get('SELECT COUNT(*) AS n FROM poll_seen WHERE poll=?', POLL.id).n;
  const link = postLink(ctx, p.msg_id);
  const st = p.status === 'sent' ? '✅ в канале' + (link ? ' ' + link : '') : p.status === 'retry' ? '⚠️ не ушёл, повторю: ' + esc(p.err || '') : p.status ? esc(p.status) + (p.err ? ': ' + esc(p.err) : '') : now < POLL.start ? 'ещё не начался' : 'ещё не опубликован (бот должен быть админом канала)';
  const left = POLL.end - now;
  const lines = [
    '📊 <b>Опрос Office Dreams</b>',
    `Пост: ${st}`,
    left > 0 ? `Осталось: ${Math.floor(left / 86400e3)} д ${Math.floor((left % 86400e3) / 3600e3)} ч (до 19 дек)` : '⏹ Опрос закончен',
    '',
    `👍 Голосов: <b>${up}</b> (кнопка в канале ${by('channel')}, в игре ${by('game')})`,
    `   из них игроков: <b>${players}</b>`,
    `👍 Реакций на посте: ${p.react_up || 0} (всех реакций ${p.react_all || 0})`,
    `✍️ Отзывов: <b>${nNotes}</b> · окно в игре видели: ${seen}`,
  ];
  if (notes.length) {
    lines.push('', '<b>Последние отзывы:</b>');
    for (const n of notes) lines.push(`• ${esc(n.name || '?')}${n.username ? ' @' + esc(n.username) : ''} <code>${n.uid}</code> (${n.src === 'game' ? 'игра' : 'бот'}):\n  ${esc(n.note)}`);
  }
  lines.push('', 'Комментарии под постом (если они включены в канале) читай в самом канале — бот их не видит.');
  return lines.join('\n').slice(0, 4000);
}

module.exports = { POLL, tick, vote, note, view, act, onCallback, onStart, onText, onReactions, report, cleanNote, _waiting: waiting };
