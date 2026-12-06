'use strict';
/* Пауза VPN (владелец, 6 дек: «сервис не был спонсирован»): продажи и напоминания выключены, бот всем объясняет почему,
   сколько людей и по сколько звёзд нужно, чтобы вернуть VPN, собирает «хочу обратно» и возвращает звёзды за неиспользованные оплаты.
   Расчёт (6 дек): быстрый отдельный сервер с безлимитным трафиком (2 страны) + панель ≈ $15 в месяц; владелец получает ≈ $0,013 с звезды;
   30 человек × 99 ⭐ ≈ $38 в месяц — сервер, запас на рост трафика и комиссии. На Railway (как было) трафик стоит $0,05/ГБ — ~$2 с человека в месяц. */
const { DAY } = require('./store.js');

const T = {
  ru: {
    text: (n, p, got) => `⏸ <b>YURK VPN на паузе</b>\n\nСервис не нашёл спонсора. Серверы и трафик стоят денег, а чтобы VPN работал быстро и без перебоев, его должны поддерживать сами пользователи.\n\n📊 Посчитали: чтобы вернуть VPN на быстрых серверах без лимита трафика, нужно <b>${n} человек по ${p} ⭐ в месяц</b>.\nУже хотят: <b>${got} из ${n}</b>.\n\nНажми «Хочу VPN обратно» — ничего не списывается. Как наберётся ${n}, запустим и напишем каждому.`,
    want: (p) => `✋ Хочу VPN обратно — ${p} ⭐/мес`, wanted: (got, n) => `✅ Записали! Уже ${got} из ${n}. Напишем, как запустим.`,
    refundB: '↩️ Вернуть звёзды за оплату', refundOk: (s) => `↩️ Вернули ${s} ⭐ на твой баланс Telegram. Спасибо, что был с нами!`,
    refundNo: 'Звёзды за оплату вернуть не получилось автоматически — владелец уже знает и вернёт вручную.',
    refundCrypto: 'Ты платил криптой или картой — владелец вернёт деньги вручную, мы ему уже написали.',
  },
  uk: {
    text: (n, p, got) => `⏸ <b>YURK VPN на паузі</b>\n\nСервіс не знайшов спонсора. Сервери й трафік коштують грошей, а щоб VPN працював швидко і без перебоїв, його мають підтримувати самі користувачі.\n\n📊 Порахували: щоб повернути VPN на швидких серверах без ліміту трафіку, потрібно <b>${n} людей по ${p} ⭐ на місяць</b>.\nВже хочуть: <b>${got} з ${n}</b>.\n\nНатисни «Хочу VPN назад» — нічого не списується. Щойно набереться ${n}, запустимо й напишемо кожному.`,
    want: (p) => `✋ Хочу VPN назад — ${p} ⭐/міс`, wanted: (got, n) => `✅ Записали! Вже ${got} з ${n}. Напишемо, щойно запустимо.`,
    refundB: '↩️ Повернути зірки за оплату', refundOk: (s) => `↩️ Повернули ${s} ⭐ на твій баланс Telegram. Дякуємо, що був з нами!`,
    refundNo: 'Зірки не вдалося повернути автоматично — власник уже знає і поверне вручну.',
    refundCrypto: 'Ти платив криптою чи карткою — власник поверне гроші вручну, ми йому вже написали.',
  },
  en: {
    text: (n, p, got) => `⏸ <b>YURK VPN is paused</b>\n\nThe service didn't find a sponsor. Servers and traffic cost money, and to keep the VPN fast and stable it has to be backed by its users.\n\n📊 Our math: to bring the VPN back on fast servers with no traffic cap we need <b>${n} people at ${p} ⭐ a month</b>.\nAlready in: <b>${got} of ${n}</b>.\n\nTap "I want VPN back" — nothing is charged. Once we reach ${n}, we'll launch and message everyone.`,
    want: (p) => `✋ I want VPN back — ${p} ⭐/mo`, wanted: (got, n) => `✅ Counted! ${got} of ${n} so far. We'll message you when it's back.`,
    refundB: '↩️ Refund my Stars', refundOk: (s) => `↩️ ${s} ⭐ refunded to your Telegram balance. Thanks for being with us!`,
    refundNo: "We couldn't refund the Stars automatically — the owner knows and will refund manually.",
    refundCrypto: 'You paid with crypto or card — the owner will refund you manually, we have told him.',
  },
  es: {
    text: (n, p, got) => `⏸ <b>YURK VPN está en pausa</b>\n\nEl servicio no encontró patrocinador. Los servidores y el tráfico cuestan dinero, y para que el VPN sea rápido y estable lo tienen que sostener sus usuarios.\n\n📊 Según nuestras cuentas, para volver con servidores rápidos y sin límite de tráfico hacen falta <b>${n} personas a ${p} ⭐ al mes</b>.\nYa se apuntaron: <b>${got} de ${n}</b>.\n\nPulsa «Quiero el VPN de vuelta» — no se cobra nada. Cuando seamos ${n}, lo lanzamos y escribimos a todos.`,
    want: (p) => `✋ Quiero el VPN — ${p} ⭐/mes`, wanted: (got, n) => `✅ ¡Apuntado! Ya ${got} de ${n}. Te escribimos cuando vuelva.`,
    refundB: '↩️ Devolver mis estrellas', refundOk: (s) => `↩️ Devolvimos ${s} ⭐ a tu saldo de Telegram. ¡Gracias por estar con nosotros!`,
    refundNo: 'No pudimos devolver las estrellas automáticamente: el dueño lo sabe y lo hará a mano.',
    refundCrypto: 'Pagaste con cripto o tarjeta: el dueño te devolverá el dinero a mano, ya le avisamos.',
  },
  tr: {
    text: (n, p, got) => `⏸ <b>YURK VPN durduruldu</b>\n\nHizmet bir sponsor bulamadı. Sunucular ve trafik para tutuyor; VPN'in hızlı ve kesintisiz çalışması için kullanıcıların desteği gerekiyor.\n\n📊 Hesabımız: VPN'i hızlı, trafik sınırı olmayan sunucularla geri getirmek için <b>ayda ${p} ⭐ ile ${n} kişi</b> gerekiyor.\nŞimdiye kadar: <b>${n} kişiden ${got}</b>.\n\n"VPN geri gelsin" düğmesine bas — hiçbir ücret alınmaz. ${n} kişi olunca başlatıp herkese yazacağız.`,
    want: (p) => `✋ VPN geri gelsin — ${p} ⭐/ay`, wanted: (got, n) => `✅ Kaydedildi! ${n} kişiden ${got}. Geri gelince yazacağız.`,
    refundB: '↩️ Yıldızlarımı iade et', refundOk: (s) => `↩️ ${s} ⭐ Telegram bakiyene iade edildi. Bizimle olduğun için teşekkürler!`,
    refundNo: 'Yıldızlar otomatik iade edilemedi — sahibi biliyor ve elle iade edecek.',
    refundCrypto: 'Kripto veya kartla ödedin — sahibi parayı elle iade edecek, ona haber verdik.',
  },
  fa: {
    text: (n, p, got) => `⏸ <b>YURK VPN متوقف شده است</b>\n\nسرویس حامی پیدا نکرد. سرور و ترافیک هزینه دارد و برای اینکه VPN سریع و پایدار باشد، باید کاربرانش از آن حمایت کنند.\n\n📊 حساب ما: برای بازگشت VPN با سرورهای سریع و بدون محدودیت ترافیک، <b>${n} نفر با ماهی ${p} ⭐</b> لازم است.\nتا الان: <b>${got} از ${n}</b>.\n\nدکمه «VPN را برگردانید» را بزن — هیچ مبلغی کم نمی‌شود. وقتی به ${n} نفر رسیدیم، راه‌اندازی می‌کنیم و به همه پیام می‌دهیم.`,
    want: (p) => `✋ VPN را برگردانید — ${p} ⭐/ماه`, wanted: (got, n) => `✅ ثبت شد! ${got} از ${n}. وقتی برگشت خبرت می‌کنیم.`,
    refundB: '↩️ بازگرداندن ستاره‌ها', refundOk: (s) => `↩️ ${s} ⭐ به موجودی تلگرامت برگشت. ممنون که با ما بودی!`,
    refundNo: 'بازگرداندن خودکار ستاره‌ها ممکن نشد — مالک خبر دارد و دستی برمی‌گرداند.',
    refundCrypto: 'با کریپتو یا کارت پرداخت کردی — مالک پول را دستی برمی‌گرداند، به او خبر دادیم.',
  },
  zh: {
    text: (n, p, got) => `⏸ <b>YURK VPN 已暂停</b>\n\n本服务没有找到赞助。服务器和流量都要花钱，要让 VPN 又快又稳，需要用户一起支持。\n\n📊 我们算过：要用不限流量的高速服务器恢复 VPN，需要 <b>${n} 人，每人每月 ${p} ⭐</b>。\n目前已有：<b>${got} / ${n}</b>。\n\n点「我想要 VPN 回来」——不会扣任何费用。人数够 ${n} 后，我们就上线并通知每个人。`,
    want: (p) => `✋ 我想要 VPN 回来 — ${p} ⭐/月`, wanted: (got, n) => `✅ 已记录！目前 ${got} / ${n}。恢复后会通知你。`,
    refundB: '↩️ 退还星星', refundOk: (s) => `↩️ 已将 ${s} ⭐ 退回你的 Telegram 余额。感谢你的支持！`,
    refundNo: '无法自动退还星星——所有者已知情，会手动退还。',
    refundCrypto: '你是用加密货币或银行卡支付的——所有者会手动退款，我们已通知他。',
  },
};
const tr = (lang) => T[lang] || T.en;

function create({ cfg, store, tg, send, log = console }) {
  const need = cfg.pause.need, price = cfg.pause.price;
  const wantCount = () => Number(store.kvGet('pause:want') || 0);
  // оплаты, по которым ещё оставались дни на момент паузы (только их и возвращаем)
  const since = () => Number(store.kvGet('pause:since') || Date.now());
  const refundable = (uid) => store.paymentsOf(uid).filter((p) => !p.refunded && p.ts + p.days * DAY > since());

  function screen(u) {
    const t = tr(u.lang);
    const kb = [];
    if (!store.kvGet('want:' + u.id)) kb.push([{ text: t.want(price), callback_data: 'p:want' }]);
    if (refundable(u.id).length) kb.push([{ text: t.refundB, callback_data: 'p:refund' }]);
    return { text: t.text(need, price, wantCount()), kb };
  }

  async function onWant(u) {
    if (!store.kvGet('want:' + u.id)) {
      store.kvSet('want:' + u.id, Date.now()); store.kvSet('pause:want', wantCount() + 1);
      const got = wantCount();
      if (got === need) for (const a of cfg.adminIds) send(a, `🎉 VPN: набралось ${got} человек, готовых платить ${price} ⭐/мес. Можно запускать.`).catch(() => {});
    }
    return tr(u.lang).wanted(wantCount(), need);
  }

  async function onRefund(u) {
    const t = tr(u.lang); let stars = 0, manual = 0, failed = 0;
    for (const p of refundable(u.id)) {
      if (p.method === 'stars' && p.stars > 0) {
        try { await tg.call('refundStarPayment', { user_id: u.id, telegram_payment_charge_id: p.charge }); store.markRefunded(p.charge); stars += p.stars; }
        catch (e) { failed++; log.error('refund:', e.message); }
      } else manual++;
    }
    if (stars) store.endSub(u.id);
    if (manual || failed) for (const a of cfg.adminIds) send(a, `↩️ VPN: вернуть вручную пользователю ${u.name || ''} (id ${u.id}): ${refundable(u.id).map((p) => `${p.plan} ${p.method} ${p.stars ? p.stars + '⭐' : '$' + p.usd}`).join(', ')}`).catch(() => {});
    return [stars ? t.refundOk(stars) : '', manual ? t.refundCrypto : '', failed ? t.refundNo : ''].filter(Boolean).join('\n\n');
  }

  // один раз всем, кто когда-либо заходил в бота: объяснение и кнопки
  async function broadcast(sleep = (ms) => new Promise((r) => setTimeout(r, ms))) {
    if (!store.kvGet('pause:since')) store.kvSet('pause:since', Date.now());
    if (store.kvGet('pause:sent')) return 0;
    store.kvSet('pause:sent', Date.now());
    let n = 0;
    for (const u of store.allUsers()) {
      if (u.banned) continue;
      const s = screen(u);
      await send(u.id, s.text, s.kb).then(() => n++).catch(() => {});
      await sleep(60);   // лимит Telegram ~30 сообщений в секунду
    }
    for (const a of cfg.adminIds) send(a, `⏸ VPN на паузе: сообщение разослано ${n} пользователям.`).catch(() => {});
    return n;
  }

  const wantLabel = (u) => tr(u.lang).want(price);
  return { wantLabel, screen, onWant, onRefund, broadcast, wantCount, refundable };
}

module.exports = { create, T };
