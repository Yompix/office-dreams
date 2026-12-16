'use strict';
/* 16 дек: копия базы раз в день (владелец: «думать наперёд о плохих сценариях»). Раньше копий не было вовсе:
   испорченная запись или ошибка в коде могли стереть аккаунты, переписки и балансы без возможности вернуть.
   Исчезающие сообщения из копии убираются. VACUUM INTO пишет целую согласованную копию рядом с базой (папка backups на том же томе Railway), хранятся 3 последние.
   От потери самого тома это не спасает — для этого бэкапы тома в настройках Railway. */
const fs = require('fs'), path = require('path');
const KEEP = 3;
function backupNow(ctx, now = Date.now()) {
  const file = ctx.cfg.dbPath;
  if (!file || file === ':memory:') return { skip: 'memory' };
  const dir = path.join(path.dirname(file), 'backups');
  fs.mkdirSync(dir, { recursive: true });
  const name = path.basename(file).replace(/\.sqlite$/, '') + '-' + new Date(now).toISOString().slice(0, 10) + '.sqlite';
  const out = path.join(dir, name);
  if (fs.existsSync(out)) return { skip: 'done', out };
  let size = 0; try { size = fs.statSync(file).size; } catch (_) {}
  try { const s = fs.statfsSync(dir); if (s.bavail * s.bsize < size * 3 + 50e6) return { skip: 'space' }; } catch (_) {}   // не забиваем том
  const tmp = out + '.part';
  try { fs.rmSync(tmp, { force: true }); } catch (_) {}
  ctx.db.raw.exec("VACUUM INTO '" + tmp.replace(/'/g, "''") + "'");
  // исчезающие сообщения в копию не попадают: копия живёт до 3 дней, а человек выбрал «удалить через час»
  try {
    const { DatabaseSync } = require('node:sqlite'), c = new DatabaseSync(tmp);
    try { if (c.prepare("SELECT 1 AS x FROM sqlite_master WHERE type='table' AND name='site_msgs'").get()) { c.exec('DELETE FROM site_msgs WHERE exp IS NOT NULL'); c.exec('VACUUM'); } } finally { c.close(); }
  } catch (e) { fs.rmSync(tmp, { force: true }); throw e; }
  fs.renameSync(tmp, out);
  const olds = fs.readdirSync(dir).filter((f) => /^.+-\d{4}-\d\d-\d\d\.sqlite$/.test(f)).sort();
  for (const f of olds.slice(0, Math.max(0, olds.length - KEEP))) fs.rmSync(path.join(dir, f), { force: true });
  return { ok: true, out, kept: Math.min(KEEP, olds.length) };
}
function tick(ctx) { try { const r = backupNow(ctx); if (r.ok) ctx.log('db backup', path.basename(r.out)); else if (r.skip === 'space') ctx.log('db backup skipped: low disk space'); } catch (e) { ctx.log('db backup failed', e.message); } }
module.exports = { backupNow, tick, KEEP };
