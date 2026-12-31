/* Страница доната. Платёж подтверждает Telegram: внутри Telegram окно оплаты выезжает поверх страницы (openInvoice),
   в браузере кнопка открывает его сразу (tg://invoice), на компьютере — ещё и QR. Чат с ботом не нужен: страница сама спрашивает сервер. */
(function () {
  'use strict';
  const $ = (id) => document.getElementById(id), qs = new URLSearchParams(location.search), I = DonI18n, AMTS = [50, 100, 250, 500, 1000];
  const mem = (k, v) => { try { return v === undefined ? localStorage.getItem(k) : v === null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch (e) { return null; } };
  const guess = () => { for (const l of navigator.languages || [navigator.language || 'en']) { const c = l.slice(0, 2).toLowerCase(); if (I.T[c]) return c; if (['be', 'kk', 'ky', 'uz', 'tg', 'hy', 'az'].includes(c)) return 'ru'; } return 'en'; };
  let lang = I.T[qs.get('lang')] ? qs.get('lang') : I.T[mem('don_lang')] ? mem('don_lang') : guess(), info = null, min = 50, max = 10000, amt = 100, cur = null, tg = null, state = 'form', busy = false, errKey = '';
  const t = (k, v) => I.get(lang, k).replace(/\{(\w)\}/g, (m, x) => (v && v[x] != null ? v[x] : m));
  const nf = (n) => Number(n).toLocaleString(lang);
  const phone = /android|iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.maxTouchPoints > 1 && /mac/i.test(navigator.platform || ''));

  /* внутри Telegram подключаем его библиотеку: она умеет показать окно оплаты поверх страницы */
  const ready = /tgWebApp(Data|Platform|Version)/.test(location.hash) ? new Promise((res) => {
    const s = document.createElement('script'); s.src = 'https://telegram.org/js/telegram-web-app.js'; s.onerror = res; setTimeout(res, 6000);
    s.onload = () => { const w = window.Telegram && Telegram.WebApp; if (w && w.openInvoice && w.isVersionAtLeast && w.isVersionAtLeast('6.1')) { tg = w; try { w.ready(); w.expand(); } catch (e) {} } res(); };
    document.head.appendChild(s);
  }) : Promise.resolve();

  /* ---------- звезда наверху: растёт вместе с суммой ---------- */
  const star = new DonFX.Star($('cv')), calm = matchMedia('(prefers-reduced-motion: reduce)').matches; let party = false;
  if (calm) star.still(1, 0); else { let last = 0; const loop = (n) => { requestAnimationFrame(loop); if (party || document.hidden || n - last < 15) return; last = n; star.still(DonFX.tier(amt), n / 1000); }; requestAnimationFrame(loop); }

  function lists() {
    if (!info) return;
    const fill = (ul, a, msg) => { ul.textContent = ''; a.forEach((d) => { const li = Don.el('li'); li.append(Don.el('b', d.name || t('anon')), Don.el('span', Don.sum(d))); if (msg && d.msg) li.append(Don.el('p', d.msg)); ul.append(li); }); };
    fill($('topl'), info.top, false); $('topb').hidden = !info.top.length; fill($('last'), info.last, true); $('none').hidden = !!info.last.length;
    const g = info.goal; $('goal').hidden = !g; if (g) { $('gt').textContent = g.title || t('goal'); $('gn').textContent = nf(g.have) + ' / ' + nf(g.need) + ' ⭐'; $('gb').style.width = Math.min(100, g.have / g.need * 100) + '%'; }
  }
  function draw() {
    document.documentElement.lang = lang; document.title = t('title');
    document.querySelectorAll('[data-t]').forEach((e) => { e.textContent = t(e.dataset.t); }); document.querySelectorAll('[data-p]').forEach((e) => { e.placeholder = t(e.dataset.p); });
    const n = { n: nf(amt) };
    $('amts').querySelectorAll('button').forEach((b) => { const on = +b.dataset.a === amt; b.classList.toggle('on', on); b.setAttribute('aria-pressed', on); });
    $('go').textContent = t('go', n); $('cnt').textContent = Array.from($('msg').value).length + '/200'; $('num').setAttribute('aria-label', t('amount'));
    $('err').hidden = !errKey; $('err').textContent = errKey ? t(errKey, { m: nf(min), x: nf(max) }) : '';
    $('form').hidden = state !== 'form'; $('pay').hidden = state === 'form';
    if (state !== 'form') {
      const ok = state === 'ok', c = { n: nf(cur.stars) };
      $('pt').textContent = t(ok ? 'okT' : 'payT'); $('pd').textContent = ok ? t('okD', c) : t(phone || tg ? 'payD' : 'scan');
      $('qr').hidden = ok || phone || !!tg || !$('qr').firstChild; $('open').hidden = ok; $('open').textContent = t('open', c); $('open').href = cur.url;
      if (ok) $('alt').hidden = true; $('alt').textContent = t('alt'); $('alt').href = cur.url; $('wait').hidden = ok; $('wait').textContent = t('wait'); $('back').textContent = t(ok ? 'again' : 'back');
    }
    lists();
  }
  async function load() { const j = await Don.api('page'); if (j.ok) { info = j; min = j.min; max = j.max; $('num').min = min; $('num').max = max; $('amts').querySelectorAll('button').forEach((b) => { b.hidden = +b.dataset.a < min; }); draw(); } }

  function setCur(c) { cur = c; try { if (c) sessionStorage.setItem('don_cur', JSON.stringify(c)); else sessionStorage.removeItem('don_cur'); } catch (e) {} }
  async function qr(url) {
    if (phone || tg) return;
    if (!window.qrcode) await new Promise((r) => { const s = document.createElement('script'); s.src = '../qrcode.js?v=1'; s.onload = s.onerror = r; document.head.appendChild(s); });
    if (window.qrcode) { const q = window.qrcode(0, 'M'); q.addData(url); q.make(); $('qr').innerHTML = q.createSvgTag({ cellSize: 4, margin: 0, scalable: true }); draw(); }
  }
  /* открыть окно оплаты Telegram */
  function openPay() {
    if (!cur) return;
    if (tg) { try { tg.openInvoice(cur.url, (st) => { if (st === 'paid') check(true); }); return; } catch (e) { tg = null; } }
    const m = /t\.me\/(?:\$|invoice\/)([\w-]+)/.exec(cur.url);
    if (!m) { window.open(cur.url, '_blank', 'noopener'); return; }
    location.href = 'tg://invoice?slug=' + m[1];      // сразу окно оплаты, без страницы t.me
    setTimeout(() => { if (state === 'pay' && !document.hidden) { $('alt').hidden = false; } }, 1500);
  }
  function thanks() {
    if (state === 'ok') return; state = 'ok'; draw(); scrollTo({ top: 0, behavior: calm ? 'auto' : 'smooth' });
    const T = DonFX.tier(cur.stars); try { sessionStorage.removeItem('don_cur'); } catch (e) {}
    DonFX.sound(T, 45); if (!calm) { party = true; star.play(T, 6).then(() => { party = false; }); }
    load();
  }
  let timer = 0;
  async function check(sure) {
    clearTimeout(timer); if (state !== 'pay' || !cur) return;
    const id = cur.id, j = document.hidden && !sure ? { ok: false, err: 'net' } : await Don.api('st?id=' + encodeURIComponent(id));
    if (state !== 'pay' || !cur || cur.id !== id) return;
    if (j.ok && j.paid) return thanks();
    if (j.err === 'gone') { setCur(null); state = 'form'; return draw(); }
    timer = setTimeout(check, sure ? 800 : 2500, sure);
  }
  document.addEventListener('visibilitychange', () => { if (!document.hidden) check(true); });

  $('form').onsubmit = async (e) => {
    e.preventDefault(); if (busy) return;
    const n = Number($('num').value); if (!Number.isInteger(n) || n < min || n > max) { errKey = 'eAmt'; draw(); $('num').focus(); return; }
    busy = true; $('go').disabled = true; errKey = ''; draw(); DonFX.audio();
    await ready;
    const j = await Don.api('new', { body: { stars: n, name: $('name').value, msg: $('msg').value, lang, hp: $('hp').value } });
    busy = false; $('go').disabled = false;
    if (!j.ok) { if (j.min) { min = j.min; max = j.max; } errKey = j.err === 'amount' ? 'eAmt' : j.err === 'slow' ? 'eSlow' : 'eNet'; return draw(); }
    mem('don_name', $('name').value); setCur({ id: j.id, url: j.url, stars: n }); state = 'pay'; $('qr').textContent = ''; $('alt').hidden = true; draw(); qr(j.url);
    if (tg || phone) openPay(); $('pay').scrollIntoView({ block: 'center' }); check();
  };
  $('open').onclick = (e) => { e.preventDefault(); openPay(); };
  $('back').onclick = () => { clearTimeout(timer); if (state === 'ok') $('msg').value = ''; setCur(null); state = 'form'; draw(); };
  $('num').oninput = () => { const v = Math.floor(Number($('num').value)); if (v > 0) amt = Math.min(v, max); errKey = ''; draw(); };
  $('msg').oninput = draw;
  AMTS.forEach((a) => { const b = Don.el('button', a); b.type = 'button'; b.dataset.a = a; b.onclick = () => { amt = a; $('num').value = a; errKey = ''; draw(); }; $('amts').append(b); });
  for (const l in I.NAMES) { const o = Don.el('option', I.NAMES[l]); o.value = l; $('lang').append(o); } $('lang').value = lang;
  $('lang').onchange = () => { lang = $('lang').value; mem('don_lang', lang); draw(); };
  const want = Number(qs.get('a')); if (Number.isInteger(want) && want >= 10 && want <= 10000) amt = want; $('num').value = amt; $('name').value = mem('don_name') || '';
  // страницу обновили, пока шла оплата, — продолжаем ждать тот же счёт
  try { const c = JSON.parse(sessionStorage.getItem('don_cur') || 'null'); if (c && c.id && /^https:\/\/t\.me\//.test(c.url)) { cur = c; state = 'pay'; qr(c.url); check(); } } catch (e) {}
  draw(); load(); setInterval(() => { if (!document.hidden) load(); }, 20000);
})();
