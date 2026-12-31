/* Общее для страниц донатов: адрес сервера и запросы с понятной ошибкой. */
(function () {
  'use strict';
  const local = /^(localhost|127\.0\.0\.1)$/.test(location.hostname);
  const BASE = (local && new URLSearchParams(location.search).get('api')) || 'https://office-dreams-production.up.railway.app';
  async function api(path, o) {
    o = o || {}; const c = new AbortController(), tm = setTimeout(() => c.abort(), o.wait || 15000), h = {};
    if (o.body) h['content-type'] = 'application/json'; if (o.key) h.authorization = 'Bearer ' + o.key;
    try {
      const r = await fetch(BASE + '/api/don/' + path, { method: o.body ? 'POST' : 'GET', headers: h, body: o.body ? JSON.stringify(o.body) : undefined, signal: c.signal, cache: 'no-store' });
      return await r.json();
    } catch (e) { return { ok: false, err: 'net' }; } finally { clearTimeout(tm); }
  }
  const el = (tag, text, cls) => { const e = document.createElement(tag); if (text != null) e.textContent = text; if (cls) e.className = cls; return e; };
  const sum = (d) => d.label || d.stars.toLocaleString('ru-RU').replace(/\s/g, '\u00a0') + '\u00a0⭐';
  window.Don = { api, el, sum, key: () => new URLSearchParams(location.hash.slice(1)).get('k') || '' };
})();
