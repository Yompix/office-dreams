// node art/uk.js: украинский. Перевод каждой фразы лежит в art/uk.json: русский текст → украинский.
// Отсюда собираются godot/data/story_uk.json и ui_uk.json. Если какая-то фраза без перевода или сломана подстановка — ошибка, сборка дальше не идёт.
const fs = require('fs'), path = require('path'), D = path.join(__dirname, '../godot/data'), rd = f => JSON.parse(fs.readFileSync(f, 'utf8'));
module.exports = () => {
  const M = rd(path.join(__dirname, 'uk.json')), bad = [], used = new Set(), cyr = /[А-Яа-яЁё]/, marks = s => (s.match(/%[ds]|\{(?:n|b|u|to|d|from|age)\}|\[\/?b\]|\n|\[\[/g) || []).join();
  const t = s => { if (!cyr.test(s)) return s; used.add(s); const u = M[s]; if (!u) { bad.push('нет перевода: ' + s); return s; } if (marks(s) !== marks(u)) bad.push('подстановка: ' + u); if (/[ыэёъЫЭЁЪ]/.test(u)) bad.push('русская буква: ' + u); return u; };
  const walk = o => typeof o === 'string' ? t(o) : Array.isArray(o) ? o.map(walk) : o && typeof o === 'object' ? Object.fromEntries(Object.entries(o).map(([k, v]) => [k, walk(v)])) : o;
  const story = walk(rd(D + '/story.json')), ui = Object.fromEntries(Object.keys(rd(path.join(__dirname, 'ui_en.json'))).map(k => [k, t(k)]));
  for (const k in M) if (!used.has(k)) bad.push('лишний перевод: ' + k);
  if (bad.length) { console.error(bad.join('\n')); throw Error('украинский: замечаний ' + bad.length); }
  fs.writeFileSync(D + '/story_uk.json', JSON.stringify(story)); fs.writeFileSync(D + '/ui_uk.json', JSON.stringify(ui)); console.log('украинский: фраз', used.size);
};
if (require.main === module) module.exports();
