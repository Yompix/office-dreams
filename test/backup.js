'use strict';
// копия базы: целая, 3 последние, без исчезающих сообщений
const assert = require('assert'), fs = require('fs'), os = require('os'), path = require('path');
const { DatabaseSync } = require('node:sqlite');
const B = require('../server/backup.js');
const d = fs.mkdtempSync(path.join(os.tmpdir(), 'bk')), f = path.join(d, 'officedreams.sqlite'), db = new DatabaseSync(f);
db.exec('CREATE TABLE site_msgs(id INTEGER PRIMARY KEY, box TEXT, exp INTEGER); INSERT INTO site_msgs(box,exp) VALUES(\'keep\',NULL),(\'gone\',123)');
const ctx = { cfg: { dbPath: f }, db: { raw: db }, log() {} };
for (let i = 0; i < 5; i++) assert.ok(B.backupNow(ctx, Date.UTC(2026, 11, 10 + i)).ok);
assert.equal(B.backupNow(ctx, Date.UTC(2026, 11, 14)).skip, 'done', 'once a day');
const files = fs.readdirSync(path.join(d, 'backups')); assert.deepEqual(files, ['officedreams-2026-12-12.sqlite', 'officedreams-2026-12-13.sqlite', 'officedreams-2026-12-14.sqlite']);
const c = new DatabaseSync(path.join(d, 'backups', files[2]));
assert.deepEqual(c.prepare('SELECT box FROM site_msgs').all().map((r) => r.box), ['keep'], 'disappearing messages are not in the copy');
assert.equal(db.prepare('SELECT COUNT(*) AS n FROM site_msgs').get().n, 2, 'the live base is untouched');
assert.equal(B.backupNow({ cfg: { dbPath: ':memory:' } }).skip, 'memory');
fs.rmSync(d, { recursive: true, force: true });
console.log('backup: 4 checks passed, 0 failed');
