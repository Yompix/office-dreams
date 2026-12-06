# Шортс «Два друга и LANTERN» (6 дек 2026, RU)

Сюжет v2 (58 с): предыстория — детство и школа за одной игрой, переезд Лёхи, карта «800 КМ»; потом звонок: сервер — платно, порты — «у мамы пропал интернет». Тёма: «Зайди на сайт Yompix — там LANTERN». Лёха листает настоящий сайт (снимки `sitecap.js`), жмёт Android, скачивает; комната → код → оба у одного костра. Финал: «Скачать — на сайте Yompix», @yompixgames.

- Голоса: ElevenLabs eleven_v4 — Тёма «Egor — Young & Energetic» (g1G73EpCIdK4HUyDiLYF), Лёха «EscobarRKZ» (XGyi3FDBCYWBQ6vRd0FV). Тайминги слов — `words.json`.
- Картинка: `comp.html` (canvas, `render(t)`), предыстория и телефон с сайтом — `extra.js` (вставлен в comp.html); кадры `node render.js all fr 0 1740`; голос, громкость рта и тайминги — `build_data.py` → `voice.wav` + `data.json`; снимки сайта — `node sitecap.js` → `site/`.
- Музыка и звуки: `music.py` (всё синтезировано) → `mix.wav` (музыка ×0.28 с приглушением под голос, голос громче фона ≈ на 11 дБ); сборка ffmpeg H.264 + AAC, loudnorm −14 LUFS.
- Картинка поста в канал: `node poster.js out.jpg` (англ.).
- Правила: Minecraft — только словами + «неофициальное, не связано с Mojang/Microsoft», кадров чужой игры нет; LANTERN — «в тесте».
