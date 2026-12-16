'use strict';
const L7 = require('./lang7.js');
/* 16 дек (владелец: «свою систему как у Facebook и Steam в одной моей сети… писать людям… кидать друг другу звёзды»):
   общение на сайте студии yompix.github.io/studio, раздел «Друзья» (#social). Аккаунты — те же, что в site.js.
   - Профили людей, поиск по нику, друзья (заявка → принять), блок.
   - Личные сообщения: опрос раз в несколько секунд (/api/site/s/poll), без WebSocket — переживает мобильный интернет.
   - Лента: посты, лайки, комментарии; вкладки «Друзья» и «Все».
   - Подарки в чате: звёзды Telegram передавать между людьми нельзя (правила Telegram Stars), поэтому дарится предмет
     профиля из магазина: платит баланс дарящего (site_ledger kind='gift'), предмет — Telegram получателя (site_items, цена 0).
     Подарок не возвращается в звёзды и не выводится. Плюс кнопка «Подарок в Telegram» — профиль человека в Telegram,
     где он сам дарит подарок Telegram (только если получатель разрешил показывать свой Telegram).
   - Анонимно (владелец 16 дек: «реально анонимно, а не как ТГ»): для общения не нужны Telegram, почта или телефон — только ник.
     Личные сообщения шифруются в браузере (WebCrypto: ECDH P-256 + AES-GCM, ключ на устройстве человека). Сервер хранит
     только шифр (site_msgs.box) и кому/от кого/когда — без этого не доставить. Ни владелец, ни сервер текст не читают.
     IP сайт не пишет. Посты и комментарии в ленте — публичные, не шифруются.
   - Вход в общение — ключ шифрования (site_ekeys) + «работа» браузера (~1–3 с, sha256 с 18 нулевыми битами), чтобы
     нельзя было наштамповать тысячи аккаунтов. Лимиты; новые аккаунты (младше суток) — меньше новых чатов в день.
   - Жалобы: на сообщение — жалующийся сам открывает серверу ключ ЭТОГО одного сообщения (сервер проверяет, что оно
     настоящее). 3 разных человека скрывают пост/комментарий, 5 разных за 7 дней — человек молчит 24 ч; в счёт идут только
     аккаунты старше суток. Владельцу — в бота с командами
     /sban id [дней], /sunban id, /shide post|comment|msg id, /sshow post|comment id.
   - Уведомления в бота о новом сообщении, заявке, подарке (если человек давно не заходил; не чаще раза в 10 мин).
   - Защита (владелец 16 дек: «обезопасить пользователей от любых плохих сценариев»):
     · ник, похожий на администрацию/студию/Telegram или с русскими и латинскими буквами в одном слове, не принимается
       (site.js nickBad); значок администратора ставит только сервер;
     · незнакомому — не больше 3 сообщений, пока он не ответит (err 'wait'); заявок в друзья 60/20 в день, не больше 200 ждущих;
     · исчезающие сообщения: таймер на пару (site_dmttl, 1 ч / 1 день / 7 дней), site_msgs.exp, sweep() удаляет строки;
     · текст разобранных жалоб стирается через 90 дней;
     · в браузере: код безопасности (сверить ключи), предупреждение и запрет писать при смене ключа собеседника,
       PIN на ключ устройства (PBKDF2 600 000) с автоблокировкой. */
const ID_RE = /^[A-Za-z0-9_-]{12}$/;
const NUM_RE = /^\d{1,12}$/;
const DAY = 24 * 3600e3;
const SITE_URL = 'https://yompix.github.io/studio/#social';

function ensure(ctx) {
  if (ctx.socialReady) return;
  ctx.db.raw.exec(`CREATE TABLE IF NOT EXISTS site_friends (a TEXT NOT NULL, b TEXT NOT NULL, state TEXT NOT NULL, ts INTEGER, PRIMARY KEY(a, b));
    CREATE INDEX IF NOT EXISTS site_friends_b ON site_friends(b, state);
    CREATE TABLE IF NOT EXISTS site_blocks (acc TEXT NOT NULL, other TEXT NOT NULL, ts INTEGER, PRIMARY KEY(acc, other));
    CREATE TABLE IF NOT EXISTS site_msgs (id INTEGER PRIMARY KEY AUTOINCREMENT, fr TEXT NOT NULL, too TEXT NOT NULL, box TEXT, gift TEXT, ts INTEGER, seen INTEGER DEFAULT 0, hidden INTEGER DEFAULT 0);
    CREATE TABLE IF NOT EXISTS site_ekeys (acc TEXT PRIMARY KEY, pk TEXT NOT NULL, ts INTEGER);
    CREATE INDEX IF NOT EXISTS site_msgs_to ON site_msgs(too, id);
    CREATE INDEX IF NOT EXISTS site_msgs_pair ON site_msgs(fr, too, id);
    CREATE TABLE IF NOT EXISTS site_posts (id INTEGER PRIMARY KEY AUTOINCREMENT, acc TEXT NOT NULL, text TEXT, ts INTEGER, hidden INTEGER DEFAULT 0);
    CREATE INDEX IF NOT EXISTS site_posts_acc ON site_posts(acc, id);
    CREATE TABLE IF NOT EXISTS site_likes (post INTEGER NOT NULL, acc TEXT NOT NULL, ts INTEGER, PRIMARY KEY(post, acc));
    CREATE TABLE IF NOT EXISTS site_comments (id INTEGER PRIMARY KEY AUTOINCREMENT, post INTEGER NOT NULL, acc TEXT NOT NULL, text TEXT, ts INTEGER, hidden INTEGER DEFAULT 0);
    CREATE INDEX IF NOT EXISTS site_comments_post ON site_comments(post, id);
    CREATE TABLE IF NOT EXISTS site_sreports (id INTEGER PRIMARY KEY AUTOINCREMENT, fr TEXT NOT NULL, kind TEXT NOT NULL, ref TEXT NOT NULL, who TEXT, why TEXT, ts INTEGER);
    CREATE UNIQUE INDEX IF NOT EXISTS site_sreports_one ON site_sreports(fr, kind, ref);
    CREATE INDEX IF NOT EXISTS site_sreports_who ON site_sreports(who, ts);
    CREATE TABLE IF NOT EXISTS site_sban (acc TEXT PRIMARY KEY, until INTEGER, why TEXT, ts INTEGER);
    CREATE TABLE IF NOT EXISTS site_sadmin (acc TEXT PRIMARY KEY, ts INTEGER);
    CREATE TABLE IF NOT EXISTS site_social (acc TEXT PRIMARY KEY, notify INTEGER DEFAULT 1, show_tg INTEGER DEFAULT 0, seen INTEGER DEFAULT 0, pinged INTEGER DEFAULT 0, who INTEGER DEFAULT 0);`);
  // IP при создании аккаунта больше не храним (анонимность): стираем то, что успело записаться раньше
  ctx.db.run("UPDATE site_accounts SET ip='' WHERE ip NOT IN ('', 'tg', 'google', 'mail')");
  for (const c of ['text TEXT', 'done INTEGER DEFAULT 0']) { try { ctx.db.raw.exec('ALTER TABLE site_sreports ADD COLUMN ' + c); } catch {} }
  try { ctx.db.raw.exec("ALTER TABLE site_social ADD COLUMN lang TEXT DEFAULT ''"); } catch {}   // 16 дек: язык сайта — уведомления в бота на нём   // текст, который открыл жалобщик; «разобрано»
  // исчезающие сообщения: exp — когда стереть с сервера; таймер — на пару людей (ставит любой из двух)
  try { ctx.db.raw.exec('ALTER TABLE site_msgs ADD COLUMN exp INTEGER'); } catch {}
  try { ctx.db.raw.exec('ALTER TABLE site_social ADD COLUMN show_games INTEGER DEFAULT 1'); } catch {}   // 16 дек: игры студии в профиле (можно выключить)
  ctx.db.raw.exec(`CREATE INDEX IF NOT EXISTS site_msgs_exp ON site_msgs(exp) WHERE exp IS NOT NULL;
    CREATE TABLE IF NOT EXISTS site_dmttl (a TEXT NOT NULL, b TEXT NOT NULL, ttl INTEGER NOT NULL, by TEXT, ts INTEGER, PRIMARY KEY(a, b));`);
  ctx.socialReady = true;
}

const S = () => require('./site.js');
const esc = (x) => String(x).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
const clean = (s, n) => String(s || '').replace(/[\u0000-\u0008\u000b-\u001f\u007f​-‏‪-‮⁦-⁩]/g, '').replace(/\n{3,}/g, '\n\n').trim().slice(0, n);

// публичное — то, что можно показывать чужим (без почты, без Telegram id)
const BAD_PUBLIC = ['18+', 'казино/ставки', 'реклама/деньги'];
function badWords(text, names) {
  const BAD = require('./sitegames.js').BAD || [];
  const out = BAD.filter(([n, re]) => names.includes(n) && re.test(text)).map(([n]) => n);
  if (/(.)\1{9,}/u.test(text)) out.push('спам');
  return out;
}

const acct = (ctx, id) => (ID_RE.test(id || '') ? ctx.db.get('SELECT * FROM site_accounts WHERE id=?', id) : null);
// ключ шифрования есть — значит браузер прошёл «работу» и может общаться (Telegram/почта не нужны)
const keyOf = (ctx, acc) => { const r = ctx.db.get('SELECT pk FROM site_ekeys WHERE acc=?', acc); return r ? r.pk : ''; };
const verified = (ctx, a) => !!keyOf(ctx, a.id);
// администраторы «Друзей»: значок ставит только сервер (по id аккаунта, а он привязан к ключу) — ником его не подделать.
// Назначает владелец в боте: /sadmin id. Читать чужие переписки админ не может — их ключей нет ни у кого, кроме двоих.
const isAdmin = (ctx, acc) => !!acc && (String(process.env.SOCIAL_ADMIN || '').split(',').map((x) => x.trim()).includes(acc) || !!ctx.db.get('SELECT 1 AS x FROM site_sadmin WHERE acc=?', acc));
const admins = (ctx) => [...new Set(String(process.env.SOCIAL_ADMIN || '').split(',').map((x) => x.trim()).filter(Boolean).concat(ctx.db.all('SELECT acc FROM site_sadmin ORDER BY ts').map((r) => r.acc)))];
const settings = (ctx, acc) => ctx.db.get('SELECT * FROM site_social WHERE acc=?', acc) || { acc, notify: 1, show_tg: 0, seen: 0, pinged: 0, who: 0, show_games: 1 };
/* 16 дек (владелец: «это же моя большая экосистема… чтоб всё работало цельно»): в профиле «Друзей» — игры и программы студии
   из библиотеки сайта (то же, что на вкладке «Библиотека»), уровень и значки. Игры авторов (u-…) не показываем. Можно выключить. */
const gamesOf = (ctx, r) => {
  if (settings(ctx, r.id).show_games === 0) return null;
  let d = {}; try { d = JSON.parse(r.data || '{}') || {}; } catch {}
  const own = Array.isArray(d.own) ? d.own : [], seen = Array.isArray(d.seen) ? d.seen : [];
  return { own: own.filter((x) => typeof x === 'string' && /^[a-z0-9_-]{1,32}$/.test(x)).slice(0, 12), badges: (Array.isArray(d.badges) ? d.badges : []).filter((x) => /^[a-z]{2,16}$/.test(x)).slice(0, 30), seen: seen.length };
};
const B64 = /^[A-Za-z0-9_-]+$/;
const b64 = (v, min, max) => typeof v === 'string' && v.length >= min && v.length <= max && B64.test(v);
const POW_BITS = Math.min(24, +process.env.SOCIAL_POW_BITS || 18);   // тесты ставят меньше
function powOk(acc, pk, nonce) {
  if (typeof nonce !== 'string' || !/^[0-9a-z]{1,16}$/.test(nonce)) return false;
  const h = require('crypto').createHash('sha256').update('yomp:' + acc + ':' + pk + ':' + nonce).digest();
  let bits = 0;
  for (const byte of h) { if (byte === 0) { bits += 8; continue; } bits += Math.clz32(byte) - 24; break; }
  return bits >= POW_BITS;
}
const TTLS = [0, 3600, 86400, 7 * 86400];   // исчезающие: выкл, час, сутки, неделя (секунды)
const pairOf = (x, y) => (x < y ? [x, y] : [y, x]);
const ttlOf = (ctx, x, y) => ctx.db.get('SELECT ttl, by, ts FROM site_dmttl WHERE a=? AND b=?', ...pairOf(x, y)) || { ttl: 0, by: '', ts: 0 };
const expFor = (ctx, x, y, now) => { const t = ttlOf(ctx, x, y).ttl; return t ? now + t * 1000 : null; };
// уборка: исчезнувшие сообщения стираем с сервера; текст разобранных жалоб — через 90 дней
function sweep(ctx, now) {
  if (now - (ctx.socialSwept || 0) < 10e3) return;
  ctx.socialSwept = now;
  ctx.db.run('DELETE FROM site_msgs WHERE exp IS NOT NULL AND exp<?', now);
  ctx.db.run('UPDATE site_sreports SET text=NULL WHERE done=1 AND text IS NOT NULL AND ts<?', now - 90 * DAY);
}
/* 16 дек (владелец: «чтоб не могли создавать белеберду…»): спам в ленте.
   Тот же текст ещё раз от себя за сутки, или один и тот же текст от трёх разных аккаунтов за 6 часов — нельзя (err 'dup').
   Ссылки: аккаунт младше суток — без ссылок, дальше не больше 2 в посте и 1 в комментарии (err 'links'). */
const LINK_RE = /(https?:\/\/|www\.|t\.me\/|\b[a-z0-9-]+\.(com|ru|net|org|io|xyz|top|me|ly|gg|ua|su|info|biz|site|online|shop|link|click|app|dev|pro|cc|tk|ml|ga|cf|gq|to|co|live|win|bet|vip|fun|store)\b)/gi;
const linkCount = (t) => (String(t).match(LINK_RE) || []).length;
const sameText = (t) => String(t).toLowerCase().normalize('NFKD').replace(/[^\p{L}\p{N}]/gu, '').slice(0, 300);
function spamCheck(ctx, a, text, table, maxLinks) {
  const k = sameText(text), now = Date.now();
  if (k.length >= 4) {
    const mine = ctx.db.all(`SELECT text FROM ${table} WHERE acc=? AND ts>? ORDER BY id DESC LIMIT 20`, a.id, now - DAY);
    if (mine.some((r) => sameText(r.text) === k)) return 'dup';
    const others = ctx.db.all(`SELECT acc, text FROM ${table} WHERE acc<>? AND ts>? ORDER BY id DESC LIMIT 300`, a.id, now - 6 * 3600e3);
    if (k.length >= 12 && new Set(others.filter((r) => sameText(r.text) === k).map((r) => r.acc)).size >= 2) return 'dup';
  }
  const n = linkCount(text);
  if (n && !OLD(ctx, a.id) && !isAdmin(ctx, a.id)) return 'links';
  if (n > maxLinks && !isAdmin(ctx, a.id)) return 'links';
  return null;
}
const OLD = (ctx, acc) => { const r = ctx.db.get('SELECT created FROM site_accounts WHERE id=?', acc); return !!r && Date.now() - (r.created || 0) >= DAY; };
// box — шифр сообщения: c (текст AES-GCM), iv, w (ключ сообщения, завёрнутый общим ключом ECDH), wiv
function boxIn(x) {
  if (!x || typeof x !== 'object') return null;
  if (!b64(x.c, 22, 2800) || !b64(x.iv, 16, 16) || !b64(x.w, 64, 64) || !b64(x.wiv, 16, 16)) return null;
  return { c: x.c, iv: x.iv, w: x.w, wiv: x.wiv };
}
async function openWith(box, k) {   // жалоба: проверить ключ одного сообщения и достать текст
  try {
    const B = (v) => Buffer.from(v, 'base64url');
    const key = await globalThis.crypto.subtle.importKey('raw', B(k), 'AES-GCM', false, ['decrypt']);
    const out = await globalThis.crypto.subtle.decrypt({ name: 'AES-GCM', iv: B(box.iv) }, key, B(box.c));
    return new TextDecoder().decode(out);
  } catch { return null; }
}
function banOf(ctx, acc) {
  const b = ctx.db.get('SELECT * FROM site_sban WHERE acc=?', acc);
  return b && (!b.until || b.until > Date.now()) ? b : null;
}
const blocked = (ctx, x, y) => !!ctx.db.get('SELECT 1 AS x FROM site_blocks WHERE (acc=? AND other=?) OR (acc=? AND other=?)', x, y, y, x);
function friendState(ctx, me, other) {
  const out = ctx.db.get('SELECT state FROM site_friends WHERE a=? AND b=?', me, other), inn = ctx.db.get('SELECT state FROM site_friends WHERE a=? AND b=?', other, me);
  if (out && out.state === 'ok') return 'ok';
  if (out) return 'out';
  if (inn && inn.state === 'req') return 'in';
  return '';
}
function tgName(ctx, r) {
  if (!r.tg || !settings(ctx, r.id).show_tg) return '';
  const u = ctx.db.get('SELECT username FROM users WHERE id=?', r.tg);
  return u && /^[A-Za-z0-9_]{4,32}$/.test(u.username || '') ? u.username : '';
}
function pub(ctx, r, me) {
  if (!r) return null;
  let d = {}; try { d = JSON.parse(r.data || '{}') || {}; } catch {}
  const nk = r.nick && !isAdmin(ctx, r.id) && S().nickBad && S().nickBad(r.nick) ? '' : r.nick || '';   // ник «под администрацию», заданный до проверки, не показываем
  return { id: r.id, nick: nk, seed: r.id.slice(0, 6), xp: r.xp || 0, eq: S().equipOf ? S().equipOf(ctx, r) : {}, sup: !!r.tg && S().supStars(ctx, r.tg) > 0,
    badges: Array.isArray(d.badges) ? d.badges.slice(0, 30) : [], own: Array.isArray(d.own) ? d.own.slice(0, 60) : [],
    tg: tgName(ctx, r), gift: !!r.tg, pk: keyOf(ctx, r.id), fr: me && me !== r.id ? friendState(ctx, me, r.id) : '', me: me === r.id, admin: isAdmin(ctx, r.id) };
}
const pubBy = (ctx, id, me) => pub(ctx, acct(ctx, id), me);

// ---------- уведомления в бота ----------
function langOf(ctx, tg) {
  const u = ctx.db.get('SELECT lang FROM users WHERE id=?', tg), l = (u && u.lang) || '';
  return l === 'uk' ? 1 : ['ru', 'be', 'kk', 'ky', 'uz', 'tg', 'tk', 'hy', 'az'].includes(l) ? 0 : l ? 2 : 0;
}
function ping(ctx, to, kind, from, text) {
  try {
    const r = acct(ctx, to);
    if (!r || !r.tg || !ctx.tg) return;
    const s = settings(ctx, to), now = Date.now();
    if (!s.notify || now - (s.seen || 0) < 3 * 60e3 || now - (s.pinged || 0) < 10 * 60e3) return;   // сидит на сайте или уже звали недавно
    ctx.db.run('INSERT INTO site_social(acc,pinged) VALUES(?,?) ON CONFLICT(acc) DO UPDATE SET pinged=excluded.pinged', to, now);
    const u = ctx.db.get('SELECT lang FROM users WHERE id=?', r.tg), lc = s.lang || (u && u.lang) || 'ru';
    const P = (a) => L7.pick(a, lc), nick = esc((from && from.nick) || P(['Игрок', 'Гравець', 'Player', 'Jugador', 'Jogador', 'Spieler', 'Joueur', 'Gracz', 'Oyuncu', 'Giocatore']));
    const b = '<b>' + nick + '</b>';
    const head = P({
      msg: ['💬 <b>Новое сообщение</b> на сайте YOMP от ' + nick, '💬 <b>Нове повідомлення</b> на сайті YOMP від ' + nick, '💬 <b>New message</b> on YOMP from ' + nick, '💬 <b>Nuevo mensaje</b> en YOMP de ' + nick,
        '💬 <b>Nova mensagem</b> no YOMP de ' + nick, '💬 <b>Neue Nachricht</b> auf YOMP von ' + nick, '💬 <b>Nouveau message</b> sur YOMP de ' + nick, '💬 <b>Nowa wiadomość</b> na YOMP od ' + nick, '💬 YOMP’ta ' + nick + ' kişisinden <b>yeni mesaj</b>', '💬 <b>Nuovo messaggio</b> su YOMP da ' + nick],
      req: ['👋 ' + b + ' хочет дружить с тобой на сайте YOMP', '👋 ' + b + ' хоче дружити з тобою на сайті YOMP', '👋 ' + b + ' wants to be friends on YOMP', '👋 ' + b + ' quiere ser tu amigo en YOMP',
        '👋 ' + b + ' quer ser seu amigo no YOMP', '👋 ' + b + ' möchte auf YOMP mit dir befreundet sein', '👋 ' + b + ' veut être ton ami sur YOMP', '👋 ' + b + ' chce dodać cię do znajomych na YOMP', '👋 ' + b + ' YOMP’ta seninle arkadaş olmak istiyor', '👋 ' + b + ' vuole essere tuo amico su YOMP'],
      gift: ['🎁 ' + b + ' подарил тебе предмет на сайте YOMP', '🎁 ' + b + ' подарував тобі предмет на сайті YOMP', '🎁 ' + b + ' sent you a gift on YOMP', '🎁 ' + b + ' te envió un regalo en YOMP',
        '🎁 ' + b + ' te enviou um presente no YOMP', '🎁 ' + b + ' hat dir auf YOMP ein Geschenk geschickt', '🎁 ' + b + ' t’a envoyé un cadeau sur YOMP', '🎁 ' + b + ' wysłał(a) ci prezent na YOMP', '🎁 ' + b + ' sana YOMP’ta bir hediye gönderdi', '🎁 ' + b + ' ti ha inviato un regalo su YOMP'],
    }[kind]);
    const body = text ? '\n\n' + esc(clean(text, 120)) : '';
    const off = '\n\n<i>' + P(['Выключить такие сообщения — на сайте: Друзья → Настройки.', 'Вимкнути такі повідомлення — на сайті: Друзі → Налаштування.', 'Turn these off on the site: Friends → Settings.',
      'Desactívalos en el sitio: Amigos → Ajustes.', 'Desative no site: Amigos → Configurações.', 'Abschalten auf der Website: Freunde → Einstellungen.', 'Désactive-les sur le site : Amis → Réglages.',
      'Wyłączysz to na stronie: Znajomi → Ustawienia.', 'Sitede kapat: Arkadaşlar → Ayarlar.', 'Disattivali sul sito: Amici → Impostazioni.']) + '</i>';
    ctx.tg.call('sendMessage', { chat_id: r.tg, text: head + body + off, parse_mode: 'HTML', disable_web_page_preview: true,
      reply_markup: { inline_keyboard: [[{ text: P(['Открыть', 'Відкрити', 'Open', 'Abrir', 'Abrir', 'Öffnen', 'Ouvrir', 'Otwórz', 'Aç', 'Apri']), url: SITE_URL }]] } }).catch(() => null);
  } catch (e) { console.error('[social] ping', e.message); }
}
function toOwner(ctx, text) {
  const to = [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
  if (ctx.tg) Promise.all(to.map((id) => ctx.tg.call('sendMessage', { chat_id: id, text, parse_mode: 'HTML', disable_web_page_preview: true }).catch(() => null))).catch(() => null);
}

// ---------- лента ----------
function postView(ctx, p, me) {
  return { id: p.id, by: pubBy(ctx, p.acc, me), text: p.text || '', ts: p.ts,
    likes: ctx.db.get('SELECT COUNT(*) AS n FROM site_likes WHERE post=?', p.id).n,
    liked: !!(me && ctx.db.get('SELECT 1 AS x FROM site_likes WHERE post=? AND acc=?', p.id, me)),
    comments: ctx.db.get('SELECT COUNT(*) AS n FROM site_comments WHERE post=? AND hidden=0', p.id).n, mine: p.acc === me };
}
const hiddenAccs = (ctx, me) => {
  const now = Date.now(), set = new Set(ctx.db.all('SELECT acc FROM site_sban WHERE until IS NULL OR until>?', now).map((r) => r.acc));
  if (me) for (const r of ctx.db.all('SELECT acc, other FROM site_blocks WHERE acc=? OR other=?', me, me)) set.add(r.acc === me ? r.other : r.acc);
  return set;
};
function feed(ctx, me, tab, before, by) {
  const hide = hiddenAccs(ctx, me), lim = 20, out = [];
  let rows;
  const b = NUM_RE.test(String(before || '')) ? +before : 1e15;
  if (by) rows = ctx.db.all('SELECT * FROM site_posts WHERE acc=? AND hidden=0 AND id<? ORDER BY id DESC LIMIT 60', by, b);
  else if (tab === 'friends' && me) rows = ctx.db.all("SELECT * FROM site_posts WHERE hidden=0 AND id<? AND (acc=? OR acc IN (SELECT b FROM site_friends WHERE a=? AND state='ok')) ORDER BY id DESC LIMIT 80", b, me, me);
  else rows = ctx.db.all('SELECT * FROM site_posts WHERE hidden=0 AND id<? ORDER BY id DESC LIMIT 80', b);
  for (const p of rows) { if (hide.has(p.acc) && p.acc !== me) continue; out.push(postView(ctx, p, me)); if (out.length >= lim) break; }
  return { ok: true, posts: out, more: out.length >= lim };
}

// ---------- жалобы ----------
async function report(ctx, a, kind, ref, why, k, rl) {
  let who = null, text = '';
  if (kind === 'user') { const r = acct(ctx, ref); if (!r) return 'bad'; who = r.id; }
  else if (kind === 'post') { const r = NUM_RE.test(ref) && ctx.db.get('SELECT * FROM site_posts WHERE id=?', +ref); if (!r) return 'bad'; who = r.acc; text = r.text; }
  else if (kind === 'comment') { const r = NUM_RE.test(ref) && ctx.db.get('SELECT * FROM site_comments WHERE id=?', +ref); if (!r) return 'bad'; who = r.acc; text = r.text; }
  else if (kind === 'msg') {   // жаловаться можно только на сообщение, которое пришло тебе
    const r = NUM_RE.test(ref) && ctx.db.get('SELECT * FROM site_msgs WHERE id=?', +ref);
    if (!r || r.too !== a.id) return 'bad'; who = r.fr;
    if (r.box) {   // текст видит только тот, кто открыл ключ этого сообщения; ключ сервер не хранит
      let box = null; try { box = JSON.parse(r.box); } catch {}
      text = box && b64(k, 43, 43) ? await openWith(box, k) : null;
      if (text == null) return 'key';
    }
  } else return 'bad';
  if (who === a.id) return 'self';
  const now = Date.now();
  if (ctx.db.run('INSERT OR IGNORE INTO site_sreports(fr,kind,ref,who,why,ts,text) VALUES(?,?,?,?,?,?,?)', a.id, kind, String(ref), who, clean(why, 200), now, kind === 'msg' ? clean(text || '', 500) : null).changes === 0) return null;
  // в счёт автоматики — только аккаунты старше суток (новые штампуются быстро)
  const old = (rows) => rows.filter((x) => OLD(ctx, x.fr)).length;
  const n = old(ctx.db.all('SELECT DISTINCT fr FROM site_sreports WHERE kind=? AND ref=?', kind, String(ref)));
  const nWho = old(ctx.db.all('SELECT DISTINCT fr FROM site_sreports WHERE who=? AND ts>?', who, now - 7 * DAY));
  const notes = [];
  if ((kind === 'post' || kind === 'comment') && n >= 3) {
    ctx.db.run(`UPDATE site_${kind === 'post' ? 'posts' : 'comments'} SET hidden=2 WHERE id=? AND hidden=0`, +ref);
    notes.push('скрыто автоматически (3 жалобы)');
  }
  if (nWho >= 5 && !banOf(ctx, who)) {
    ctx.db.run('INSERT INTO site_sban(acc,until,why,ts) VALUES(?,?,?,?) ON CONFLICT(acc) DO UPDATE SET until=excluded.until, why=excluded.why, ts=excluded.ts', who, now + DAY, 'auto: 5 жалоб', now);
    notes.push('автор молчит 24 ч (5 жалоб за неделю)');
  }
  // 16 дек: владельцу — первая жалоба на это и когда сработала автоматика; поток жалоб не заваливает бота
  const first = ctx.db.get('SELECT COUNT(*) AS c FROM site_sreports WHERE kind=? AND ref=?', kind, String(ref)).c === 1;
  if (!notes.length && (!first || (rl && !rl(ctx, 'srepown', 60, 3600e3)))) return null;
  const w = acct(ctx, who) || {};
  toOwner(ctx, `🚩 <b>Жалоба на сайте</b> · ${esc(kind)} ${esc(ref)}\nНа: <b>${esc(w.nick || 'без ника')}</b> (<code>${esc(who)}</code>)\n` +
    (text ? 'Текст: ' + esc(clean(text, 300)) + '\n' : '') + (why ? 'Причина: ' + esc(clean(why, 200)) + '\n' : '') + (notes.length ? '⚙️ ' + notes.join('; ') + '\n' : '') +
    `\nЗаблокировать: <code>/sban ${esc(who)} 7</code>` + (kind === 'post' || kind === 'comment' || kind === 'msg' ? `\nСкрыть: <code>/shide ${kind} ${esc(ref)}</code>` : ''));
  return null;
}

// команды владельца в боте (server/bot.js)
function moderate(ctx, name, arg) {
  S().ensure(ctx); ensure(ctx);
  const [x, y] = String(arg || '').trim().split(/\s+/), now = Date.now();
  if (name === 'sban') {
    if (!acct(ctx, x)) return 'Формат: /sban id [дней] (id из жалобы). Без дней — навсегда.';
    const days = NUM_RE.test(y || '') ? Math.min(3650, +y) : 0;
    ctx.db.run('INSERT INTO site_sban(acc,until,why,ts) VALUES(?,?,?,?) ON CONFLICT(acc) DO UPDATE SET until=excluded.until, why=excluded.why, ts=excluded.ts', x, days ? now + days * DAY : null, 'owner', now);
    return 'Готово: ' + x + ' не может писать и выкладывать ' + (days ? days + ' дн.' : 'навсегда') + ', его посты скрыты. Вернуть: /sunban ' + x;
  }
  if (name === 'sadmin') {
    if (!acct(ctx, x)) return 'Формат: /sadmin id. Свой id видно на сайте: Друзья → Настройки.';
    ctx.db.run('INSERT OR IGNORE INTO site_sadmin(acc,ts) VALUES(?,?)', x, now);
    return 'Готово: ' + x + ' — администратор (значок на сайте, раздел «Жалобы», ему пишут через «Написать администрации»). Снять: /sunadmin ' + x;
  }
  if (name === 'sunadmin') return ctx.db.run('DELETE FROM site_sadmin WHERE acc=?', x || '').changes ? 'Больше не администратор.' : 'Он и не был администратором.';
  if (name === 'sunban') return ctx.db.run('DELETE FROM site_sban WHERE acc=?', x || '').changes ? 'Снова может писать.' : 'Он и не был заблокирован.';
  if (name === 'shide' || name === 'sshow') {
    const t = { post: 'site_posts', comment: 'site_comments', msg: 'site_msgs' }[x];
    if (!t || !NUM_RE.test(y || '')) return 'Формат: /' + name + ' post|comment|msg номер';
    return ctx.db.run(`UPDATE ${t} SET hidden=? WHERE id=?`, name === 'shide' ? 1 : 0, +y).changes ? (name === 'shide' ? 'Скрыто. Вернуть: /sshow ' + x + ' ' + y : 'Снова видно.') : 'Не нашёл.';
  }
  return null;
}

// ---------- запросы сайта ----------
async function handle(ctx, req, res, p, url, ip, send, body, auth, rl) {
  if (!p.startsWith('/api/site/s/')) return false;
  ensure(ctx);
  const now = Date.now(), q = (k) => String(url.searchParams.get(k) || '');
  sweep(ctx, now);
  const opt = req.headers.authorization ? auth(ctx, req) : null;

  // публичное: профиль и лента (без входа видно, писать нельзя)
  let m = /^\/api\/site\/s\/u\/([A-Za-z0-9_-]{12})$/.exec(p);
  if (m && req.method === 'GET') {
    const r = acct(ctx, m[1]);
    if (!r) return send(404, { ok: false, err: 'none' });
    const me = opt && opt.id, bl = me && blocked(ctx, me, r.id);
    return send(200, { ok: true, user: pub(ctx, r, me), lib: bl ? null : gamesOf(ctx, r), blocked: !!bl, iBlocked: !!(me && ctx.db.get('SELECT 1 AS x FROM site_blocks WHERE acc=? AND other=?', me, r.id)),
      friends: ctx.db.get("SELECT COUNT(*) AS n FROM site_friends WHERE a=? AND state='ok'", r.id).n, banned: !!banOf(ctx, r.id),
      posts: bl || banOf(ctx, r.id) ? [] : feed(ctx, me, '', q('before'), r.id).posts });
  }
  if (p === '/api/site/s/feed' && req.method === 'GET') return send(200, feed(ctx, opt && opt.id, q('tab') === 'friends' ? 'friends' : 'all', q('before')));
  if (p === '/api/site/s/comments' && req.method === 'GET') {
    if (!NUM_RE.test(q('post'))) return send(400, { ok: false });
    const hide = hiddenAccs(ctx, opt && opt.id);
    const list = ctx.db.all('SELECT * FROM site_comments WHERE post=? AND hidden=0 ORDER BY id LIMIT 200', +q('post')).filter((c) => !hide.has(c.acc) || (opt && c.acc === opt.id))
      .map((c) => ({ id: c.id, by: pubBy(ctx, c.acc, opt && opt.id), text: c.text, ts: c.ts, mine: !!opt && c.acc === opt.id }));
    return send(200, { ok: true, list });
  }
  if (p === '/api/site/s/find' && req.method === 'GET') {
    if (!rl(ctx, 'sfind:' + ip, 120, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const s = clean(q('q'), 20).toLowerCase();
    if (s.length < 2) return send(200, { ok: true, list: [] });
    // SQLite меняет регистр только у латиницы — ищем и «бор», и «Бор», и «БОР»
    const esc1 = (v) => '%' + v.replace(/[%_\\]/g, (c) => '\\' + c) + '%', hide = hiddenAccs(ctx, opt && opt.id);
    const cap = s[0].toUpperCase() + s.slice(1);
    const k = S().nickKey ? S().nickKey(s) : '';   // 16 дек: и по «виду» ника — «L1te» найдёт «Lite»
    const rows = ctx.db.all("SELECT * FROM site_accounts WHERE nick<>'' AND (nick LIKE ? ESCAPE '\\' OR nick LIKE ? ESCAPE '\\' OR nick LIKE ? ESCAPE '\\' OR id IN (SELECT acc FROM site_nicks WHERE k LIKE ? ESCAPE '\\')) ORDER BY xp DESC, updated DESC LIMIT 40", esc1(s), esc1(cap), esc1(s.toUpperCase()), k.length >= 2 ? esc1(k) : '\u0000');
    return send(200, { ok: true, list: rows.filter((r) => !hide.has(r.id)).slice(0, 20).map((r) => pub(ctx, r, opt && opt.id)) });
  }

  const a = opt;
  if (!a) return send(401, { ok: false, err: 'auth' });
  const canWrite = () => (!verified(ctx, a) ? 'key' : banOf(ctx, a.id) ? 'banned' : !a.nick ? 'nick' : null);

  // 16 дек: голосовой звонок (тест) — одноразовый билет для WebSocket, сам звонок в server/call.js
  if (p === '/api/site/s/call/ticket' && req.method === 'POST') {
    const w = canWrite(); if (w) return send(200, { ok: false, err: w });
    if (!rl(ctx, 'scallt:' + a.id, 60, 3600e3) || !rl(ctx, 'scallti:' + ip, 120, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const t = require('./call.js').ticket(ctx, a.id);
    return t ? send(200, { ok: true, t, path: require('./call.js').CFG.path }) : send(503, { ok: false, err: 'busy' });
  }
  if (p === '/api/site/s/me' && req.method === 'GET') {
    const s = settings(ctx, a.id);
    const friends = ctx.db.all("SELECT b FROM site_friends WHERE a=? AND state='ok' ORDER BY ts DESC LIMIT 500", a.id).map((r) => pubBy(ctx, r.b, a.id)).filter(Boolean);
    const inReq = ctx.db.all("SELECT a FROM site_friends WHERE b=? AND state='req' ORDER BY ts DESC LIMIT 100", a.id).filter((r) => !blocked(ctx, a.id, r.a)).map((r) => pubBy(ctx, r.a, a.id)).filter(Boolean);
    const outReq = ctx.db.all("SELECT b FROM site_friends WHERE a=? AND state='req' ORDER BY ts DESC LIMIT 100", a.id).map((r) => pubBy(ctx, r.b, a.id)).filter(Boolean);
    const blocks = ctx.db.all('SELECT other FROM site_blocks WHERE acc=? ORDER BY ts DESC LIMIT 200', a.id).map((r) => pubBy(ctx, r.other, a.id)).filter(Boolean);
    const ban = banOf(ctx, a.id);
    return send(200, { ok: true, me: pub(ctx, a, a.id), nickNeed: S().needOf ? S().needOf(a) : null, friends, inReq, outReq, blocks, can: canWrite(), ban: ban ? { until: ban.until || 0 } : null,
      pk: keyOf(ctx, a.id), powBits: POW_BITS, admin: isAdmin(ctx, a.id), reports: isAdmin(ctx, a.id) ? ctx.db.get('SELECT COUNT(DISTINCT kind||ref) AS n FROM site_sreports WHERE done=0').n : 0,
      set: { notify: !!s.notify, showTg: !!s.show_tg, friendsOnly: !!s.who, showGames: s.show_games !== 0, tg: !!a.tg, tgName: a.tg ? (ctx.db.get('SELECT username FROM users WHERE id=?', a.tg) || {}).username || '' : '' } });
  }
  if (p === '/api/site/s/set' && req.method === 'POST') {
    const j = (await body(512)) || {};
    const s = settings(ctx, a.id);
    const notify = typeof j.notify === 'boolean' ? (j.notify ? 1 : 0) : s.notify, show = typeof j.showTg === 'boolean' ? (j.showTg ? 1 : 0) : s.show_tg;
    const who = typeof j.friendsOnly === 'boolean' ? (j.friendsOnly ? 1 : 0) : (s.who || 0);
    const sg = typeof j.showGames === 'boolean' ? (j.showGames ? 1 : 0) : (s.show_games === 0 ? 0 : 1);
    ctx.db.run('INSERT INTO site_social(acc,notify,show_tg,who,show_games) VALUES(?,?,?,?,?) ON CONFLICT(acc) DO UPDATE SET notify=excluded.notify, show_tg=excluded.show_tg, who=excluded.who, show_games=excluded.show_games', a.id, notify, show, who, sg);
    return send(200, { ok: true, set: { notify: !!notify, showTg: !!show, friendsOnly: !!who, showGames: !!sg } });
  }
  if (p === '/api/site/s/admin' && req.method === 'GET') {   // кнопка «Написать администрации»
    const list = admins(ctx).map((id) => pubBy(ctx, id, a.id)).filter((u) => u && u.pk && u.id !== a.id);
    return send(200, { ok: true, list: list.slice(0, 3) });
  }
  if (p === '/api/site/s/reports' && req.method === 'GET') {   // жалобы — только администратору
    if (!isAdmin(ctx, a.id)) return send(403, { ok: false, err: 'admin' });
    const done = q('done') === '1' ? 1 : 0;
    const rows = ctx.db.all('SELECT kind, ref, who, COUNT(*) AS n, MAX(ts) AS ts, MAX(text) AS text, GROUP_CONCAT(why, \' · \') AS why, MIN(fr) AS fr FROM site_sreports WHERE done=? GROUP BY kind, ref ORDER BY ts DESC LIMIT 60', done);
    const list = rows.map((r) => {
      let text = r.text || '', hidden = 0;
      if (r.kind === 'post' || r.kind === 'comment') { const x = ctx.db.get(`SELECT text, hidden FROM site_${r.kind === 'post' ? 'posts' : 'comments'} WHERE id=?`, +r.ref) || {}; text = x.text || ''; hidden = x.hidden || 0; }
      if (r.kind === 'msg') hidden = (ctx.db.get('SELECT hidden FROM site_msgs WHERE id=?', +r.ref) || {}).hidden || 0;
      const eb = r.kind === 'echo' ? require('./echo.js').banOf(ctx, r.who) : null;
      return { kind: r.kind, ref: r.ref, n: r.n, ts: r.ts, text: clean(text, 500), why: clean(r.why || '', 400), hidden: !!hidden, who: pubBy(ctx, r.who, a.id), by: pubBy(ctx, r.fr, a.id), ban: banOf(ctx, r.who) ? { until: banOf(ctx, r.who).until || 0 } : null,
        eban: eb ? { until: eb.until || 0, why: eb.why || '' } : null };
    }).filter((r) => r.who);
    return send(200, { ok: true, list });
  }
  if (p === '/api/site/s/mod' && req.method === 'POST') {   // действия администратора: блок, скрыть, «разобрано»
    if (!isAdmin(ctx, a.id)) return send(403, { ok: false, err: 'admin' });
    const j = (await body(512)) || {}, act = String(j.act || '');
    if (act === 'ban' || act === 'unban') {
      const o = acct(ctx, j.id); if (!o || o.id === a.id || isAdmin(ctx, o.id)) return send(400, { ok: false, err: 'bad' });
      if (act === 'unban') ctx.db.run('DELETE FROM site_sban WHERE acc=?', o.id);
      else { const days = Number.isInteger(j.days) && j.days > 0 ? Math.min(3650, j.days) : 0; ctx.db.run('INSERT INTO site_sban(acc,until,why,ts) VALUES(?,?,?,?) ON CONFLICT(acc) DO UPDATE SET until=excluded.until, why=excluded.why, ts=excluded.ts', o.id, days ? now + days * DAY : null, 'admin ' + a.id, now); }
      return send(200, { ok: true, ban: banOf(ctx, o.id) ? { until: banOf(ctx, o.id).until || 0 } : null });
    }
    if (act === 'eunban') {   // 16 дек: вернуть в «Эхо» (после автоматики или «похоже младше 18»)
      const o = acct(ctx, j.id); if (!o) return send(400, { ok: false, err: 'bad' });
      require('./echo.js').ensure(ctx); ctx.db.run('DELETE FROM site_eban WHERE acc=?', o.id);
      return send(200, { ok: true });
    }
    if (act === 'hide' || act === 'show') {
      const t = { post: 'site_posts', comment: 'site_comments', msg: 'site_msgs' }[j.kind];
      if (!t || !NUM_RE.test(String(j.ref || ''))) return send(400, { ok: false, err: 'bad' });
      return send(200, { ok: ctx.db.run(`UPDATE ${t} SET hidden=? WHERE id=?`, act === 'hide' ? 1 : 0, +j.ref).changes > 0 });
    }
    if (act === 'done' || act === 'undone') {
      if (!['user', 'post', 'comment', 'msg', 'echo'].includes(j.kind) || !/^[A-Za-z0-9_-]{1,20}$/.test(String(j.ref || ''))) return send(400, { ok: false, err: 'bad' });
      ctx.db.run('UPDATE site_sreports SET done=? WHERE kind=? AND ref=?', act === 'done' ? 1 : 0, j.kind, String(j.ref));
      return send(200, { ok: true });
    }
    return send(400, { ok: false, err: 'bad' });
  }
  if (p === '/api/site/s/key' && req.method === 'POST') {   // ключ шифрования этого устройства (+ «работа» браузера)
    const j = (await body(1024)) || {}, pk = j.pk;
    if (!b64(pk, 87, 87) || Buffer.from(pk, 'base64url')[0] !== 4) return send(400, { ok: false, err: 'bad' });
    if (keyOf(ctx, a.id) === pk) return send(200, { ok: true, pk });
    if (!rl(ctx, 'skey:' + a.id, 5, DAY)) return send(429, { ok: false, err: 'slow' });
    if (!keyOf(ctx, a.id) && !rl(ctx, 'skeyip:' + ip, 20, DAY)) return send(429, { ok: false, err: 'slow' });   // 16 дек: новые аккаунты в сети — не больше 20 в сутки с одного адреса
    if (!powOk(a.id, pk, j.pow)) return send(200, { ok: false, err: 'pow', bits: POW_BITS });
    ctx.db.run('INSERT INTO site_ekeys(acc,pk,ts) VALUES(?,?,?) ON CONFLICT(acc) DO UPDATE SET pk=excluded.pk, ts=excluded.ts', a.id, pk, now);
    return send(200, { ok: true, pk });
  }
  if (p === '/api/site/s/poll' && req.method === 'GET') {
    if (a.tg) { const lg = L7.valid(q('lang')) ? q('lang') : '';   // нужно только для уведомлений в бота (когда звать и на каком языке)
      ctx.db.run("INSERT INTO site_social(acc,seen,lang) VALUES(?,?,?) ON CONFLICT(acc) DO UPDATE SET seen=excluded.seen, lang=CASE WHEN excluded.lang<>'' THEN excluded.lang ELSE site_social.lang END", a.id, now, lg); }
    const after = NUM_RE.test(q('after')) ? +q('after') : 0;
    const msgs = ctx.db.all('SELECT * FROM site_msgs WHERE (too=? OR fr=?) AND id>? AND hidden=0 ORDER BY id LIMIT 100', a.id, a.id, after)
      .filter((x) => x.fr === a.id || !blocked(ctx, a.id, x.fr)).map((x) => msgView(x));
    return send(200, { ok: true, msgs, unread: unread(ctx, a.id), reqs: ctx.db.get("SELECT COUNT(*) AS n FROM site_friends WHERE b=? AND state='req'", a.id).n,
      last: (ctx.db.get('SELECT MAX(id) AS m FROM site_msgs') || {}).m || 0, top: (ctx.db.get('SELECT MAX(id) AS m FROM site_posts WHERE hidden=0') || {}).m || 0 });   // top — новые посты в ленте без перезагрузки
  }
  if (p === '/api/site/s/chats' && req.method === 'GET') {
    const rows = ctx.db.all(`SELECT CASE WHEN fr=? THEN too ELSE fr END AS other, MAX(id) AS last FROM site_msgs WHERE (fr=? OR too=?) AND hidden=0 GROUP BY other ORDER BY last DESC LIMIT 100`, a.id, a.id, a.id);
    const hide = hiddenAccs(ctx, a.id);
    const list = rows.filter((r) => !ctx.db.get('SELECT 1 AS x FROM site_blocks WHERE acc=? AND other=?', a.id, r.other)).map((r) => {
      const l = ctx.db.get('SELECT * FROM site_msgs WHERE id=?', r.last);
      return { user: pubBy(ctx, r.other, a.id), last: msgView(l), req: !ctx.db.get('SELECT 1 AS x FROM site_msgs WHERE fr=? AND too=?', a.id, r.other) && friendState(ctx, a.id, r.other) !== 'ok', unread: ctx.db.get('SELECT COUNT(*) AS n FROM site_msgs WHERE fr=? AND too=? AND seen=0 AND hidden=0', r.other, a.id).n, quiet: hide.has(r.other) };
    }).filter((c) => c.user);
    return send(200, { ok: true, list });
  }
  if (p === '/api/site/s/msgs' && req.method === 'GET') {
    const o = acct(ctx, q('with'));
    if (!o) return send(404, { ok: false, err: 'none' });
    const before = NUM_RE.test(q('before')) ? +q('before') : 1e15;
    const list = ctx.db.all('SELECT * FROM site_msgs WHERE ((fr=? AND too=?) OR (fr=? AND too=?)) AND hidden=0 AND id<? ORDER BY id DESC LIMIT 60', a.id, o.id, o.id, a.id, before).reverse().map(msgView);
    ctx.db.run('UPDATE site_msgs SET seen=1 WHERE fr=? AND too=? AND seen=0', o.id, a.id);
    const tt = ttlOf(ctx, a.id, o.id);
    return send(200, { ok: true, user: pub(ctx, o, a.id), list, blocked: blocked(ctx, a.id, o.id), more: list.length >= 60, ttl: tt.ttl, ttlBy: tt.by || '' });
  }
  if (p === '/api/site/s/ttl' && req.method === 'POST') {   // таймер исчезающих сообщений в этом чате (видят оба)
    const j = (await body(256)) || {}, o = acct(ctx, j.with), ttl = +j.ttl;
    if (!o || o.id === a.id || !TTLS.includes(ttl)) return send(400, { ok: false, err: 'bad' });
    if (blocked(ctx, a.id, o.id)) return send(200, { ok: false, err: 'blocked' });
    if (!rl(ctx, 'sttl:' + a.id, 30, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const [x, y] = pairOf(a.id, o.id);
    if (ttl) ctx.db.run('INSERT INTO site_dmttl(a,b,ttl,by,ts) VALUES(?,?,?,?,?) ON CONFLICT(a,b) DO UPDATE SET ttl=excluded.ttl, by=excluded.by, ts=excluded.ts', x, y, ttl, a.id, now);
    else ctx.db.run('DELETE FROM site_dmttl WHERE a=? AND b=?', x, y);
    return send(200, { ok: true, ttl, ttlBy: a.id });
  }
  if (p === '/api/site/s/msgs' && req.method === 'POST') {
    const j = (await body(4096)) || {}, o = acct(ctx, j.to), box = boxIn(j.box);
    if (!o || o.id === a.id || !box) return send(400, { ok: false, err: 'bad' });
    const no = canWrite(); if (no) return send(200, { ok: false, err: no });
    if (blocked(ctx, a.id, o.id)) return send(200, { ok: false, err: 'blocked' });
    const spk = keyOf(ctx, a.id), rpk = keyOf(ctx, o.id);
    if (!rpk) return send(200, { ok: false, err: 'nokey' });
    if (j.rpk !== rpk) return send(200, { ok: false, err: 'newkey', pk: rpk });   // у человека новый ключ — браузер зашифрует заново
    if (!rl(ctx, 'smsg:' + a.id, 20, 60e3) || !rl(ctx, 'smsgh:' + a.id, 400, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const talked = ctx.db.get('SELECT 1 AS x FROM site_msgs WHERE fr=? AND too=?', o.id, a.id) || friendState(ctx, a.id, o.id) === 'ok' || isAdmin(ctx, o.id) || isAdmin(ctx, a.id);   // администрации и от администрации — всегда можно
    if (!talked) {
      const sent = ctx.db.get('SELECT COUNT(*) AS n FROM site_msgs WHERE fr=? AND too=?', a.id, o.id).n;
      if (!sent) {   // первое сообщение незнакомому — строже
        if (settings(ctx, o.id).who) return send(200, { ok: false, err: 'closed' });   // пишут только друзья
        if (!rl(ctx, 'snew:' + a.id, OLD(ctx, a.id) ? 15 : 5, DAY)) return send(429, { ok: false, err: 'slow' });
      } else if (sent >= 3) return send(200, { ok: false, err: 'wait' });   // незнакомому — не больше 3 сообщений, пока он не ответит (защита от спама)
    }
    const id = ctx.db.run('INSERT INTO site_msgs(fr,too,box,ts,exp) VALUES(?,?,?,?,?)', a.id, o.id, JSON.stringify({ ...box, spk, rpk }), now, expFor(ctx, a.id, o.id, now)).lastInsertRowid;
    ping(ctx, o.id, 'msg', a, '');
    return send(200, { ok: true, msg: msgView(ctx.db.get('SELECT * FROM site_msgs WHERE id=?', id)) });
  }
  if (p === '/api/site/s/gift' && req.method === 'POST') {
    const j = (await body(4096)) || {}, o = acct(ctx, j.to), item = j.item, box = j.box ? boxIn(j.box) : null;
    const SHOP = S().SHOP, it = typeof item === 'string' && Object.prototype.hasOwnProperty.call(SHOP, item) ? SHOP[item] : null;
    if (!o || o.id === a.id || !it || (j.box && !box)) return send(400, { ok: false, err: 'bad' });
    const no = canWrite(); if (no) return send(200, { ok: false, err: no });
    const gbox = box && keyOf(ctx, o.id) === j.rpk ? JSON.stringify({ ...box, spk: keyOf(ctx, a.id), rpk: j.rpk }) : null;
    if (blocked(ctx, a.id, o.id)) return send(200, { ok: false, err: 'blocked' });
    if (!a.tg) return send(200, { ok: false, err: 'link' });
    if (!o.tg) return send(200, { ok: false, err: 'notg' });
    if (o.tg === a.tg) return send(400, { ok: false, err: 'bad' });
    if (it.until && now > Date.parse(it.until + 'T23:59:59Z')) return send(200, { ok: false, err: 'gone' });
    if (!rl(ctx, 'sgift:' + a.id, 30, 3600e3)) return send(429, { ok: false, err: 'slow' });
    let err = null, mid = 0;
    ctx.db.tx(() => {   // баланс, предмет и сообщение — одним шагом
      if (ctx.db.get('SELECT 1 AS x FROM site_items WHERE tg=? AND item=?', o.tg, item)) { err = 'has'; return; }
      if (S().balanceOf(ctx, a.tg) < it.price) { err = 'money'; return; }
      S().addLedger(ctx, a.tg, -it.price, 'gift', item + ':' + o.id, a.id);
      ctx.db.run('INSERT INTO site_items(tg,item,price,acc,ts) VALUES(?,?,?,?,?)', o.tg, item, 0, o.id, now);
      mid = ctx.db.run('INSERT INTO site_msgs(fr,too,box,gift,ts,exp) VALUES(?,?,?,?,?,?)', a.id, o.id, gbox, item, now, expFor(ctx, a.id, o.id, now)).lastInsertRowid;
    });
    const w = S().balance(ctx, a.tg);
    if (err) return send(200, { ok: false, err, bal: w });
    ping(ctx, o.id, 'gift', a, '');
    return send(200, { ok: true, bal: w, msg: msgView(ctx.db.get('SELECT * FROM site_msgs WHERE id=?', mid)) });
  }
  if (p === '/api/site/s/friend' && req.method === 'POST') {
    const j = (await body(512)) || {}, o = acct(ctx, j.id), act = j.act;
    if (!o || o.id === a.id || !['add', 'accept', 'remove'].includes(act)) return send(400, { ok: false, err: 'bad' });
    if (act === 'remove') {
      ctx.db.run('DELETE FROM site_friends WHERE (a=? AND b=?) OR (a=? AND b=?)', a.id, o.id, o.id, a.id);
      return send(200, { ok: true, fr: '' });
    }
    const no = canWrite(); if (no) return send(200, { ok: false, err: no });
    if (blocked(ctx, a.id, o.id)) return send(200, { ok: false, err: 'blocked' });
    const st = friendState(ctx, a.id, o.id);
    if (st === 'in') {   // встречная заявка — сразу друзья
      ctx.db.tx(() => {
        ctx.db.run("INSERT INTO site_friends(a,b,state,ts) VALUES(?,?,'ok',?) ON CONFLICT(a,b) DO UPDATE SET state='ok', ts=excluded.ts", a.id, o.id, now);
        ctx.db.run("UPDATE site_friends SET state='ok', ts=? WHERE a=? AND b=?", now, o.id, a.id);
      });
      return send(200, { ok: true, fr: 'ok' });
    }
    if (act === 'accept') return send(200, { ok: false, err: 'none' });
    if (st) return send(200, { ok: true, fr: st });
    if (!rl(ctx, 'sfr:' + a.id, OLD(ctx, a.id) ? 60 : 20, DAY)) return send(429, { ok: false, err: 'slow' });   // новые аккаунты — меньше заявок
    if (ctx.db.get("SELECT COUNT(*) AS n FROM site_friends WHERE a=? AND state='req'", a.id).n >= 200) return send(200, { ok: false, err: 'slow' });
    ctx.db.run("INSERT INTO site_friends(a,b,state,ts) VALUES(?,?,'req',?)", a.id, o.id, now);
    ping(ctx, o.id, 'req', a, '');
    return send(200, { ok: true, fr: 'out' });
  }
  if (p === '/api/site/s/block' && req.method === 'POST') {
    const j = (await body(512)) || {}, o = acct(ctx, j.id);
    if (!o || o.id === a.id) return send(400, { ok: false, err: 'bad' });
    if (!rl(ctx, 'sblk:' + a.id, 200, 3600e3)) return send(429, { ok: false, err: 'slow' });
    if (j.on) {
      ctx.db.run('INSERT OR IGNORE INTO site_blocks(acc,other,ts) VALUES(?,?,?)', a.id, o.id, now);
      ctx.db.run('DELETE FROM site_friends WHERE (a=? AND b=?) OR (a=? AND b=?)', a.id, o.id, o.id, a.id);
    } else ctx.db.run('DELETE FROM site_blocks WHERE acc=? AND other=?', a.id, o.id);
    return send(200, { ok: true, on: !!j.on });
  }
  if (p === '/api/site/s/post' && req.method === 'POST') {
    const j = (await body(8192)) || {}, text = clean(j.text, 2000);
    if (!text) return send(400, { ok: false, err: 'bad' });
    const no = canWrite(); if (no) return send(200, { ok: false, err: no });
    if (!rl(ctx, 'spost:' + a.id, 10, 3600e3) || !rl(ctx, 'spostd:' + a.id, 30, DAY)) return send(429, { ok: false, err: 'slow' });
    const bad = badWords(text, BAD_PUBLIC);
    if (bad.length) return send(200, { ok: false, err: 'words', why: bad });
    const sp = spamCheck(ctx, a, text, 'site_posts', 2); if (sp) return send(200, { ok: false, err: sp });
    const id = ctx.db.run('INSERT INTO site_posts(acc,text,ts) VALUES(?,?,?)', a.id, text, now).lastInsertRowid;
    return send(200, { ok: true, post: postView(ctx, ctx.db.get('SELECT * FROM site_posts WHERE id=?', id), a.id) });
  }
  if (p === '/api/site/s/del' && req.method === 'POST') {   // своё: пост или комментарий (и комментарий под своим постом)
    const j = (await body(256)) || {}, id = String(j.id || '');
    if (!NUM_RE.test(id)) return send(400, { ok: false, err: 'bad' });
    if (j.kind === 'post') return send(200, { ok: ctx.db.run('UPDATE site_posts SET hidden=3 WHERE id=? AND acc=?', +id, a.id).changes > 0 });
    if (j.kind === 'comment') {
      const c = ctx.db.get('SELECT c.acc, p.acc AS pacc FROM site_comments c JOIN site_posts p ON p.id=c.post WHERE c.id=?', +id);
      if (!c || (c.acc !== a.id && c.pacc !== a.id)) return send(200, { ok: false });
      ctx.db.run('UPDATE site_comments SET hidden=3 WHERE id=?', +id);
      return send(200, { ok: true });
    }
    return send(400, { ok: false, err: 'bad' });
  }
  if (p === '/api/site/s/like' && req.method === 'POST') {
    const j = (await body(256)) || {}, id = String(j.post || '');
    const post = NUM_RE.test(id) && ctx.db.get('SELECT * FROM site_posts WHERE id=? AND hidden=0', +id);
    if (!post) return send(400, { ok: false, err: 'bad' });
    if (!rl(ctx, 'slike:' + a.id, 300, 3600e3)) return send(429, { ok: false, err: 'slow' });
    if (j.on) { if (!verified(ctx, a)) return send(200, { ok: false, err: 'key' }); ctx.db.run('INSERT OR IGNORE INTO site_likes(post,acc,ts) VALUES(?,?,?)', post.id, a.id, now); }
    else ctx.db.run('DELETE FROM site_likes WHERE post=? AND acc=?', post.id, a.id);
    return send(200, { ok: true, likes: ctx.db.get('SELECT COUNT(*) AS n FROM site_likes WHERE post=?', post.id).n, liked: !!j.on });
  }
  if (p === '/api/site/s/comment' && req.method === 'POST') {
    const j = (await body(4096)) || {}, id = String(j.post || ''), text = clean(j.text, 500);
    const post = NUM_RE.test(id) && ctx.db.get('SELECT * FROM site_posts WHERE id=? AND hidden=0', +id);
    if (!post || !text) return send(400, { ok: false, err: 'bad' });
    const no = canWrite(); if (no) return send(200, { ok: false, err: no });
    if (blocked(ctx, a.id, post.acc)) return send(200, { ok: false, err: 'blocked' });
    if (!rl(ctx, 'scom:' + a.id, 30, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const bad = badWords(text, BAD_PUBLIC);
    if (bad.length) return send(200, { ok: false, err: 'words', why: bad });
    const sp = spamCheck(ctx, a, text, 'site_comments', 1); if (sp) return send(200, { ok: false, err: sp });
    const cid = ctx.db.run('INSERT INTO site_comments(post,acc,text,ts) VALUES(?,?,?,?)', post.id, a.id, text, now).lastInsertRowid;
    return send(200, { ok: true, comment: { id: cid, by: pub(ctx, a, a.id), text, ts: now, mine: true } });
  }
  if (p === '/api/site/s/report' && req.method === 'POST') {
    const j = (await body(1024)) || {};
    if (!rl(ctx, 'srep:' + a.id, 20, DAY)) return send(429, { ok: false, err: 'slow' });
    if (!verified(ctx, a)) return send(200, { ok: false, err: 'key' });
    const err = await report(ctx, a, String(j.kind || ''), String(j.ref || ''), j.why, j.k, rl);
    return send(err === 'bad' ? 400 : 200, { ok: !err, err });
  }
  return send(404, { ok: false });
}

function msgView(x) {
  if (!x) return null;
  let box = null; try { box = x.box ? JSON.parse(x.box) : null; } catch {}
  return { id: x.id, fr: x.fr, to: x.too, box, gift: x.gift || '', ts: x.ts, seen: !!x.seen, exp: x.exp || 0 };
}
const unread = (ctx, acc) => ctx.db.get('SELECT COUNT(*) AS n FROM site_msgs WHERE too=? AND seen=0 AND hidden=0 AND fr NOT IN (SELECT other FROM site_blocks WHERE acc=?)', acc, acc).n;

module.exports = { handle, moderate, ensure, _x: { acct, banOf, blocked, friendState, keyOf, pubBy, toOwner, esc, clean, LINK_RE, badWords } };
