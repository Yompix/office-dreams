'use strict';
/* 6 дек (владелец: «чтоб всё хранилось, а не только у меня запоминалось»): аккаунты сайта студии yompix.github.io/studio.
   Без регистрации: при первом действии сайт получает id + секретный ключ (в базе — только хэш ключа).
   Профиль (библиотека, желаемое, опыт, значки, ник) хранится здесь и переносится на другое устройство кодом «id.ключ».
   Отзывы к проектам: один на аккаунт и проект, владельцу — в бота, скрыть: /revhide <id> <проект>.
   Спонсорство: ссылка t.me/<бот>?start=games_<id> привязывает Telegram к аккаунту; звёзды из game_sponsors этого
   Telegram дают аккаунту золотую рамку и значок «Спонсор». Чужой id в ссылке лишь «дарит» статус — ничего не открывает. */
const crypto = require('crypto');

const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET, POST, PUT, OPTIONS', 'access-control-allow-headers': 'content-type, authorization', 'access-control-max-age': '600' };
const ID_RE = /^[A-Za-z0-9_-]{12}$/;
const PID_RE = /^[a-z0-9_-]{1,32}$/;

function ensure(ctx) {
  if (ctx.siteReady) return;
  const db = ctx.db.raw;
  db.exec(`CREATE TABLE IF NOT EXISTS site_accounts (id TEXT PRIMARY KEY, key_hash TEXT NOT NULL, data TEXT, nick TEXT, xp INTEGER DEFAULT 0, tg INTEGER, created INTEGER, updated INTEGER, ip TEXT);
    CREATE INDEX IF NOT EXISTS site_accounts_tg ON site_accounts(tg);
    CREATE TABLE IF NOT EXISTS site_reviews (acc TEXT, pid TEXT, up INTEGER, text TEXT, lang TEXT, ts INTEGER, hidden INTEGER DEFAULT 0, PRIMARY KEY(acc, pid));
    CREATE INDEX IF NOT EXISTS site_reviews_p ON site_reviews(pid, ts DESC);
    CREATE TABLE IF NOT EXISTS site_items (tg INTEGER, item TEXT, price INTEGER, acc TEXT, ts INTEGER, PRIMARY KEY(tg, item));
    CREATE TABLE IF NOT EXISTS site_keys (hash TEXT PRIMARY KEY, acc TEXT NOT NULL, ts INTEGER, how TEXT);
    CREATE INDEX IF NOT EXISTS site_keys_acc ON site_keys(acc);
    CREATE TABLE IF NOT EXISTS site_ledger (id INTEGER PRIMARY KEY AUTOINCREMENT, tg INTEGER, delta INTEGER NOT NULL, kind TEXT NOT NULL, ref TEXT, acc TEXT, ts INTEGER, state TEXT);
    CREATE INDEX IF NOT EXISTS site_ledger_tg ON site_ledger(tg);
    CREATE TABLE IF NOT EXISTS site_mail (email TEXT PRIMARY KEY, acc TEXT NOT NULL, ph TEXT NOT NULL, ts INTEGER);
    CREATE INDEX IF NOT EXISTS site_mail_acc ON site_mail(acc);
    CREATE TABLE IF NOT EXISTS site_google (sub TEXT PRIMARY KEY, acc TEXT NOT NULL, email TEXT, ts INTEGER);
    CREATE INDEX IF NOT EXISTS site_google_acc ON site_google(acc);`);
  if (!db.prepare('PRAGMA table_info(site_accounts)').all().some((c) => c.name === 'equip')) db.exec('ALTER TABLE site_accounts ADD COLUMN equip TEXT');
  if (!db.prepare('PRAGMA table_info(site_accounts)').all().some((c) => c.name === 'nick_need')) db.exec('ALTER TABLE site_accounts ADD COLUMN nick_need TEXT');
  db.exec('CREATE TABLE IF NOT EXISTS site_nicks (k TEXT PRIMARY KEY, acc TEXT NOT NULL UNIQUE, ts INTEGER)');
  // 16 дек: старый ник после смены 14 дней держится за прежним владельцем (никто не выдаст себя за него перед его друзьями); смены ника — не чаще 5 в сутки
  db.exec('CREATE TABLE IF NOT EXISTS site_nick_hold (k TEXT PRIMARY KEY, acc TEXT NOT NULL, until INTEGER)');
  db.exec('CREATE TABLE IF NOT EXISTS site_nick_log (acc TEXT NOT NULL, ts INTEGER)');
  nickMigrate(ctx);
  ctx.siteReady = true;
}

const hash = (k) => crypto.createHash('sha256').update(String(k)).digest('hex');
const cleanNick = (s) => String(s || '').replace(/[^\p{L}\p{N} ._\-]/gu, '').replace(/\s+/g, ' ').trim().slice(0, 20);
/* 16 дек (владелец: «обезопасить пользователей от любых плохих сценариев»): нельзя назваться администрацией, студией
   или Telegram, в том числе похожими буквами («аdmin» с русской «а», «adm1n», «yоmpix»). Значок администратора ставит только сервер.
   Проверяется каждое слово ника отдельно (и части «ВотТак»), чтобы обычные ники не страдали: «Badminton», «Downer», «Modder» — можно.
   Смесь латиницы и кириллицы сама по себе не запрещена (владелец: людям с уже готовыми никами не придумывать заново) —
   одинаковые ники всё равно возможны, людей различает #метка рядом с ником. */
const LOOK = { 'а': 'a', 'в': 'b', 'г': 'r', 'п': 'n', 'ь': 'b', 'е': 'e', 'ё': 'e', 'є': 'e', 'к': 'k', 'м': 'm', 'н': 'h', 'о': 'o', 'р': 'p', 'с': 'c', 'т': 't', 'у': 'y', 'х': 'x', 'і': 'i', 'ї': 'i', 'ј': 'j', 'ѕ': 's', 'ԁ': 'd', 'ӏ': 'l', 'ո': 'n',
  'α': 'a', 'ο': 'o', 'ρ': 'p', 'ν': 'v', 'τ': 't', 'ι': 'i', 'κ': 'k', 'μ': 'm', 'ε': 'e', 'χ': 'x', 'υ': 'u', '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't', '8': 'b', 'l': 'i', '|': 'i', '@': 'a', '$': 's' };
const looks = (s) => [...String(s).toLowerCase().normalize('NFKD').replace(/\p{M}/gu, '')].map((c) => LOOK[c] || c).join('').replace(/[^\p{L}\p{N}]/gu, '');
// слово НАЧИНАЕТСЯ с этого — нельзя («Admin_Real», «Администрация», «TelegramSupport»)
const STRONG = ['admin', 'админ', 'адмін', 'moderator', 'модератор', 'yompix', 'telegram', 'телеграм', 'durov', 'дуров', 'official', 'официальн', 'офіційн'].map(looks);
// слово целиком — нельзя («Support», «Staff», «Owner»), а «Supporter» или «Staffy» — можно
const WORD = ['support', 'поддержка', 'підтримка', 'owner', 'владелец', 'власник', 'staff', 'yomp', 'mod', 'мод', 'adm', 'адм'].map(looks);
// весь ник целиком — нельзя
const SHORT = ['tg', 'тг', 'root', 'system', 'система', 'bot', 'бот'].map(looks);
function nickBad(nick) {
  const n = String(nick || '');
  const words = n.split(/[\s._-]+/).flatMap((w) => w.split(/(?<=\p{Ll})(?=\p{Lu})/u)).map(looks).filter(Boolean);
  if (words.some((w) => STRONG.some((r) => w.startsWith(r)) || WORD.includes(w))) return true;
  const x = looks(n);
  return STRONG.some((r) => x.startsWith(r)) || SHORT.includes(x) || WORD.includes(x);
}
/* 16 дек (владелец: «чтоб не могли создавать белеберду … и ники других если они есть»): ник у каждого свой.
   Сравниваем не буквы, а «как выглядит»: без регистра, без точек и пробелов, похожие буквы склеены (а/a, о/o/0, l/I/1, rn/m) —
   «Lite», «LITE», «L1te», «Lіte» с украинской і — один и тот же ник. Занят — значит занят (err 'taken'), старый ник остаётся.
   Новые ники ещё проверяются на набор букв с клавиатуры («qwerty», «фывап», «ааааа», «hjkdfsl») и на мат. */
const nickKey = (n) => looks(n).replace(/rn/g, 'm').replace(/vv/g, 'w').replace(/(.)\1+/g, '$1$1');   // «Liiite» = «Liite»
const VOW = /[aeiouyаеёиоуыэюяіїє]/;
const ROWS = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm', 'qazwsxedcrfvtgbyhnujmikolp', 'йцукенгшщзхъ', 'фывапролджэ', 'ячсмитьбю', '1234567890'];
const rowRun = (x) => { for (let i = 0; i + 5 <= x.length; i++) { const w = x.slice(i, i + 5), r = [...w].reverse().join(''); if (ROWS.some((k) => k.includes(w) || k.includes(r))) return true; } return false; };
const ROOTS = ['хуй', 'хуе', 'хуё', 'хуя', 'пизд', 'ебан', 'ебат', 'ёбан', 'еблан', 'уеб', 'бляд', 'блят', 'мудак', 'мудил', 'пидор', 'пидар', 'педик', 'гандон', 'шлюх', 'залуп', 'дебил', 'fuck', 'cunt', 'nigg', 'fagg', 'whore', 'hitler', 'гитлер', 'гітлер', 'нацист', 'pidor', 'pidar', 'pidr', 'pizd', 'blyad', 'blyat', 'bljad', 'ebat', 'eban', 'yeban', 'mudak', 'mudil', 'gandon', 'zalup', 'shluh', 'debil', 'huesos', 'хуесос'].map(looks);
const RWORD = ['сука', 'суки', 'shit', 'dick', 'bitch', 'чмо', 'лох', 'нахуй', 'porn', 'порно', 'sex', 'секс', 'suka', 'suki', 'xxx', 'nahui', 'nahuy', 'naxui', 'chmo'].map(looks);
function nickRude(n) {
  const x = looks(n), xu = x.replace(/y/g, 'u'), words = String(n).split(/[\s._-]+/).flatMap((w) => w.split(/(?<=\p{Ll})(?=\p{Lu})/u)).map(looks).filter(Boolean);
  return ROOTS.some((r) => x.includes(r) || xu.includes(r)) || words.some((w) => RWORD.includes(w) || RWORD.includes(w.replace(/y/g, 'u'))) || RWORD.includes(x);
}
// '' — нормальный ник; 'short' — меньше двух букв; 'junk' — набор букв; 'rude' — мат или оскорбление
function nickJunk(n) {
  const plain = String(n).toLowerCase().normalize('NFKD').replace(/\p{M}/gu, ''), letters = plain.replace(/[^\p{L}]/gu, '');
  if (letters.length < 2) return 'short';
  if (nickRude(n)) return 'rude';
  const flat = plain.replace(/[^\p{L}\p{N}]/gu, '');
  if (/(.)\1{3,}/u.test(flat) || /(.{2,3})\1{3,}/u.test(flat) || rowRun(flat)) return 'junk';
  for (const w of plain.split(/[^\p{L}]+/u).filter(Boolean)) {
    if (/[^aeiouyаеёиоуыэюяіїє\p{N}]{6,}/u.test(w) && /^[a-zа-яёіїєґ]+$/u.test(w)) return 'junk';   // 6+ согласных подряд
    if (w.length >= 7 && !VOW.test(w) && /^[a-zа-яёіїєґ]+$/u.test(w)) return 'junk';
  }
  if (letters.length >= 10 && /^[a-zа-яёіїєґ]+$/u.test(letters) && (letters.match(/[aeiouyаеёиоуыэюяіїє]/gu) || []).length / letters.length < 0.12) return 'junk';
  return '';
}
const nickProblem = (n) => (!n ? 'short' : nickBad(n) ? 'bad' : nickJunk(n));
// занять ник за аккаунтом ('' — получилось, 'taken' — уже чей-то). Старый ник аккаунта освобождается.
function claimNick(ctx, acc, n) {
  const k = nickKey(n);
  if (!k) return 'short';
  const o = ctx.db.get('SELECT acc FROM site_nicks WHERE k=?', k);
  if (o) return o.acc === acc ? '' : 'taken';
  const now = Date.now(), h = ctx.db.get('SELECT acc FROM site_nick_hold WHERE k=? AND until>?', k, now);
  if (h && h.acc !== acc) return 'taken';
  try {
    ctx.db.tx(() => {
      const old = ctx.db.get('SELECT k, ts FROM site_nicks WHERE acc=?', acc);
      // ник, который носили хотя бы 10 минут, держим за прежним владельцем (опечатки при наборе — нет)
      if (old && old.k !== k && now - (old.ts || 0) > 600e3) ctx.db.run('INSERT OR REPLACE INTO site_nick_hold(k,acc,until) VALUES(?,?,?)', old.k, acc, now + 14 * 864e5);
      ctx.db.run('DELETE FROM site_nicks WHERE acc=?', acc);
      ctx.db.run('DELETE FROM site_nick_hold WHERE k=? OR until<?', k, now);
      ctx.db.run('INSERT INTO site_nicks(k,acc,ts) VALUES(?,?,?)', k, acc, now);
    });
  } catch { return 'taken'; }
  return '';
}
// поставить новый ник аккаунту: проверка, занятость, запись. Возвращает { nick, err } (при ошибке ник прежний)
function setNick(ctx, a, raw) {
  const n = cleanNick(raw), cur = a.nick || '';
  if (!n || n === cur) return { nick: cur, err: '' };
  if (cur && nickKey(n) === nickKey(cur)) { ctx.db.run('UPDATE site_accounts SET nick=? WHERE id=?', n, a.id); return { nick: n, err: '' }; }   // «lite» → «Lite»
  const now = Date.now();
  if (cur && (ctx.db.get('SELECT COUNT(*) AS c FROM site_nick_log WHERE acc=? AND ts>?', a.id, now - 864e5) || {}).c >= 5) return { nick: cur, err: 'often' };
  const err = nickProblem(n) || claimNick(ctx, a.id, n);
  if (err) return { nick: cur, err, sug: err === 'taken' ? nickSuggest(ctx, a.id, n) : '' };
  ctx.db.run('UPDATE site_accounts SET nick=?, nick_need=NULL WHERE id=?', n, a.id);
  if (cur) { ctx.db.run('INSERT INTO site_nick_log(acc,ts) VALUES(?,?)', a.id, now); ctx.db.run('DELETE FROM site_nick_log WHERE ts<?', now - 2 * 864e5); }
  return { nick: n, err: '' };
}
// ник занят — один свободный похожий вариант (ник + число), чтобы не придумывать заново
function nickSuggest(ctx, acc, n) {
  const base = cleanNick(n).slice(0, 16).replace(/[ ._\-]+$/, '');
  if (!base || nickProblem(base) === 'bad') return '';
  const now = Date.now(), free = (x) => { const k = nickKey(x); return k && !nickProblem(x) && !ctx.db.get('SELECT 1 AS x FROM site_nicks WHERE k=?', k) && !ctx.db.get('SELECT 1 AS x FROM site_nick_hold WHERE k=? AND until>? AND acc<>?', k, now, acc); };
  for (let i = 0; i < 12; i++) { const x = base + (i < 6 ? 10 + crypto.randomInt(90) : 100 + crypto.randomInt(900)); if (free(x)) return x; }
  return '';
}
/* Один раз при обновлении: ники, которые уже есть. Первый по времени аккаунт оставляет ник, у остальных он снимается
   (nick_need = почему + какой был) — сайт один раз просит придумать новый и объясняет почему; всё остальное у них остаётся.
   Мат тоже снимается. «Похожие на администрацию» не трогаем (они и так скрыты в «Друзьях»). */
function nickMigrate(ctx) {
  const db = ctx.db;
  if (db.get('SELECT 1 AS x FROM site_nicks LIMIT 1')) return;
  const rows = db.all("SELECT id, nick, data FROM site_accounts WHERE nick IS NOT NULL AND nick<>'' ORDER BY created ASC, rowid ASC");
  if (!rows.length) return;
  let moved = 0;
  db.tx(() => {
    const seen = new Set();
    for (const r of rows) {
      const n = cleanNick(r.nick), k = nickKey(n);
      const why = !k ? '' : nickRude(n) ? 'rude' : seen.has(k) ? 'taken' : '';
      if (!why) { if (k) { seen.add(k); db.run('INSERT OR IGNORE INTO site_nicks(k,acc,ts) VALUES(?,?,?)', k, r.id, Date.now()); } continue; }
      let d = {}; try { d = JSON.parse(r.data || '{}') || {}; } catch {}
      d.nick = '';
      db.run('UPDATE site_accounts SET nick=?, nick_need=?, data=? WHERE id=?', '', JSON.stringify({ why, old: n }), JSON.stringify(d), r.id);
      moved++;
    }
  });
  if (moved) console.log('[site] nicks: ' + moved + ' duplicate or rude nicks asked to rename');
}
// новый аккаунт: ник из профиля браузера ставим через ту же проверку (занят или плохой — аккаунт без ника, сайт попросит)
function initNick(ctx, id, d) {
  if (!d.nick) return '';
  const r = setNick(ctx, { id, nick: '' }, d.nick);
  if (r.err) { d.nick = ''; ctx.db.run('UPDATE site_accounts SET data=? WHERE id=?', JSON.stringify(d), id); }
  d._sug = r.sug || '';
  return r.err;
}
const needOf = (r) => { try { return r.nick_need ? JSON.parse(r.nick_need) : null; } catch { return null; } };

const cleanText = (s, n) => String(s || '').replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, '').replace(/\n{3,}/g, '\n\n').trim().slice(0, n);
const ids = (a, n) => (Array.isArray(a) ? [...new Set(a.filter((x) => typeof x === 'string' && PID_RE.test(x)))].slice(0, n) : []);

// профиль от сайта — только известные поля и разумные размеры (сервер не верит клиенту)
function cleanData(d) {
  d = d && typeof d === 'object' ? d : {};
  const f = {};
  if (d.f && typeof d.f === 'object') for (const k of Object.keys(d.f).slice(0, 60)) if (/^[a-z0-9_]{1,40}$/i.test(k) && d.f[k]) f[k] = 1;
  return {
    xp: Math.max(0, Math.min(1e6, Math.floor(+d.xp || 0))),
    seen: ids(d.seen, 60), own: ids(d.own, 60), wish: ids(d.wish, 60), recent: ids(d.recent, 8),
    days: (Array.isArray(d.days) ? d.days.filter((x) => /^\d{4}-\d\d-\d\d$/.test(x)) : []).slice(-30),
    badges: (Array.isArray(d.badges) ? d.badges.filter((x) => /^[a-z]{2,16}$/.test(x)) : []).slice(0, 30),
    nick: nickBad(cleanNick(d.nick)) ? '' : cleanNick(d.nick), f,   // окончательно ник ставит setNick (уникальность)
  };
}

function rl(ctx, key, max, ms) {
  const now = Date.now(), m = (ctx.siteRL = ctx.siteRL || new Map()), h = (m.get(key) || []).filter((t) => now - t < ms);
  if (h.length >= max) return false;
  h.push(now); m.delete(key); m.set(key, h);   // свежие ключи — в конец
  if (m.size > 50000) {   // 16 дек: раньше очищали всё — заспамив ключами, сбрасывали все лимиты. Теперь убираем самые давние
    for (const k of m.keys()) { if (m.size <= 40000) break; m.delete(k); }
  }
  return true;
}

function auth(ctx, req) {
  const m = /^Bearer ([A-Za-z0-9_-]{12})\.([A-Za-z0-9_-]{20,64})$/.exec(req.headers.authorization || '');
  if (!m) return null;
  const r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', m[1]);
  if (!r) return null;
  const a = Buffer.from(r.key_hash), b = Buffer.from(hash(m[2]));
  if (a.length === b.length && crypto.timingSafeEqual(a, b)) return r;
  // 5 дек: вход через Telegram или QR даёт устройству свой ключ (site_keys); ключ — случайные 32 байта, поиск по хэшу
  return ctx.db.get('SELECT 1 AS x FROM site_keys WHERE hash=? AND acc=?', hash(m[2]), r.id) ? r : null;
}
// новый ключ для устройства, которое вошло в аккаунт (Telegram / QR с телефона)
function newKey(ctx, acc, how) {
  const key = crypto.randomBytes(24).toString('base64url');
  ctx.db.run('INSERT INTO site_keys(hash,acc,ts,how) VALUES(?,?,?,?)', hash(key), acc, Date.now(), how);
  return { id: acc, key };
}

const supStars = (ctx, tg) => (tg ? (ctx.db.get('SELECT COALESCE(SUM(stars),0) AS s FROM game_sponsors WHERE uid=?', tg) || { s: 0 }).s : 0);

/* 6 дек (владелец: «раз это Steam — надо пополнять»): кошелёк. Баланс = звёзды, оплаченные этим Telegram (game_sponsors),
   минус потраченное на предметы профиля (site_items). Предметы — за Telegram, поэтому видны на всех его аккаунтах сайта.
   Цены и список — только здесь (клиенту не верим). Деньгами не возвращаются (так и написано на сайте). */
/* 5 дек (владелец: «предметы какие-то простые, побольше интересного»): шесть мест — рамка, фон, цвет ника, эффект ника,
   титул под ником, питомец рядом с ником; редкость (c обычный, r редкий, e эпический, l легендарный) и сезонные — продаются
   только до until (купленное остаётся навсегда). Копия для показа — SHOP в studio/app.js. */
const SLOTS = ['frame', 'bg', 'color', 'fx', 'title', 'pet'];
const WINTER = '2027-01-15';
const it = (slot, price, r, until) => (until ? { slot, price, r, until } : { slot, price, r });
const SHOP = {
  f_neon: it('frame', 50, 'c'), f_fire: it('frame', 100, 'r'), f_ice: it('frame', 100, 'r'), f_rainbow: it('frame', 150, 'e'),
  f_gold: it('frame', 250, 'e'), f_glitch: it('frame', 200, 'e'), f_void: it('frame', 400, 'l'), f_snow: it('frame', 120, 'r', WINTER),
  b_city: it('bg', 75, 'c'), b_stars: it('bg', 75, 'c'), b_matrix: it('bg', 75, 'c'), b_aurora: it('bg', 150, 'r'),
  b_lava: it('bg', 150, 'r'), b_synth: it('bg', 200, 'e'), b_void: it('bg', 400, 'l'), b_snow: it('bg', 120, 'r', WINTER),
  c_pink: it('color', 30, 'c'), c_cyan: it('color', 30, 'c'), c_lime: it('color', 30, 'c'), c_violet: it('color', 30, 'c'), c_gold: it('color', 60, 'r'),
  x_glow: it('fx', 80, 'r'), x_rainbow: it('fx', 200, 'e'), x_glitch: it('fx', 250, 'e'), x_fire: it('fx', 300, 'l'),
  t_night: it('title', 60, 'c'), t_indie: it('title', 60, 'c'), t_hunter: it('title', 100, 'r'), t_legend: it('title', 500, 'l'), t_frost: it('title', 100, 'r', WINTER),
  p_cat: it('pet', 120, 'r'), p_ghost: it('pet', 120, 'r'), p_bat: it('pet', 120, 'r'), p_skull: it('pet', 200, 'e'), p_dragon: it('pet', 500, 'l'), p_tree: it('pet', 150, 'r', WINTER),
};
const onSale = (x, now) => !x.until || now < Date.parse(x.until + 'T23:59:59Z');
const spent = (ctx, tg) => (tg ? ctx.db.get('SELECT COALESCE(SUM(price),0) AS s FROM site_items WHERE tg=?', tg).s : 0);
// 5 дек: покупки игр авторов, чаевые, продвижение (минус), доля автора с продаж (плюс), вывод — журнал site_ledger
const ledger = (ctx, tg) => (tg ? ctx.db.get('SELECT COALESCE(SUM(delta),0) AS s FROM site_ledger WHERE tg=?', tg).s : 0);
const balanceOf = (ctx, tg) => Math.max(0, supStars(ctx, tg) - spent(ctx, tg) + ledger(ctx, tg));
function addLedger(ctx, tg, delta, kind, ref, acc, state) {
  return ctx.db.run('INSERT INTO site_ledger(tg,delta,kind,ref,acc,ts,state) VALUES(?,?,?,?,?,?,?)', tg || null, delta, kind, ref || null, acc || null, Date.now(), state || null).lastInsertRowid;
}
const owned = (ctx, tg) => (tg ? ctx.db.all('SELECT item FROM site_items WHERE tg=? ORDER BY ts', tg).map((r) => r.item) : []);
function equipOf(ctx, r) {   // надето — только то, чем Telegram аккаунта действительно владеет
  let e = {}; try { e = JSON.parse(r.equip || '{}') || {}; } catch {}
  const own = new Set(owned(ctx, r.tg)), out = {};
  for (const k of SLOTS) if (typeof e[k] === 'string' && SHOP[e[k]] && SHOP[e[k]].slot === k && own.has(e[k])) out[k] = e[k];
  return out;
}
function wallet(ctx, r) {
  const sup = supStars(ctx, r.tg);
  return { sup, tg: !!r.tg, bal: balanceOf(ctx, r.tg), items: owned(ctx, r.tg), equip: equipOf(ctx, r) };
}
const mailOf = (ctx, acc) => { const m = ctx.db.get('SELECT email FROM site_mail WHERE acc=?', acc); return m ? m.email.replace(/^(.)[^@]*(@.*)$/, '$1***$2') : ''; };
const googleOf = (ctx, acc) => { const g = ctx.db.get('SELECT email FROM site_google WHERE acc=?', acc); return g ? String(g.email || 'Google').replace(/^(.)[^@]*(@.*)$/, '$1***$2') : ''; };
const view = (ctx, r) => ({ ok: true, id: r.id, data: r.data ? JSON.parse(r.data) : null, nick: r.nick || '', nickNeed: needOf(r), mail: mailOf(ctx, r.id), google: googleOf(ctx, r.id), ...wallet(ctx, r) });
/* 5 дек (владелец: «верификация через почту или Google-сервисы, а не код переноса»): «Войти через Google».
   Сайт получает от Google ID-токен (Google Identity Services), сервер проверяет его у Google (tokeninfo):
   aud = наш GOOGLE_CLIENT_ID, издатель Google, не просрочен, почта подтверждена. Профиль: тот же Google → тот же аккаунт;
   устройство уже с профилем → Google привязывается к нему; есть аккаунт с такой же почтой (вход по почте) → он. */
async function googleCheck(ctx, cred) {
  if (ctx.siteGoogleCheck) return ctx.siteGoogleCheck(cred);
  const r = await fetch('https://oauth2.googleapis.com/tokeninfo?id_token=' + encodeURIComponent(cred), { signal: AbortSignal.timeout(8000) });
  if (!r.ok) return null;
  return r.json();
}

/* 5 дек (владелец: «не все захотят заходить через Telegram — сайт малоизвестный; почту вписали, пароль придумали»):
   вход по почте и паролю. Регистрация и смена пароля — только после кода из письма (6 цифр, 15 минут, 5 попыток).
   Пароль — scrypt с солью. Письма — Brevo (BREVO_KEY + MAIL_FROM на Railway); без них сайт этот способ не показывает.
   Кошелёк и покупки по-прежнему за Telegram (звёзды платятся там) — так и написано на сайте. */
const MAIL_RE = /^[^\s@<>()"',;:]{1,64}@[A-Za-z0-9.-]{1,190}\.[A-Za-z]{2,24}$/;
const CODE_TTL = 15 * 60e3;
/* 5 дек (владелец: «там платно пишет… найди способ»): вход по почте и паролю работает всегда, без сторонних сервисов.
   Письмо с кодом (Brevo) — только если в Railway есть BREVO_KEY + MAIL_FROM: тогда регистрация и сброс пароля через код.
   Без ключа: регистрация сразу, сброс пароля по почте недоступен (err 'nosend'; вход через привязанный Telegram). */
const mailOn = () => true;
const mailCode = (ctx) => !!(ctx.siteMailSend || (ctx.cfg.mail && ctx.cfg.mail.key && ctx.cfg.mail.from));
const normMail = (e) => { e = String(e || '').trim().toLowerCase(); return e.length <= 254 && MAIL_RE.test(e) && !e.includes('..') ? e : ''; };
/* 16 дек (владелец: «чтоб не могли создавать белеберду на почте»): письма с кодом пока не настроены, поэтому почту проверяем сами:
   у домена должна быть почта (MX-запись), временные почты-однодневки нельзя, «asdfgh@…» и «aaaaaa@…» — нельзя.
   Чужой настоящий адрес так не остановить — это умеет только письмо с кодом (BREVO_KEY на Railway). */
const TEMP_MAIL = new Set(['mailinator.com', 'guerrillamail.com', 'guerrillamail.net', 'sharklasers.com', 'grr.la', '10minutemail.com', '10minutemail.net', 'tempmail.com', 'temp-mail.org',
  'temp-mail.io', 'tempmail.net', 'tempmailo.com', 'throwawaymail.com', 'yopmail.com', 'yopmail.net', 'yopmail.fr', 'trashmail.com', 'trashmail.de', 'getnada.com', 'nada.email', 'dispostable.com',
  'maildrop.cc', 'mailnesia.com', 'mintemail.com', 'mohmal.com', 'emailondeck.com', 'fakeinbox.com', 'mailcatch.com', 'spamgourmet.com', 'tempinbox.com', 'mytemp.email', 'tempr.email',
  'discard.email', 'burnermail.io', 'moakt.com', 'tmail.ws', 'tmpmail.org', 'tmpmail.net', 'emailfake.com', 'generator.email', 'inboxkitten.com', 'mail.tm', 'mail.gw', 'cuvox.de',
  'armyspy.com', 'dayrep.com', 'einrot.com', 'fleckens.hu', 'gustr.com', 'jourrapide.com', 'rhyta.com', 'superrito.com', 'teleworm.us', 'mailpoof.com', 'spambox.us', 'trbvm.com', '1secmail.com',
  '1secmail.net', '1secmail.org', 'kzccv.com', 'qiott.com', 'wuuvo.com', 'icznn.com', 'ezztt.com', 'vjuum.com', 'laafd.com', 'txcct.com', 'byom.de', 'temp-mail.ru', 'tempmail.plus', 'firemail.cc', 'minuteinbox.com']);
const mxCache = new Map();
async function hasMail(ctx, dom) {
  if (ctx.siteMxCheck) return ctx.siteMxCheck(dom);   // тесты
  const c = mxCache.get(dom); if (c && Date.now() - c.ts < 864e5) return c.ok;
  const dns = require('dns').promises, t = (pr) => Promise.race([pr, new Promise((_, rej) => setTimeout(() => rej(Object.assign(new Error('t'), { code: 'TIMEOUT' })), 4000))]);
  const gone = (e) => e && (e.code === 'ENOTFOUND' || e.code === 'ENODATA');
  let ok = true;
  try { const mx = await t(dns.resolveMx(dom)); ok = mx.some((m) => m.exchange && m.exchange !== '.'); }
  catch (e) {
    if (gone(e)) { try { ok = (await t(dns.resolve4(dom))).length > 0; } catch (e2) { ok = !gone(e2); } }   // нет MX — бывает почта на самом домене
    // сеть или DNS не ответили — не мешаем человеку (ok остаётся true)
  }
  if (mxCache.size > 5000) mxCache.clear();
  mxCache.set(dom, { ok, ts: Date.now() });
  return ok;
}
async function mailJunk(ctx, email) {
  const [local, dom] = email.split('@');
  const parts = dom.split('.');
  for (let i = 0; i < parts.length - 1; i++) if (TEMP_MAIL.has(parts.slice(i).join('.'))) return 'temp';
  const lp = local.replace(/[^a-z0-9]/g, ''), lt = lp.replace(/[0-9]/g, '');
  if (/(.)\1{4,}/.test(lp) || (lt.length >= 5 && rowRun(lt) && lt.length <= 8 && ROWS.some((k) => k.includes(lt) || k.includes([...lt].reverse().join(''))))) return 'junk';
  if (!(await hasMail(ctx, dom))) return 'nomx';
  return '';
}
const goodPass = (p) => typeof p === 'string' && p.length >= 8 && p.length <= 128;
function passHash(p) { const salt = crypto.randomBytes(16); return salt.toString('base64url') + ':' + crypto.scryptSync(p, salt, 32, { N: 16384 }).toString('base64url'); }
function passOk(p, ph) {
  const [s, h] = String(ph || '').split(':'); if (!s || !h || typeof p !== 'string' || p.length > 128) return false;
  const a = crypto.scryptSync(p, Buffer.from(s, 'base64url'), 32, { N: 16384 }), b = Buffer.from(h, 'base64url');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}
const MAIL_T = {
  ru: ['Код для Yompix: %c', 'Твой код для входа на сайт Yompix Games:', 'Код действует 15 минут. Если это был не ты — просто удали письмо.'],
  uk: ['Код для Yompix: %c', 'Твій код для входу на сайт Yompix Games:', 'Код діє 15 хвилин. Якщо це був не ти — просто видали лист.'],
  en: ['Your Yompix code: %c', 'Your sign-in code for Yompix Games:', 'The code works for 15 minutes. If this was not you, just delete this e-mail.'],
};
async function sendMail(ctx, to, code, lang) {
  const t = MAIL_T[lang] || (['kk', 'be', 'ky', 'uz', 'tg', 'tk', 'hy', 'az'].includes(lang) ? MAIL_T.ru : MAIL_T.en);
  const subject = t[0].replace('%c', code), text = t[1] + '\n\n' + code + '\n\n' + t[2] + '\n\nhttps://yompix.github.io/studio/';
  const html = '<div style="font-family:Arial,sans-serif;max-width:480px;margin:auto;padding:24px;background:#0b0b0b;color:#f0eee6">' +
    '<p style="font-size:13px;letter-spacing:.1em;color:#9a9a96">YOMPIX GAMES</p><p style="font-size:16px">' + t[1] + '</p>' +
    '<p style="font-size:36px;font-weight:bold;letter-spacing:.3em;background:#fff;color:#000;padding:12px 18px;display:inline-block">' + code + '</p>' +
    '<p style="font-size:13px;color:#9a9a96">' + t[2] + '</p></div>';
  if (ctx.siteMailSend) return ctx.siteMailSend({ to, code, subject, text });
  const m = ctx.cfg.mail;
  const r = await fetch('https://api.brevo.com/v3/smtp/email', { method: 'POST', signal: AbortSignal.timeout(10000),
    headers: { 'api-key': m.key, 'content-type': 'application/json', accept: 'application/json' },
    body: JSON.stringify({ sender: { email: m.from, name: m.name || 'Yompix Games' }, to: [{ email: to }], subject, textContent: text, htmlContent: html }) });
  if (!r.ok) throw new Error('mail ' + r.status);
  return true;
}
const pendMap = (ctx) => { const P = (ctx.siteMailPend = ctx.siteMailPend || new Map()); if (P.size > 5000) for (const [k, v] of P) if (Date.now() - v.ts > CODE_TTL) P.delete(k); return P; };

function reviews(ctx, pid, acc) {
  const rows = ctx.db.all('SELECT r.acc, r.up, r.text, r.ts, r.lang, a.nick, a.tg, a.equip FROM site_reviews r JOIN site_accounts a ON a.id=r.acc WHERE r.pid=? AND r.hidden=0 ORDER BY r.ts DESC LIMIT 200', pid);
  const up = rows.filter((r) => r.up).length;
  const mine = acc ? ctx.db.get('SELECT up, text, ts FROM site_reviews WHERE acc=? AND pid=?', acc, pid) : null;
  return { ok: true, up, down: rows.length - up,
    list: rows.slice(0, 40).map((r) => ({ nick: r.nick || '', seed: r.acc.slice(0, 6), up: !!r.up, text: r.text || '', ts: r.ts, lang: r.lang || '', sup: supStars(ctx, r.tg) > 0, eq: equipOf(ctx, r), me: r.acc === acc })),
    mine: mine ? { up: !!mine.up, text: mine.text || '' } : null };
}

const LOGIN_TTL = 10 * 60e3;
function loginMap(ctx) {
  const L = (ctx.siteLogin = ctx.siteLogin || new Map()), now = Date.now();
  if (L.size > 2000) for (const [k, v] of L) if (now - v.ts > LOGIN_TTL) L.delete(k);
  return L;
}
// бот: человек нажал «Войти» — аккаунт сайта этого Telegram (самый «живой»), нет — новый, уже с Telegram
function loginTg(ctx, token, tg) {
  ensure(ctx);
  const L = loginMap(ctx), s = L.get(token);
  if (!s || Date.now() - s.ts > LOGIN_TTL || s.done || !Number.isInteger(tg) || tg <= 0) return null;
  let r = ctx.db.get('SELECT id FROM site_accounts WHERE tg=? ORDER BY xp DESC, updated DESC LIMIT 1', tg);
  let fresh = false;
  if (!r) {
    const id = crypto.randomBytes(9).toString('base64url'), now = Date.now();
    ctx.db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,tg,created,updated,ip) VALUES(?,?,?,?,?,?,?,?,?)', id, hash(crypto.randomBytes(24).toString('base64url')), JSON.stringify(cleanData({})), '', 0, tg, now, now, 'tg');
    r = { id }; fresh = true;
  }
  s.done = { ...newKey(ctx, r.id, 'tg'), how: 'tg' };
  return { id: r.id, fresh };
}
const loginAlive = (ctx, token) => { const s = loginMap(ctx).get(token); return !!s && Date.now() - s.ts <= LOGIN_TTL && !s.done; };

// Telegram, пришедший по ссылке t.me/<бот>?start=games_<id>, — к аккаунту сайта (для звания спонсора)
function linkTg(ctx, accId, tg) {
  ensure(ctx);
  if (!ID_RE.test(accId) || !Number.isInteger(tg) || tg <= 0) return false;
  return ctx.db.run('UPDATE site_accounts SET tg=? WHERE id=?', tg, accId).changes > 0;
}

/* 16 дек: чистка мусорных аккаунтов раз в сутки. Удаляется только совсем пустой аккаунт: нет ника, Telegram, почты, Google,
   опыта, игр в библиотеке, отзывов, покупок, своих игр, друзей, сообщений, постов, блокировки — и в нём ничего не меняли 90 дней. */
function sweepJunk(ctx, now) {
  ensure(ctx);
  now = now || Date.now();
  const db = ctx.db, have = new Set(db.all("SELECT name FROM sqlite_master WHERE type='table'").map((r) => r.name));
  const refs = [['site_mail', 'acc'], ['site_google', 'acc'], ['site_reviews', 'acc'], ['site_items', 'acc'], ['site_ledger', 'acc'], ['site_games', 'acc'], ['site_devs', 'acc'], ['site_owns', 'acc'],
    ['site_ekeys', 'acc'], ['site_friends', 'a'], ['site_friends', 'b'], ['site_posts', 'acc'], ['site_comments', 'acc'], ['site_msgs', 'fr'], ['site_msgs', 'too'], ['site_sban', 'acc'], ['site_sadmin', 'acc'],
    ['site_imgs', 'acc'], ['site_reports', 'acc']].filter(([t]) => have.has(t));
  const cond = refs.map(([t, c]) => `NOT EXISTS (SELECT 1 FROM ${t} WHERE ${t}.${c}=a.id)`).join(' AND ');
  const rows = db.all(`SELECT a.id, a.data FROM site_accounts a WHERE (a.nick IS NULL OR a.nick='') AND a.tg IS NULL AND COALESCE(a.xp,0)=0 AND a.nick_need IS NULL AND COALESCE(a.updated,a.created,0) < ?` + (cond ? ' AND ' + cond : '') + ' LIMIT 5000', now - 90 * 864e5);
  let n = 0;
  db.tx(() => {
    for (const r of rows) {
      let d = {}; try { d = JSON.parse(r.data || '{}') || {}; } catch {}
      if ((d.own || []).length || (d.wish || []).length || (d.seen || []).length || (d.badges || []).length) continue;
      db.run('DELETE FROM site_keys WHERE acc=?', r.id); db.run('DELETE FROM site_nicks WHERE acc=?', r.id); db.run('DELETE FROM site_accounts WHERE id=?', r.id); n++;
    }
  });
  if (n) console.log('[site] removed ' + n + ' empty accounts (untouched 90+ days)');
  return n;
}

function hideReview(ctx, acc, pid, hidden) {
  ensure(ctx);
  ctx.cache.siteScores = null;
  return ctx.db.run('UPDATE site_reviews SET hidden=? WHERE acc=? AND pid=?', hidden ? 1 : 0, acc, pid).changes > 0;
}

async function handle(ctx, req, res, p, url, ip, readBody) {
  if (!p.startsWith('/api/site/')) return false;
  ensure(ctx);
  const send = (st, o) => { res.writeHead(st, { 'content-type': 'application/json', 'cache-control': 'no-store', ...CORS }); res.end(JSON.stringify(o)); return true; };
  if (req.method === 'OPTIONS') { res.writeHead(204, CORS); res.end(); return true; }
  const body = async (n) => { try { return JSON.parse(await readBody(req, n)); } catch { return null; } };
  const now = Date.now();

  if (p === '/api/site/acc' && req.method === 'POST') {
    if (!rl(ctx, 'acc:' + ip, 8, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(32768);
    const id = crypto.randomBytes(9).toString('base64url'), key = crypto.randomBytes(24).toString('base64url');
    const d = cleanData(j && j.data);
    ctx.db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip) VALUES(?,?,?,?,?,?,?,?)', id, hash(key), JSON.stringify(d), '', d.xp, now, now, '');   // 16 дек: IP не храним (анонимная сеть)
    const nickErr = initNick(ctx, id, d), nickSug = d._sug || ''; delete d._sug;
    return send(200, { ok: true, id, key, data: d, sup: 0, nickErr, nickSug });
  }
  if (p === '/api/site/me') {
    const a = auth(ctx, req);
    if (!a) return send(401, { ok: false, err: 'auth' });
    if (req.method === 'GET') return send(200, view(ctx, a));
    if (req.method === 'PUT') {
      if (!rl(ctx, 'put:' + a.id, 120, 3600e3)) return send(429, { ok: false, err: 'slow' });
      const j = await body(32768);
      if (!j) return send(400, { ok: false, err: 'bad' });
      const d = cleanData(j.data);
      // 16 дек: пустой ник с нового устройства не стирает старый; новый ник — только свободный и нормальный (иначе остаётся прежний)
      const ns = setNick(ctx, a, cleanNick(j.data && j.data.nick));
      d.nick = ns.nick;
      ctx.db.run('UPDATE site_accounts SET data=?, xp=?, updated=? WHERE id=?', JSON.stringify(d), d.xp, now, a.id);
      const r2 = ctx.db.get('SELECT nick_need FROM site_accounts WHERE id=?', a.id) || {};
      return send(200, { ok: true, mail: mailOf(ctx, a.id), google: googleOf(ctx, a.id), ...wallet(ctx, a), nick: ns.nick, nickErr: ns.err, nickSug: ns.sug || '', nickBad: ns.err === 'bad', nickNeed: needOf(r2) });
    }
    return send(405, { ok: false });
  }
  if (p === '/api/site/shop' && req.method === 'GET') return send(200, { ok: true, shop: SHOP });
  /* 5 дек (владелец: «способы авторизации как в Стиме, но чтоб у нас удобнее»): вход без паролей.
     Сайт берёт одноразовый код входа (10 мин) и ждёт: подтверждают его в боте (t.me/<бот>?start=login_<код> → кнопка «Войти»)
     или телефоном, где профиль уже открыт (QR → ?login=<код> → «Войти на том устройстве»). Устройство получает свой ключ. */
  if (p === '/api/site/login' && req.method === 'POST') {
    if (!rl(ctx, 'login:' + ip, 30, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const L = loginMap(ctx), token = crypto.randomBytes(16).toString('base64url');
    L.set(token, { ts: now, done: null });
    return send(200, { ok: true, token, ttl: LOGIN_TTL });
  }
  let lm = /^\/api\/site\/login\/([A-Za-z0-9_-]{22})(\/ok)?$/.exec(p);
  if (lm) {
    const L = loginMap(ctx), s = L.get(lm[1]);
    if (!s || now - s.ts > LOGIN_TTL) return send(200, { ok: false, err: 'gone' });
    if (!lm[2] && req.method === 'GET') {
      if (!s.done) return send(200, { ok: true, state: 'wait' });
      L.delete(lm[1]);   // ключ отдаётся один раз
      const r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', s.done.id);
      return send(200, { ok: true, state: 'done', id: s.done.id, key: s.done.key, how: s.done.how, data: r && r.data ? JSON.parse(r.data) : null });
    }
    if (lm[2] && req.method === 'POST') {
      const a = auth(ctx, req);
      if (!a) return send(401, { ok: false, err: 'auth' });
      if (s.done) return send(200, { ok: false, err: 'used' });
      s.done = { ...newKey(ctx, a.id, 'qr'), how: 'qr' };
      return send(200, { ok: true });
    }
    return send(405, { ok: false });
  }
  if (p === '/api/site/mail' && req.method === 'GET') return send(200, { ok: true, on: mailOn(ctx), code: mailCode(ctx), google: (ctx.cfg.googleClientId || '') });
  if (p === '/api/site/google' && req.method === 'POST') {
    const cid = ctx.cfg.googleClientId;
    if (!cid) return send(200, { ok: false, err: 'off' });
    if (!rl(ctx, 'gg:' + ip, 30, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = (await body(8192)) || {};
    const cred = typeof j.credential === 'string' && j.credential.length < 4096 && /^[A-Za-z0-9_\-.]+$/.test(j.credential) ? j.credential : '';
    if (!cred) return send(400, { ok: false, err: 'bad' });
    let c = null; try { c = await googleCheck(ctx, cred); } catch (e) { console.error('[site] google', e.message); return send(200, { ok: false, err: 'send' }); }
    const ok = c && c.aud === cid && ['accounts.google.com', 'https://accounts.google.com'].includes(c.iss) && +c.exp * 1000 > now && /^\d{5,30}$/.test(String(c.sub || ''));
    if (!ok) return send(200, { ok: false, err: 'google' });
    const sub = String(c.sub), email = c.email_verified === true || c.email_verified === 'true' ? normMail(c.email) : '';
    let acc = (ctx.db.get('SELECT acc FROM site_google WHERE sub=?', sub) || {}).acc;
    if (!acc) {
      const a = req.headers.authorization ? auth(ctx, req) : null;
      if (a && !ctx.db.get('SELECT 1 AS x FROM site_google WHERE acc=?', a.id)) acc = a.id;
      else if (email && ctx.db.get('SELECT acc FROM site_mail WHERE email=?', email)) acc = ctx.db.get('SELECT acc FROM site_mail WHERE email=?', email).acc;
      else {
        acc = crypto.randomBytes(9).toString('base64url'); const d = cleanData(j.data);
        ctx.db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip) VALUES(?,?,?,?,?,?,?,?)', acc, hash(crypto.randomBytes(24).toString('base64url')), JSON.stringify(d), '', d.xp, now, now, 'google');
        initNick(ctx, acc, d);
      }
      ctx.db.run('INSERT OR IGNORE INTO site_google(sub,acc,email,ts) VALUES(?,?,?,?)', sub, acc, email, now);
    }
    const k = newKey(ctx, acc, 'google'), r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', acc);
    return send(200, { ok: true, id: k.id, key: k.key, how: 'google', data: r && r.data ? JSON.parse(r.data) : null });
  }
  let mm = /^\/api\/site\/mail\/(reg|code|login|reset)$/.exec(p);
  if (mm && req.method === 'POST') {
    if (!mailOn(ctx)) return send(200, { ok: false, err: 'off' });
    const j = (await body(2048)) || {}, email = normMail(j.email), act = mm[1];
    if (!email) return send(200, { ok: false, err: 'email' });
    const P = pendMap(ctx), lang = String(j.lang || '').slice(0, 5);
    const keyOut = (acc, how) => { const k = newKey(ctx, acc, how), r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', acc); return send(200, { ok: true, id: k.id, key: k.key, how, data: r && r.data ? JSON.parse(r.data) : null }); };
    if (act === 'login') {
      if (!rl(ctx, 'ml:' + ip, 20, 3600e3) || !rl(ctx, 'mle:' + email, 10, 3600e3)) return send(429, { ok: false, err: 'slow' });
      const m = ctx.db.get('SELECT * FROM site_mail WHERE email=?', email);
      if (!m || !passOk(j.pass, m.ph)) return send(200, { ok: false, err: 'wrong' });
      return keyOut(m.acc, 'mail');
    }
    if (act === 'reg' || act === 'reset') {
      if (!rl(ctx, 'mr:' + ip, 10, 3600e3) || !rl(ctx, 'mre:' + email, 4, 3600e3)) return send(429, { ok: false, err: 'slow' });
      const have = ctx.db.get('SELECT acc FROM site_mail WHERE email=?', email);
      if (act === 'reg') {
        if (!goodPass(j.pass)) return send(200, { ok: false, err: 'pass' });
        if (have) return send(200, { ok: false, err: 'taken' });
        const mj = await mailJunk(ctx, email); if (mj) return send(200, { ok: false, err: 'email', why: mj });
      } else {
        if (!goodPass(j.pass)) return send(200, { ok: false, err: 'pass' });
        if (!have) return send(200, { ok: true, ttl: CODE_TTL });   // не выдаём, есть ли такая почта
      }
      const a = act === 'reg' && req.headers.authorization ? auth(ctx, req) : null;
      if (a && ctx.db.get('SELECT 1 AS x FROM site_mail WHERE acc=?', a.id)) return send(200, { ok: false, err: 'has' });
      if (!mailCode(ctx)) {
        if (act === 'reset') return send(200, { ok: false, err: 'nosend' });
        return regDone(passHash(j.pass), a ? a.id : null);
      }
      const code = String(crypto.randomInt(0, 1e6)).padStart(6, '0');
      try { await sendMail(ctx, email, code, lang); } catch (e) { console.error('[site] mail', e.message); return send(200, { ok: false, err: 'send' }); }
      P.set(email, { kind: act, code: hash(code), ph: passHash(j.pass), acc: a ? a.id : null, ts: now, tries: 0 });
      return send(200, { ok: true, ttl: CODE_TTL });
    }
    function regDone(ph, hint) {
      if (ctx.db.get('SELECT 1 AS x FROM site_mail WHERE email=?', email)) return send(200, { ok: false, err: 'taken' });
      let acc = hint && ctx.db.get('SELECT id FROM site_accounts WHERE id=?', hint) && !ctx.db.get('SELECT 1 AS x FROM site_mail WHERE acc=?', hint) ? hint : null;
      if (!acc) {
        acc = crypto.randomBytes(9).toString('base64url');
        const d = cleanData(j.data);
        ctx.db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip) VALUES(?,?,?,?,?,?,?,?)', acc, hash(crypto.randomBytes(24).toString('base64url')), JSON.stringify(d), '', d.xp, now, now, 'mail');
        initNick(ctx, acc, d);
      }
      ctx.db.run('INSERT INTO site_mail(email,acc,ph,ts) VALUES(?,?,?,?)', email, acc, ph, now);
      return keyOut(acc, 'mail');
    }
    // act === 'code'
    if (!rl(ctx, 'mc:' + ip, 40, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const s = P.get(email);
    if (!s || now - s.ts > CODE_TTL || s.tries >= 5) { P.delete(email); return send(200, { ok: false, err: 'gone' }); }
    const c = String(j.code || '').replace(/\D/g, '');
    if (c.length !== 6 || hash(c) !== s.code) { s.tries++; return send(200, { ok: false, err: 'code', left: 5 - s.tries }); }
    P.delete(email);
    if (s.kind === 'reset') {
      const m = ctx.db.get('SELECT acc FROM site_mail WHERE email=?', email);
      if (!m) return send(200, { ok: false, err: 'gone' });
      ctx.db.run('UPDATE site_mail SET ph=? WHERE email=?', s.ph, email);
      return keyOut(m.acc, 'mail');
    }
    return regDone(s.ph, s.acc);
  }
  if ((p === '/api/site/buy' || p === '/api/site/equip') && req.method === 'POST') {
    const a = auth(ctx, req);
    if (!a) return send(401, { ok: false, err: 'auth' });
    if (!rl(ctx, 'shop:' + a.id, 60, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(1024);
    const item = j && j.item;
    if (p === '/api/site/buy') {
      const it = typeof item === 'string' && Object.prototype.hasOwnProperty.call(SHOP, item) ? SHOP[item] : null;
      if (!it) return send(400, { ok: false, err: 'bad' });
      if (!onSale(it, now) && !owned(ctx, a.tg).includes(item)) return send(200, { ok: false, err: 'gone', ...wallet(ctx, a) });
      if (!a.tg) return send(200, { ok: false, err: 'link' });
      let err = null;
      ctx.db.tx(() => {   // проверка баланса и покупка — одним шагом (две вкладки не потратят дважды)
        if (ctx.db.get('SELECT 1 AS x FROM site_items WHERE tg=? AND item=?', a.tg, item)) { err = 'have'; return; }
        if (balanceOf(ctx, a.tg) < it.price) { err = 'money'; return; }
        ctx.db.run('INSERT INTO site_items(tg,item,price,acc,ts) VALUES(?,?,?,?,?)', a.tg, item, it.price, a.id, now);
        let e = {}; try { e = JSON.parse(a.equip || '{}') || {}; } catch {}
        e[it.slot] = item;   // купил — сразу надето
        ctx.db.run('UPDATE site_accounts SET equip=? WHERE id=?', JSON.stringify(e), a.id);
      });
      const r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', a.id);
      return send(200, { ok: !err || err === 'have', err, ...wallet(ctx, r) });   // «нет денег» — обычный ответ, не ошибка
    }
    const slot = j && j.slot;
    if (!SLOTS.includes(slot)) return send(400, { ok: false, err: 'bad' });
    if (item != null && !(typeof item === 'string' && SHOP[item] && SHOP[item].slot === slot && owned(ctx, a.tg).includes(item))) return send(400, { ok: false, err: 'own' });
    let e = {}; try { e = JSON.parse(a.equip || '{}') || {}; } catch {}
    if (item == null) delete e[slot]; else e[slot] = item;
    ctx.db.run('UPDATE site_accounts SET equip=? WHERE id=?', JSON.stringify(e), a.id);
    return send(200, { ok: true, ...wallet(ctx, { ...a, equip: JSON.stringify(e) }) });
  }
  if (p === '/api/site/reviews' && req.method === 'GET') {
    const pid = String(url.searchParams.get('pid') || '');
    if (!PID_RE.test(pid)) return send(400, { ok: false });
    const a = req.headers.authorization ? auth(ctx, req) : null;
    return send(200, reviews(ctx, pid, a && a.id));
  }
  if (p === '/api/site/reviews' && req.method === 'POST') {
    const a = auth(ctx, req);
    if (!a) return send(401, { ok: false, err: 'auth' });
    if (!rl(ctx, 'rev:' + a.id, 10, 3600e3) || !rl(ctx, 'revip:' + ip, 20, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(8192);
    const pid = String((j && j.pid) || '');
    if (!PID_RE.test(pid) || typeof j.up !== 'boolean') return send(400, { ok: false, err: 'bad' });
    const text = cleanText(j.text, 800), lang = /^[a-z]{2}$/.test(j.lang || '') ? j.lang : '';
    const old = ctx.db.get('SELECT hidden FROM site_reviews WHERE acc=? AND pid=?', a.id, pid);
    ctx.db.run('INSERT INTO site_reviews(acc,pid,up,text,lang,ts,hidden) VALUES(?,?,?,?,?,?,?) ON CONFLICT(acc,pid) DO UPDATE SET up=excluded.up, text=excluded.text, lang=excluded.lang, ts=excluded.ts',
      a.id, pid, j.up ? 1 : 0, text, lang, now, old ? old.hidden : 0);
    ctx.cache.siteScores = null;
    if (text) {   // владельцу — чтобы видеть, что пишут, и скрыть плохое
      const e = (x) => String(x).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
      const msg = `💬 <b>Отзыв на сайте</b> · ${e(pid)} · ${j.up ? '👍' : '👎'}\n<b>${e(a.nick || 'Игрок')}</b>: ${e(text)}\n\nСкрыть: <code>/revhide ${a.id} ${pid}</code>`;
      const to = [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
      Promise.all(to.map((id) => ctx.tg.call('sendMessage', { chat_id: id, text: msg, parse_mode: 'HTML' }).catch(() => null))).catch(() => null);
    }
    return send(200, reviews(ctx, pid, a.id));
  }
  // сводка оценок всех проектов — для карточек магазина
  if (p === '/api/site/scores' && req.method === 'GET') {
    const c = ctx.cache.siteScores;
    if (!c || now - c.at > 60e3) {
      const v = {};
      for (const r of ctx.db.all('SELECT pid, SUM(up) AS up, COUNT(*) AS n FROM site_reviews WHERE hidden=0 GROUP BY pid')) v[r.pid] = { up: r.up, down: r.n - r.up };
      ctx.cache.siteScores = { at: now, v };
    }
    return send(200, { ok: true, scores: ctx.cache.siteScores.v });
  }
  // 16 дек: друзья, сообщения, лента, подарки (server/social.js)
  if (p.startsWith('/api/site/s/')) return require('./social.js').handle(ctx, req, res, p, url, ip, send, body, auth, rl);
  // 6 дек: игры авторов (server/sitegames.js)
  const G = await require('./sitegames.js').handle(ctx, req, res, p, url, ip, send, body, auth, rl);
  if (G) return true;
  return send(404, { ok: false });
}

module.exports = { handle, sweepJunk, nickJunk, nickBad, nickKey, needOf, setNick, nickProblem, equipOf, supStars, linkTg, hideReview, cleanData, ensure, SHOP, SLOTS, loginTg, loginAlive, addLedger, balanceOf, auth, balance: (ctx, tg) => { ensure(ctx); return balanceOf(ctx, tg); } };
