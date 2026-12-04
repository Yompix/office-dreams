/* Демо для itch.io (лимит — 1000 файлов в браузерной версии): реплики каждого языка озвучки склеены в один файл snd/<язык>.bin,
   индекс — window.__VP (кладёт build.py). Шим отдаёт игре нужный кусок вместо отдельного mp3; файл языка качается один раз и только для выбранного языка. */
(function () {
  const VP = window.__VP || {}, bufs = {};
  const get = (l) => bufs[l] || (bufs[l] = fetch('snd/' + l + '.bin').then((r) => { if (!r.ok) throw new Error(r.status); return r.arrayBuffer(); }));
  const open = XMLHttpRequest.prototype.open, send = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.open = function (m, u) {
    const mm = /(?:^|\/)snd\/([a-z]{2})\/([^/?]+)\.mp3/.exec(String(u)); this.__vp = mm && VP[mm[1]] && VP[mm[1]][mm[2]] ? [mm[1], VP[mm[1]][mm[2]]] : null;
    return open.apply(this, arguments);
  };
  XMLHttpRequest.prototype.send = function () {
    const v = this.__vp; if (!v) return send.apply(this, arguments);
    const fin = (ok, r) => { Object.defineProperty(this, 'status', { value: ok ? 200 : 0 }); Object.defineProperty(this, 'readyState', { value: 4 });
      if (ok) Object.defineProperty(this, 'response', { value: r }); this.dispatchEvent(new Event(ok ? 'load' : 'error')); this.dispatchEvent(new Event('loadend')); };
    get(v[0]).then((b) => fin(true, b.slice(v[1][0], v[1][0] + v[1][1]))).catch(() => fin(false));
  };
})();
