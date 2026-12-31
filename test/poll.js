'use strict';
/* 16 дек: опрос «развивать ли Office Dreams» (server/poll.js): пост один раз, без дублей, голос один на аккаунт, отзывы. */
const assert = require('assert');
const { makeEnv, httpJson, Player, test, summary } = require('./lib.js');
const Poll = require('../server/poll.js');
const Bot = require('../server/bot.js');

(async () => {
  const env = await makeEnv({ ADMIN_TG_IDS: '777' });
  const { ctx, base, clock } = env;
  const T = Poll.POLL.start + 3600e3;
  // свой «Telegram»: записывает вызовы, отвечает как настоящий (message_id), можно включить отказ
  const calls = []; let mode = 'ok', nextId = 500;
  ctx.tg.call = async (method, body) => {
    calls.push({ method, body });
    if (method === 'sendMessage' && body.chat_id === '@od_news') {
      if (mode === 'fail') return { ok: false, description: 'fetch failed', network: true };
      if (mode === 'timeout') return { ok: false, description: 'This operation was aborted', network: true };
      return { ok: true, result: { message_id: nextId++ } };
    }
    return { ok: true, result: true };
  };
  const posts = () => calls.filter((c) => c.method === 'sendMessage' && c.body.chat_id === '@od_news');
  const toOwner = () => calls.filter((c) => c.method === 'sendMessage' && c.body.chat_id === 777);

  console.log('Poll');
  await test('nothing before the start, the exact approved text after it', async () => {
    assert.equal(await Poll.tick(ctx, Poll.POLL.start - 60e3), null);
    assert.equal(posts().length, 0);
    mode = 'fail';
    assert.equal(await Poll.tick(ctx, T), null);
    assert.equal(posts().length, 1);
    assert.match(toOwner().pop().body.text, /не ушёл/);
    assert.equal(await Poll.tick(ctx, T + 5 * 60e3), null, 'waits 10 min before a retry');
    assert.equal(posts().length, 1);
    mode = 'ok';
    const id = await Poll.tick(ctx, T + 11 * 60e3);
    assert.equal(id, 500);
    const p = posts().pop().body;
    assert.equal(p.text, 'Привет! Это Office Dreams. Хотим понять, развивать ли игру дальше. Если хотите, чтобы она жила, нажмите 👍 или напишите, чего вам в ней не хватает. Если откликов не будет, бот станет удобным входом во все проекты yompix. Спасибо, что играете!');
    assert.equal(p.parse_mode, undefined);
    assert.equal(p.reply_markup.inline_keyboard[0][0].callback_data, 'poll:up');
    assert.equal(p.reply_markup.inline_keyboard[0][1].url, 'https://t.me/od_test_bot?start=poll');
    const told = toOwner().pop().body.text;
    assert.match(told, /опубликован/); assert.match(told, /https:\/\/t\.me\/od_news\/500/);
    for (let i = 0; i < 5; i++) await Poll.tick(ctx, T + (20 + i) * 60e3);
    assert.equal(posts().length, 2, 'never posted twice');
  });
  await test('a lost reply (timeout) is never repeated', async () => {
    const e2 = await makeEnv();
    let n = 0;
    e2.ctx.tg.call = async (method, body) => { if (method === 'sendMessage' && body.chat_id === '@od_news') n++; return method === 'sendMessage' && body.chat_id === '@od_news' ? { ok: false, description: 'aborted', network: true } : { ok: true, result: true }; };
    await Poll.tick(e2.ctx, T); await Poll.tick(e2.ctx, T + 3600e3); await Poll.tick(e2.ctx, T + 7200e3);
    assert.equal(n, 1);
    await e2.close();
  });
  await test('👍 under the post: one vote per account, the count on the button follows (at most once a minute)', async () => {
    clock.t = T;
    const q = (uid, id) => ({ id: 'q' + id, from: { id: uid }, data: 'poll:up' });
    await Bot.handleUpdate(ctx, { callback_query: q(11, 1) });
    for (let i = 0; i < 5; i++) await Bot.handleUpdate(ctx, { callback_query: q(12, 10 + i) }); // спам кнопкой
    const answers = calls.filter((c) => c.method === 'answerCallbackQuery').map((c) => c.body.text);
    assert.match(answers[0], /учтён/); assert.match(answers[answers.length - 1], /уже учтён/);
    assert.equal(Poll.vote(ctx, 12, 'game', T), 'dup', 'the same person in the game: still one vote');
    await Poll.tick(ctx, T + 3600e3);
    const ed = calls.filter((c) => c.method === 'editMessageReplyMarkup');
    assert.equal(ed.length, 1); assert.equal(ed[0].body.reply_markup.inline_keyboard[0][0].text, '👍 2');
    await Bot.handleUpdate(ctx, { callback_query: q(13, 20) });
    await Poll.tick(ctx, T + 3600e3 + 20e3);
    assert.equal(calls.filter((c) => c.method === 'editMessageReplyMarkup').length, 1, 'not more often than once a minute');
    await Poll.tick(ctx, T + 3600e3 + 70e3);
    assert.equal(calls.filter((c) => c.method === 'editMessageReplyMarkup').length, 2);
  });
  await test('«✍️ Написать»: only after the button, length and edit limits, escaped for the owner', async () => {
    const msg = (uid, text) => ({ message: { message_id: 1, from: { id: uid, first_name: 'A' }, chat: { id: uid, type: 'private' }, text } });
    clock.t = T;
    await Bot.handleUpdate(ctx, msg(21, 'просто текст без кнопки'));
    assert.equal(ctx.db.get("SELECT COUNT(*) AS n FROM poll_votes WHERE uid=21").n, 0);
    await Bot.handleUpdate(ctx, msg(21, '/start poll'));
    await Bot.handleUpdate(ctx, msg(21, '<b>больше этажей</b> ' + 'x'.repeat(900)));
    const r = ctx.db.get('SELECT note, edits FROM poll_votes WHERE uid=21');
    assert.equal(Array.from(r.note).length, 500); assert.equal(r.edits, 1);
    for (let i = 0; i < 4; i++) { await Bot.handleUpdate(ctx, msg(21, '/start poll')); await Bot.handleUpdate(ctx, msg(21, 'ещё ' + i)); }
    assert.equal(ctx.db.get('SELECT edits FROM poll_votes WHERE uid=21').edits, 3);
    await Bot.handleUpdate(ctx, msg(777, '/poll'));
    const rep = toOwner().pop().body.text;
    assert.match(rep, /Голосов: <b>3<\/b>/); assert.match(rep, /Отзывов: <b>1<\/b>/);
    assert.ok(!/<b>больше/.test(rep), 'player text is escaped');
    await Bot.handleUpdate(ctx, msg(22, '/poll'));
    assert.ok(!calls.some((c) => c.method === 'sendMessage' && c.body.chat_id === 22 && /Опрос Office Dreams/.test(c.body.text)), 'only the owner sees results');
  });
  await test('reactions 👍 on the post are counted, other messages ignored', async () => {
    await Bot.handleUpdate(ctx, { message_reaction_count: { chat: { id: -100, username: 'od_news', type: 'channel' }, message_id: 999, reactions: [{ type: { type: 'emoji', emoji: '👍' }, total_count: 50 }] } });
    await Bot.handleUpdate(ctx, { message_reaction_count: { chat: { id: -100, username: 'od_news', type: 'channel' }, message_id: 500, reactions: [{ type: { type: 'emoji', emoji: '👍' }, total_count: 4 }, { type: { type: 'emoji', emoji: '🔥' }, total_count: 2 }] } });
    const p = ctx.db.get("SELECT react_up, react_all FROM poll_post");
    assert.equal(p.react_up, 4); assert.equal(p.react_all, 6);
  });
  await test('in the game: shown once, one vote, a note, closed after Dec 19', async () => {
    clock.t = Date.now(); // ключ входа сверяется с настоящими часами: вход — сегодня, опрос — в свои даты
    const pl = new Player(env, 31, { lang: 'ru' }); await pl.auth();
    clock.t = T;
    const h = { authorization: 'Bearer ' + pl.token };
    let v = (await httpJson(base, 'GET', '/api/poll', undefined, h)).json;
    assert.equal(v.poll.seen, false); assert.equal(v.poll.text, Poll.POLL.text);
    await httpJson(base, 'POST', '/api/poll', { act: 'seen' }, h);
    assert.equal((await httpJson(base, 'GET', '/api/poll', undefined, h)).json.poll.seen, true);
    assert.equal((await httpJson(base, 'POST', '/api/poll', { act: 'up' }, h)).json.ok, true);
    assert.equal((await httpJson(base, 'POST', '/api/poll', { act: 'up' }, h)).json.r, 'dup');
    assert.equal((await httpJson(base, 'POST', '/api/poll', { act: 'note', note: ' ' }, h)).json.err, 'empty');
    assert.equal((await httpJson(base, 'POST', '/api/poll', { act: 'note', note: 'Больше событий' }, h)).json.ok, true);
    assert.equal((await httpJson(base, 'GET', '/api/poll')).status, 401, 'no token, no poll');
    clock.t = Poll.POLL.end + 1;
    v = (await httpJson(base, 'GET', '/api/poll', undefined, h)).json;
    assert.equal(v.poll, null);
    assert.equal((await httpJson(base, 'POST', '/api/poll', { act: 'up' }, h)).json.r, 'closed');
  });

  await env.close();
  summary();
})();
