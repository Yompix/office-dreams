'use strict';
/* SQLite storage (built into Node 22): users, payments, nodes. */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { DatabaseSync } = require('node:sqlite');

const DAY = 86400000;
const newToken = () => crypto.randomBytes(16).toString('base64url');
const newPass = () => crypto.randomBytes(12).toString('hex');

// Reality keys are X25519; Xray wants them as raw base64url without padding (what JWK already uses)
function realityKeys() {
  const { privateKey, publicKey } = crypto.generateKeyPairSync('x25519');
  return { priv: privateKey.export({ format: 'jwk' }).d, pub: publicKey.export({ format: 'jwk' }).x };
}

function open(file) {
  if (file !== ':memory:') fs.mkdirSync(path.dirname(file), { recursive: true });
  const db = new DatabaseSync(file);
  db.exec(`
    PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS kv (k TEXT PRIMARY KEY, v TEXT);
    CREATE TABLE IF NOT EXISTS ledger (id INTEGER PRIMARY KEY AUTOINCREMENT, uid INTEGER NOT NULL, cents INTEGER NOT NULL, kind TEXT NOT NULL, src INTEGER DEFAULT 0, ref TEXT DEFAULT '', ts INTEGER NOT NULL);
    CREATE UNIQUE INDEX IF NOT EXISTS ledger_once ON ledger (uid, kind, ref) WHERE ref != '';
    CREATE TABLE IF NOT EXISTS withdrawals (id INTEGER PRIMARY KEY AUTOINCREMENT, uid INTEGER NOT NULL, cents INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'pending', ts INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS traffic (day TEXT NOT NULL, uid INTEGER NOT NULL, up INTEGER DEFAULT 0, down INTEGER DEFAULT 0, PRIMARY KEY (day, uid));
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY, name TEXT DEFAULT '', lang TEXT DEFAULT 'ru', created INTEGER NOT NULL,
      expires INTEGER NOT NULL DEFAULT 0, token TEXT UNIQUE NOT NULL, uuid TEXT NOT NULL, pass TEXT NOT NULL,
      ref INTEGER DEFAULT 0, trial INTEGER DEFAULT 0, paid INTEGER DEFAULT 0, warned INTEGER DEFAULT 0, banned INTEGER DEFAULT 0
    );
    CREATE TABLE IF NOT EXISTS payments (
      charge TEXT PRIMARY KEY, uid INTEGER NOT NULL, plan TEXT NOT NULL, stars INTEGER NOT NULL, days INTEGER NOT NULL, ts INTEGER NOT NULL
    );
    CREATE TABLE IF NOT EXISTS nodes (
      id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, host TEXT NOT NULL, secret TEXT UNIQUE NOT NULL,
      priv TEXT NOT NULL, pub TEXT NOT NULL, sid TEXT NOT NULL, sni TEXT NOT NULL,
      port INTEGER DEFAULT 443, hy2_port INTEGER DEFAULT 443, pin TEXT DEFAULT '', seen INTEGER DEFAULT 0, enabled INTEGER DEFAULT 1
    );
  `);
  // columns added after the first release
  const cols = db.prepare('PRAGMA table_info(nodes)').all().map((c) => c.name);
  const ucols = db.prepare('PRAGMA table_info(users)').all().map((c) => c.name);
  if (!ucols.includes('plan')) db.exec("ALTER TABLE users ADD COLUMN plan TEXT DEFAULT ''");
  if (!ucols.includes('bal')) db.exec('ALTER TABLE users ADD COLUMN bal INTEGER DEFAULT 0'); // partner balance, cents
  if (!ucols.includes('paid_at')) db.exec('ALTER TABLE users ADD COLUMN paid_at INTEGER DEFAULT 0');
  const pcols = db.prepare('PRAGMA table_info(payments)').all().map((c) => c.name);
  if (!pcols.includes('method')) db.exec("ALTER TABLE payments ADD COLUMN method TEXT DEFAULT 'stars'");
  if (!pcols.includes('usd')) db.exec('ALTER TABLE payments ADD COLUMN usd REAL DEFAULT 0');
  if (!pcols.includes('refunded')) db.exec('ALTER TABLE payments ADD COLUMN refunded INTEGER DEFAULT 0');
  for (const [c, def] of [['kind', "TEXT DEFAULT 'vps'"], ['ws_path', "TEXT DEFAULT ''"], ['rhost', "TEXT DEFAULT ''"], ['rport', 'INTEGER DEFAULT 0']]) {
    if (!cols.includes(c)) db.exec(`ALTER TABLE nodes ADD COLUMN ${c} ${def}`);
  }

  const q = (sql) => db.prepare(sql);
  const s = {
    getUser: q('SELECT * FROM users WHERE id = ?'),
    byToken: q('SELECT * FROM users WHERE token = ?'),
    insUser: q('INSERT INTO users (id, name, lang, created, token, uuid, pass, ref) VALUES (?, ?, ?, ?, ?, ?, ?, ?)'),
    updName: q('UPDATE users SET name = ?, lang = ? WHERE id = ?'),
    setExp: q('UPDATE users SET expires = ? WHERE id = ?'),
    active: q('SELECT id, uuid, pass, plan, paid_at FROM users WHERE expires > ? AND banned = 0 ORDER BY id'),
    insPay: q('INSERT OR IGNORE INTO payments (charge, uid, plan, stars, days, ts, method, usd) VALUES (?, ?, ?, ?, ?, ?, ?, ?)'),
    insNode: q('INSERT INTO nodes (name, host, secret, priv, pub, sid, sni) VALUES (?, ?, ?, ?, ?, ?, ?)'),
    nodes: q('SELECT * FROM nodes ORDER BY id'),
  };

  const store = {
    db,
    user: (id) => s.getUser.get(id) || null,
    userByToken: (t) => s.byToken.get(t) || null,

    // creates the user on first contact; ref is only taken for brand-new users and never from themselves
    ensureUser(from, ref = 0, now = Date.now()) {
      const name = [from.first_name, from.last_name].filter(Boolean).join(' ').slice(0, 64) || from.username || '';
      const lang = (from.language_code || 'ru').slice(0, 2);
      let u = store.user(from.id);
      if (u) {
        if (u.name !== name || u.lang !== lang) s.updName.run(name, lang, from.id);
        return { user: store.user(from.id), created: false };
      }
      const r = ref && ref !== from.id && store.user(ref) ? ref : 0;
      s.insUser.run(from.id, name, lang, now, newToken(), crypto.randomUUID(), newPass(), r);
      return { user: store.user(from.id), created: true };
    },

    // adds days on top of what is left (or from now if expired); returns the new expiry
    extend(id, days, now = Date.now()) {
      const u = store.user(id);
      if (!u) return 0;
      const exp = Math.max(u.expires, now) + Math.round(days * DAY);
      s.setExp.run(exp, id);
      return exp;
    },

    startTrial(id, days, now = Date.now()) {
      const u = store.user(id);
      if (!u || u.trial || u.expires > now) return 0;
      db.prepare("UPDATE users SET trial = 1, plan = 'trial' WHERE id = ?").run(id);
      return store.extend(id, days, now);
    },

    // new UUID, password and link: the old ones stop working on the next node sync
    resetKey(id) {
      db.prepare('UPDATE users SET token = ?, uuid = ?, pass = ? WHERE id = ?').run(newToken(), crypto.randomUUID(), newPass(), id);
      return store.user(id);
    },

    // admins (the owner) always get access, without paying
    activeUsers: (now = Date.now(), admins = []) => {
      const list = s.active.all(now);
      for (const id of admins) {
        if (list.some((u) => u.id === id)) continue;
        const u = store.user(id);
        if (u && !u.banned) list.push({ id: u.id, uuid: u.uuid, pass: u.pass, plan: u.plan, paid_at: u.paid_at });
      }
      return list;
    },

    // true only the first time a charge id is seen (Telegram may resend an update)
    recordPayment(charge, uid, plan, stars, days, now = Date.now(), method = 'stars', usd = 0) {
      const r = s.insPay.run(charge, uid, plan, stars, days, now, method, usd);
      if (!r.changes) return false;
      db.prepare('UPDATE users SET paid = paid + 1 WHERE id = ?').run(uid);
      return true;
    },

    addNode(name, host, sni = 'www.microsoft.com') {
      const k = realityKeys();
      const secret = crypto.randomBytes(24).toString('hex');
      const r = s.insNode.run(name, host, secret, k.priv, k.pub, crypto.randomBytes(4).toString('hex'), sni);
      return store.node(Number(r.lastInsertRowid));
    },
    // a node that runs as a Railway service (no own server): WebSocket via the Railway https domain
    // + optional Reality via a Railway TCP proxy. Found by its secret, created on first sight.
    railwayNode({ name, host, rhost = '', rport = 0, secret }) {
      let n = store.nodeBySecret(secret);
      const wsPath = '/' + crypto.createHash('sha256').update('ws:' + secret).digest('hex').slice(0, 20);
      if (!n) {
        const k = realityKeys();
        const r = db.prepare("INSERT INTO nodes (name, host, secret, priv, pub, sid, sni, kind, ws_path) VALUES (?, ?, ?, ?, ?, ?, ?, 'railway', ?)")
          .run(name, host, secret, k.priv, k.pub, crypto.randomBytes(4).toString('hex'), 'www.microsoft.com', wsPath);
        n = store.node(Number(r.lastInsertRowid));
      }
      db.prepare("UPDATE nodes SET name = ?, host = ?, rhost = ?, rport = ?, kind = 'railway', ws_path = ? WHERE id = ?")
        .run(name, host, rhost, Number(rport) || 0, wsPath, n.id);
      return store.node(n.id);
    },
    node: (id) => db.prepare('SELECT * FROM nodes WHERE id = ?').get(id) || null,
    nodeBySecret: (secret) => db.prepare('SELECT * FROM nodes WHERE secret = ?').get(secret) || null,
    nodes: () => s.nodes.all(),
    enabledNodes: () => s.nodes.all().filter((n) => n.enabled),
    setNodeEnabled: (id, on) => db.prepare('UPDATE nodes SET enabled = ? WHERE id = ?').run(on ? 1 : 0, id).changes > 0,
    touchNode(id, pin, now = Date.now()) {
      if (pin) db.prepare('UPDATE nodes SET seen = ?, pin = ? WHERE id = ?').run(now, pin, id);
      else db.prepare('UPDATE nodes SET seen = ? WHERE id = ?').run(now, id);
    },

    // users whose subscription ends within `ahead` ms and who were not warned about this expiry yet
    toWarn(now, ahead) {
      return db.prepare('SELECT * FROM users WHERE expires > ? AND expires <= ? AND warned != expires AND banned = 0').all(now, now + ahead);
    },
    markWarned: (id, exp) => db.prepare('UPDATE users SET warned = ? WHERE id = ?').run(exp, id),

    // bytes since the node's last report (counters are reset on every read)
    addTraffic(day, uid, up, down) {
      db.prepare('INSERT INTO traffic (day, uid, up, down) VALUES (?, ?, ?, ?) ON CONFLICT(day, uid) DO UPDATE SET up = up + excluded.up, down = down + excluded.down').run(day, uid, up, down);
    },
    userTrafficSince: (uid, day) => db.prepare('SELECT COALESCE(SUM(up + down), 0) AS b FROM traffic WHERE uid = ? AND day >= ?').get(uid, day).b,
    setPlan: (id, plan, now = Date.now()) => db.prepare('UPDATE users SET plan = ?, paid_at = ? WHERE id = ?').run(plan, now, id),
    trafficSince: (day) => db.prepare('SELECT COALESCE(SUM(up + down), 0) AS b, COUNT(DISTINCT uid) AS users FROM traffic WHERE day >= ?').get(day),
    topTraffic: (day, n = 5) => db.prepare('SELECT uid, SUM(up + down) AS b FROM traffic WHERE day >= ? GROUP BY uid ORDER BY b DESC LIMIT ?').all(day, n),
    paymentsSince: (ts) => db.prepare('SELECT method, COUNT(*) AS n, SUM(stars) AS stars, SUM(usd) AS usd FROM payments WHERE ts >= ? GROUP BY method').all(ts),
    // partner money. credit() is idempotent per (user, kind, payment)
    credit(uid, cents, kind, src = 0, ref = '', now = Date.now()) {
      const r = db.prepare('INSERT OR IGNORE INTO ledger (uid, cents, kind, src, ref, ts) VALUES (?, ?, ?, ?, ?, ?)').run(uid, cents, kind, src, ref, now);
      if (!r.changes) return false;
      db.prepare('UPDATE users SET bal = bal + ? WHERE id = ?').run(cents, uid);
      return true;
    },
    debit(uid, cents, kind, ref = '', now = Date.now()) {
      const r = db.prepare('UPDATE users SET bal = bal - ? WHERE id = ? AND bal >= ?').run(cents, uid, cents);
      if (!r.changes) return false;
      db.prepare('INSERT INTO ledger (uid, cents, kind, ref, ts) VALUES (?, ?, ?, ?, ?)').run(uid, -cents, kind, ref, now);
      return true;
    },
    refStats(uid) {
      const one = (sql, ...a) => Object.values(db.prepare(sql).get(...a))[0] || 0;
      return {
        l1: one('SELECT COUNT(*) FROM users WHERE ref = ?', uid),
        l2: one('SELECT COUNT(*) FROM users WHERE ref IN (SELECT id FROM users WHERE ref = ?)', uid),
        earned: one("SELECT SUM(cents) FROM ledger WHERE uid = ? AND kind IN ('ref1', 'ref2')", uid),
      };
    },
    commissionsSince: (ts) => (db.prepare("SELECT COALESCE(SUM(cents), 0) AS c FROM ledger WHERE kind IN ('ref1', 'ref2') AND ts >= ?").get(ts).c || 0),
    withdrawRequest(uid, cents, now = Date.now()) {
      if (!store.debit(uid, cents, 'withdraw', '', now)) return 0;
      return Number(db.prepare('INSERT INTO withdrawals (uid, cents, ts) VALUES (?, ?, ?)').run(uid, cents, now).lastInsertRowid);
    },
    withdrawal: (id) => db.prepare('SELECT * FROM withdrawals WHERE id = ?').get(id) || null,
    withdrawPaid: (id) => db.prepare("UPDATE withdrawals SET status = 'paid' WHERE id = ? AND status = 'pending'").run(id).changes > 0,
    withdrawDecline(id) {
      const w = store.withdrawal(id);
      if (!w || w.status !== 'pending') return false;
      db.prepare("UPDATE withdrawals SET status = 'declined' WHERE id = ?").run(id);
      store.credit(w.uid, w.cents, 'refund', 0, 'wd' + id);
      return true;
    },
    paidOutSince: (ts) => (db.prepare("SELECT COALESCE(SUM(cents), 0) AS c FROM withdrawals WHERE status = 'paid' AND ts >= ?").get(ts).c || 0),
    paymentsOf: (uid) => db.prepare('SELECT * FROM payments WHERE uid = ? ORDER BY ts').all(uid),
    markRefunded: (charge) => db.prepare('UPDATE payments SET refunded = 1 WHERE charge = ?').run(charge),
    endSub: (uid, now = Date.now()) => db.prepare('UPDATE users SET expires = MIN(expires, ?) WHERE id = ?').run(now, uid),
    allUsers: () => db.prepare('SELECT id, name, lang, banned FROM users ORDER BY id').all(),
    kvGet: (k) => (db.prepare('SELECT v FROM kv WHERE k = ?').get(k) || {}).v ?? null,
    kvSet: (k, v) => db.prepare('INSERT INTO kv (k, v) VALUES (?, ?) ON CONFLICT(k) DO UPDATE SET v = excluded.v').run(k, String(v)),

    stats(now = Date.now()) {
      const one = (sql, ...a) => Object.values(db.prepare(sql).get(...a))[0] || 0;
      return {
        users: one('SELECT COUNT(*) FROM users'),
        active: one('SELECT COUNT(*) FROM users WHERE expires > ?', now),
        paying: one('SELECT COUNT(*) FROM users WHERE paid > 0'),
        new24h: one('SELECT COUNT(*) FROM users WHERE created > ?', now - DAY),
        payments: one('SELECT COUNT(*) FROM payments'),
        stars: one('SELECT SUM(stars) FROM payments'),
        stars30d: one('SELECT SUM(stars) FROM payments WHERE ts > ?', now - 30 * DAY),
        usd: Math.round(one('SELECT SUM(usd) FROM payments') * 100) / 100,
        nodes: one('SELECT COUNT(*) FROM nodes WHERE enabled = 1'),
      };
    },
  };
  return store;
}

module.exports = { open, realityKeys, DAY };
