'use strict';
/* Office Dreams server entry point:  node server/index.js */
const http = require('http');
const cfg = require('./config.js');
const { createApp } = require('./app.js');
const Bot = require('./bot.js');
const AB = require('./antibot.js');
const PvP = require('./pvp.js');
const SolPay = require('./solpay.js');
const Airdrop = require('./airdrop.js');
const Market = require('./market.js');
const Eco = require('./economy.js');

function main() {
  if (!cfg.botToken && !cfg.devAuth) {
    console.warn('⚠  BOT_TOKEN is not set — players cannot sign in. Copy .env.example to .env and fill it in (see README).');
  }
  if (cfg.devAuth) console.warn('⚠  DEV_AUTH=1: unsigned logins are accepted. Never use this in production.');
  const { ctx, handler } = createApp(cfg);
  // LANTERN (приложение «мультиплеер для Minecraft»): ретранслятор живёт на том же сервере,
  // но отдельно от игры — только /lantern/* и WebSocket /lantern/ws. Ошибка в нём сайт не роняет.
  let lantern = null;
  const htsCoop = require('./htscoop.js');
  const server = http.createServer((req, res) => {
    if (req.url.startsWith('/hts/coop/')) {   // Hush Till Six: «Смена на двоих» (server/htscoop.js)
      return htsCoop.handle(req, res, req.url.slice('/hts/coop'.length)).catch(e => { ctx.log('hts coop', e.message); try { res.writeHead(500); res.end(); } catch (x) {} });
    }
    if (lantern && (req.url === '/lantern' || req.url.startsWith('/lantern/'))) {
      try { return lantern.http(req, res, req.url.slice('/lantern'.length) || '/'); } catch (e) { ctx.log('lantern http', e.message); res.writeHead(500); return res.end(); }
    }
    return handler(req, res);
  });
  if (process.env.LANTERN !== 'off') {
    try {
      const path = require('path');
      const mem = cfg.dbPath === ':memory:';
      const dataDir = mem ? '' : path.dirname(cfg.dbPath);
      lantern = require('../apps/lantern/relay/server.js').attach(server, {
        wsPath: '/lantern/ws',
        dbPath: mem ? ':memory:' : path.join(dataDir, 'lantern.sqlite'),
        // облачные копии миров «Про»: на том же диске, что и база сайта, — не больше 1 ГБ и всегда 1 ГБ свободно
        cloudDir: mem ? '' : path.join(dataDir, 'lantern-cloud'),
        cloudTotalMb: 1024,
        // сборки приложения для скачивания: /lantern/download
        downloadDir: mem ? '' : path.join(dataDir, 'lantern-download'),
        // «Сообщить о проблеме» из приложения: /lantern/report (смотреть — с ключом загрузки)
        reportDir: mem ? '' : path.join(dataDir, 'lantern-reports'),
        publicBase: '/lantern',
      });
    } catch (e) { lantern = null; ctx.log('lantern relay disabled:', e.message); }
  }
  // 16 дек: голосовые звонки «Друзей» (тест) — WebSocket /api/site/call/ws, звук идёт через сервер, шифруется на устройствах
  let calls = null;
  if (process.env.CALLS !== 'off') { try { calls = require('./call.js').attach(server, ctx); } catch (e) { ctx.log('calls disabled:', e.message); } }
  server.keepAliveTimeout = 65000;
  server.headersTimeout = 70000;
  server.listen(cfg.port, cfg.host, () => ctx.log(`Office Dreams listening on http://${cfg.host}:${cfg.port}  (public: ${cfg.publicUrl || 'not set'})`));

  const timers = [];
  // housekeeping: rate-limit table, anti-bot sweep, WAL checkpoint
  timers.push(setInterval(() => {
    const now = Date.now();
    for (const [k, v] of ctx.rate) if (now - v.t > 120000) ctx.rate.delete(k);
  }, 60000));
  timers.push(setInterval(() => { try { PvP.sweep(ctx); } catch (e) { ctx.log('pvp sweep', e.message); } }, 5000));
  timers.push(setInterval(() => { try { const r = AB.sweep(ctx); if (r.changed) ctx.log('antibot sweep', r); Eco.purgeBlocked(ctx); } catch (e) { ctx.log('sweep error', e); } }, 5 * 60000));
  try { Eco.purgeBlocked(ctx); } catch (e) { ctx.log('purge error', e.message); }
  timers.push(setInterval(() => { try { ctx.db.raw.exec('PRAGMA wal_checkpoint(PASSIVE)'); } catch (_) { /* ignore */ } }, 10 * 60000));
  // копия базы раз в день (server/backup.js), первая — через 2 мин после старта
  { const bk = () => require('./backup.js').tick(ctx); setTimeout(bk, 120000); timers.push(setInterval(bk, 3 * 3600e3)); }
  // 16 дек: чистка совсем пустых аккаунтов сайта (старше 90 дней без изменений) — раз в сутки
  { const sj = () => { try { require('./site.js').sweepJunk(ctx); } catch (e) { ctx.log('site sweep', e.message); } }; timers.push(setTimeout(sj, 600000)); timers.push(setInterval(sj, 24 * 3600e3)); }
  // SOL payments: credit transfers that arrived after the player closed the game; keep the SOL price fresh
  timers.push(setInterval(() => { require('./donate.js').tick(ctx).catch((e) => ctx.log('donate tick', e.message)); }, 15000));   // 31 дек: приход донатов криптой и в банку
  timers.push(setInterval(() => { SolPay.sweep(ctx).then((r) => { if (r.paid) ctx.log('sol payments credited', r); }).catch((e) => ctx.log('sol sweep', e.message)); }, 30000));
  // airdrop: starts by itself once the launch fund reaches its goal
  timers.push(setInterval(() => { Airdrop.tick(ctx).catch((e) => ctx.log('airdrop', e.message)); }, 60000));
  setTimeout(() => Airdrop.tick(ctx).catch((e) => ctx.log('airdrop', e.message)), 5000);
  // sponsor giveaway: starts with its config, finishes and pays out by itself
  const gw = () => require('./giveaway.js').tick(ctx).catch((e) => ctx.log('giveaway', e.message));
  setTimeout(gw, 8000); timers.push(setInterval(gw, 60000));
  // channel posts written ahead in posts/queue.json go out when their time comes
  const po = () => require('./posts.js').tick(ctx).catch((e) => ctx.log('posts', e.message));
  setTimeout(po, 20000); timers.push(setInterval(po, 60000));
  // 16 дек: опрос игроков — пост в канал один раз (server/poll.js)
  const pl = () => require('./poll.js').tick(ctx).catch((e) => ctx.log('poll', e.message));
  setTimeout(pl, 30000); timers.push(setInterval(pl, 60000));
  const sp = () => SolPay.refreshPrice(ctx).catch(() => {});
  sp(); timers.push(setInterval(sp, 10 * 60000));

  // token price (Jupiter, Solana): poll right away and then every minute
  const mk = () => Market.poll(ctx, Date.now()).catch((e) => ctx.log('market', e.message));
  mk(); timers.push(setInterval(mk, Market.POLL_MS));

  let poller = null;
  if (cfg.botToken && cfg.botMode !== 'off') {
    (async () => {
      const r = await Bot.setup(ctx);
      ctx.log('bot setup:', JSON.stringify(r).slice(0, 400));
      if (cfg.botMode === 'polling') poller = Bot.startPolling(ctx);
    })().catch((e) => ctx.log('bot setup failed', e));
  }

  const shutdown = () => {
    ctx.log('shutting down');
    timers.forEach(clearInterval);
    if (poller) poller.stop();
    if (lantern) try { lantern.close(); } catch (_) { /* ignore */ }
    if (calls) try { calls.close(); } catch (_) { /* ignore */ }
    server.close(() => { ctx.db.close(); process.exit(0); });
    setTimeout(() => process.exit(0), 5000).unref();
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

if (require.main === module) main();
module.exports = { main };
