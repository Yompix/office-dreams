'use strict';
/* 16 дек: язык сообщений бота для сайта (вход, кошелёк, уведомления «Друзей»).
   Порядок: ru, uk, en, es, pt, de, fr, pl, tr, it. СНГ — русский, остальные незнакомые — английский.
   es/pt/de/fr/pl/tr/it — машинный перевод (Claude). */
const CODES = ['ru', 'uk', 'en', 'es', 'pt', 'de', 'fr', 'pl', 'tr', 'it'];
const RU_LIKE = ['ru', 'be', 'kk', 'ky', 'uz', 'tg', 'tk', 'hy', 'az'];
function idx(code) {
  const c = String(code || '').toLowerCase().slice(0, 2);
  if (RU_LIKE.includes(c)) return 0;
  const i = CODES.indexOf(c);
  return i >= 0 ? i : 2;
}
// pick(texts, code): texts — массив по CODES; если перевода нет — английский
const pick = (a, code) => { const i = idx(code); return a[i] != null ? a[i] : a[2]; };
const valid = (c) => CODES.includes(c) || RU_LIKE.includes(c) || ['zh', 'ja', 'ko', 'ro'].includes(c);
module.exports = { CODES, idx, pick, valid };
