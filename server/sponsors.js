'use strict';
/* Sponsors of the browser games (YOMPIX GAMES): donations in Telegram Stars through the bot, shown as a public sponsors list.
   Flow: the games site links to t.me/<bot>?start=games -> the bot sends Stars invoices -> a paid donation lands in
   (table game_sponsors — not purchases, so it never verifies anyone or touches the Office Dreams fund/airdrop) -> GET /api/games/sponsors lists them. */
const crypto = require('crypto');
const L7 = require('./lang7.js');

const AMOUNTS = [50, 100, 250, 500, 1000];
const SKU = 'gdonate';

const cleanName = (s) => String(s || '').replace(/[^\p{L}\p{N} ._\-]/gu, '').replace(/\s+/g, ' ').trim().slice(0, 24);
const kvGet = (ctx, k) => { const r = ctx.db.get('SELECT v FROM kv WHERE k=?', k); return r ? r.v : null; };
const kvSet = (ctx, k, v) => (v == null ? ctx.db.run('DELETE FROM kv WHERE k=?', k) : ctx.db.run('INSERT INTO kv(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v', k, String(v)));

function donateLink(cfg) { return cfg.botUsername ? `https://t.me/${cfg.botUsername}?start=games` : ''; }

// 31 дек: счёт — за поддержку всей студии, а не одной игры (владелец); порядок языков — lang7.js. Название счёта не длиннее 32 знаков (предел Telegram)
const INV_TITLE = ['Поддержать Yompix Games', 'Підтримати Yompix Games', 'Support Yompix Games', 'Apoyar a Yompix Games', 'Apoiar a Yompix Games', 'Yompix Games unterstützen', 'Soutenir Yompix Games', 'Wesprzyj Yompix Games', 'Yompix Games’e destek ol', 'Sostieni Yompix Games'];
const INV_DESC = [
  'На разработку игр студии и сервер. Имя появится в списке спонсоров на сайте и в браузерной версии Hush Till Six.',
  'На розробку ігор студії та сервер. Ім\'я з\'явиться у списку спонсорів на сайті та в браузерній версії Hush Till Six.',
  'For the studio\'s game development and server. Your name will appear in the sponsor list on the website and in the browser version of Hush Till Six.',
  'Para el desarrollo de los juegos del estudio y el servidor. Tu nombre aparecerá en la lista de patrocinadores de la web y en la versión de navegador de Hush Till Six.',
  'Para o desenvolvimento dos jogos do estúdio e o servidor. Seu nome vai aparecer na lista de patrocinadores do site e na versão de navegador de Hush Till Six.',
  'Für die Spieleentwicklung des Studios und den Server. Ihr Name erscheint in der Sponsorenliste auf der Website und in der Browserversion von Hush Till Six.',
  'Pour le développement des jeux du studio et le serveur. Votre nom apparaîtra dans la liste des sponsors du site et dans la version navigateur de Hush Till Six.',
  'Na tworzenie gier studia i serwer. Twoje imię pojawi się na liście sponsorów na stronie i w przeglądarkowej wersji Hush Till Six.',
  'Stüdyonun oyun geliştirmesi ve sunucu için. Adınız sitedeki sponsor listesinde ve Hush Till Six’in tarayıcı sürümünde yer alacak.',
  'Per lo sviluppo dei giochi dello studio e per il server. Il tuo nome apparirà nella lista degli sponsor sul sito e nella versione browser di Hush Till Six.',
];
const INV_LABEL = ['Поддержка', 'Підтримка', 'Support', 'Apoyo', 'Apoio', 'Unterstützung', 'Soutien', 'Wsparcie', 'Destek', 'Sostegno'];
const THANKS = [
  (n, nm) => `❤️ Спасибо за ${n} ⭐! Теперь вы спонсор <b>Yompix Games</b> 🤝\n\n🎬 Имя «${nm}» появится в списке спонсоров на сайте и в браузерной версии Hush Till Six (обновляется за минуту).\n\n✏️ Изменить имя: /sponsor Имя\n🙈 Скрыть себя: /sponsor -`,
  (n, nm) => `❤️ Дякуємо за ${n} ⭐! Тепер ви спонсор <b>Yompix Games</b> 🤝\n\n🎬 Ім'я «${nm}» з'явиться у списку спонсорів на сайті та в браузерній версії Hush Till Six (оновлюється за хвилину).\n\n✏️ Змінити ім'я: /sponsor Ім'я\n🙈 Сховати себе: /sponsor -`,
  (n, nm) => `❤️ Thank you for ${n} ⭐! You are now a <b>Yompix Games</b> sponsor 🤝\n\n🎬 The name “${nm}” will appear in the sponsor list on the website and in the browser version of Hush Till Six (updates within a minute).\n\n✏️ Change name: /sponsor Name\n🙈 Hide yourself: /sponsor -`,
  (n, nm) => `❤️ ¡Gracias por ${n} ⭐! Ahora eres patrocinador de <b>Yompix Games</b> 🤝\n\n🎬 El nombre «${nm}» aparecerá en la lista de patrocinadores de la web y en la versión de navegador de Hush Till Six (se actualiza en un minuto).\n\n✏️ Cambiar nombre: /sponsor Nombre\n🙈 Ocultarte: /sponsor -`,
  (n, nm) => `❤️ Obrigado por ${n} ⭐! Agora você patrocina a <b>Yompix Games</b> 🤝\n\n🎬 O nome “${nm}” vai aparecer na lista de patrocinadores do site e na versão de navegador de Hush Till Six (atualiza em um minuto).\n\n✏️ Mudar nome: /sponsor Nome\n🙈 Ocultar-se: /sponsor -`,
  (n, nm) => `❤️ Danke für ${n} ⭐! Sie sind jetzt Sponsor von <b>Yompix Games</b> 🤝\n\n🎬 Der Name „${nm}“ erscheint in der Sponsorenliste auf der Website und in der Browserversion von Hush Till Six (wird innerhalb einer Minute aktualisiert).\n\n✏️ Namen ändern: /sponsor Name\n🙈 Ausblenden: /sponsor -`,
  (n, nm) => `❤️ Merci pour ${n} ⭐ ! Vous êtes désormais sponsor de <b>Yompix Games</b> 🤝\n\n🎬 Le nom « ${nm} » apparaîtra dans la liste des sponsors du site et dans la version navigateur de Hush Till Six (mise à jour en une minute).\n\n✏️ Changer de nom : /sponsor Nom\n🙈 Vous masquer : /sponsor -`,
  (n, nm) => `❤️ Dziękujemy za ${n} ⭐! Od teraz sponsorujesz <b>Yompix Games</b> 🤝\n\n🎬 Imię „${nm}” pojawi się na liście sponsorów na stronie i w przeglądarkowej wersji Hush Till Six (aktualizacja w ciągu minuty).\n\n✏️ Zmień imię: /sponsor Imię\n🙈 Ukryj się: /sponsor -`,
  (n, nm) => `❤️ ${n} ⭐ için teşekkürler! Artık <b>Yompix Games</b> sponsorusunuz 🤝\n\n🎬 “${nm}” adı sitedeki sponsor listesinde ve Hush Till Six’in tarayıcı sürümünde yer alacak (bir dakika içinde güncellenir).\n\n✏️ Adı değiştir: /sponsor Ad\n🙈 Gizlen: /sponsor -`,
  (n, nm) => `❤️ Grazie per ${n} ⭐! Ora sostieni <b>Yompix Games</b> come sponsor 🤝\n\n🎬 Il nome “${nm}” apparirà nella lista degli sponsor sul sito e nella versione browser di Hush Till Six (si aggiorna entro un minuto).\n\n✏️ Cambia nome: /sponsor Nome\n🙈 Nasconditi: /sponsor -`,
];
// nameHtml — уже экранированное имя
const thanks = (lang, n, nameHtml) => L7.pick(THANKS, lang)(n, nameHtml);

const invoiceText = (lang) => ({ title: L7.pick(INV_TITLE, lang), description: L7.pick(INV_DESC, lang), label: L7.pick(INV_LABEL, lang) });

// the invoice buttons the bot sends after /start games
async function invoiceMarkup(ctx, uid, lang) {
  const rows = [], { title, description, label } = invoiceText(lang);
  for (const n of AMOUNTS) {
    const r = await ctx.tg.call('createInvoiceLink', {
      title, description,
      payload: `${uid}:${SKU}:${n}:${crypto.randomBytes(4).toString('hex')}`,
      provider_token: '', currency: 'XTR', prices: [{ label, amount: n }],
    });
    if (r && r.ok) rows.push({ text: `⭐ ${n}`, url: r.result });
  }
  const kb = [];
  for (let i = 0; i < rows.length; i += 3) kb.push(rows.slice(i, i + 3));
  return kb.length ? { inline_keyboard: kb } : null;
}

const validCheckout = (q, parts) => parts[1] === SKU && Number(parts[0]) === q.from.id && q.currency === 'XTR' && AMOUNTS.includes(q.total_amount) && q.total_amount === Number(parts[2]);

// idempotent: Telegram may deliver successful_payment more than once
// as — имя, которое человек сам написал на странице доната (server/donate.js); без него — имя из Telegram
function record(ctx, from, chargeId, stars, now = Date.now(), as = '') {
  const name = cleanName(kvGet(ctx, 'gsp_name:' + from.id) || as || from.first_name || from.username) || 'Аноним';
  const ins = ctx.db.run('INSERT OR IGNORE INTO game_sponsors(charge_id,uid,stars,ts,name) VALUES(?,?,?,?,?)', String(chargeId), from.id, stars, now, name);
  ctx.cache.gsponsors = null;
  return { ok: true, dup: !ins.changes, name };
}

// the donor's own settings: /sponsor <name>, /sponsor - (hide), /sponsor + (show again)
function setOwn(ctx, uid, arg) {
  if (arg === '-') { kvSet(ctx, 'gsp_hide:' + uid, 1); ctx.cache.gsponsors = null; return 'Готово: тебя не видно в списке спонсоров Yompix Games. Вернуть: /sponsor +'; }
  if (arg === '+') { kvSet(ctx, 'gsp_hide:' + uid, null); ctx.cache.gsponsors = null; return 'Готово: ты снова в списке спонсоров Yompix Games.'; }
  const n = cleanName(arg);
  if (!n) return 'Напиши имя для списка спонсоров: /sponsor Имя\nСкрыть себя: /sponsor -';
  kvSet(ctx, 'gsp_name:' + uid, n); ctx.cache.gsponsors = null;
  return `Готово: в списке спонсоров ты будешь как «${n}».`;
}

// owner moderation: hide or show a sponsor by Telegram id
function setHidden(ctx, uid, hidden) { kvSet(ctx, 'gsp_ban:' + uid, hidden ? 1 : null); ctx.cache.gsponsors = null; }

function rows(ctx) {
  return ctx.db.all(`SELECT uid, SUM(stars) AS stars, MIN(ts) AS since, (SELECT name FROM game_sponsors g2 WHERE g2.uid=g.uid ORDER BY ts DESC LIMIT 1) AS name
    FROM game_sponsors g GROUP BY uid ORDER BY stars DESC, since ASC`).map((r) => {
    const name = kvGet(ctx, 'gsp_name:' + r.uid) || r.name;
    return { uid: r.uid, stars: r.stars, name: cleanName(name) || 'Аноним', hidden: !!kvGet(ctx, 'gsp_hide:' + r.uid), banned: !!kvGet(ctx, 'gsp_ban:' + r.uid) };
  });
}

// public list (cached a minute): names and stars only, no ids
function publicView(ctx, now = Date.now()) {
  const c = ctx.cache.gsponsors;
  if (c && now - c.at < 60e3) return c.v;
  const all = rows(ctx);
  const list = all.filter((r) => !r.hidden && !r.banned).slice(0, 200).map((r) => ({ name: r.name, stars: r.stars }));
  const d = new Date(now), m0 = Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1);
  const month = (ctx.db.get('SELECT COALESCE(SUM(stars),0) AS s FROM game_sponsors WHERE ts>=?', m0) || { s: 0 }).s;   // 6 дек: цель месяца на сайте
  const v = { ok: true, donate: donateLink(ctx.cfg), list, total: all.reduce((s, r) => s + r.stars, 0), count: all.length, month };
  ctx.cache.gsponsors = { at: now, v };
  return v;
}

function ownerReport(ctx) {
  const all = rows(ctx);
  if (!all.length) return 'Спонсоров игр пока нет.\nСсылка для донатов: ' + (donateLink(ctx.cfg) || '—');
  const total = all.reduce((s, r) => s + r.stars, 0);
  return `⭐ <b>Спонсоры игр</b>: ${all.length}, всего ${total} ⭐\n\n` + all.slice(0, 50).map((r, i) => `${i + 1}. ${r.name} — ${r.stars} ⭐ <code>${r.uid}</code>${r.banned ? ' 🚫' : r.hidden ? ' (скрыт сам)' : ''}`).join('\n')
    + '\n\nСкрыть: /sponsorhide id · вернуть: /sponsorshow id';
}

module.exports = { AMOUNTS, SKU, donateLink, invoiceMarkup, validCheckout, record, setOwn, setHidden, publicView, ownerReport, cleanName, thanks, invoiceText };
