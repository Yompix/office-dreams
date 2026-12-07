# YOMP — «Игра из тетрадки» (шортс RU, 60 с, 1080×1920)

Рабочая папка — любая; положить рядом шрифты из fonts.css (Inter Display, Caveat, YompixPixel), голоса `vo/*.wav`.

1. `build_data.py` — склеивает голоса (`vo/<id>.wav`, тексты в `lines.tsv`) в `voice.wav`, пишет `data.json` (слова для субтитров, огибающие для ртов).
   Голоса 7 дек — Piper (dmitri — Миша, irina выше — Соня, irina с эхом — мама). Если кредиты ElevenLabs есть — переозвучить: Mikhail `RvcToHi9ENVDatbeYNJe`, Mila Svetlova `RxivyypsDodFBfmDDOZF`, Galina `vl6McGGto7gi2uK9kIvT`.
2. Кадр сайта: `node render.js keys kf 7.3` → `cover.html` + `mkcover.js` (обложка Каракули) → сервер репозитория yompix.github.io на :8790 (`python3 -m http.server 8790`) → `node sitecap.js` → `site/c0…c5.jpg`, `site/card.json`. API подменяется внутри скрипта, на сервер ничего не уходит.
3. `python3 music.py` → `mix.wav` (музыка и звуки синтезированы, голос громче музыки, приглушение под речь).
4. `node render.js all fr 0 1800` (можно 4 процесса по 450 кадров) и ffmpeg:
   `ffmpeg -framerate 30 -i fr/%04d.jpg -i mix.wav -c:v libx264 -pix_fmt yuv420p -crf 20 -maxrate 14M -bufsize 20M -c:a aac -b:a 192k -af loudnorm=I=-14:TP=-1.5:LRA=11 -movflags +faststart -shortest YOMP_short_RU.mp4`

`core.js` — движок (камера, карандашные «кипящие» линии, Каракуля, люди с руками на IK, субтитры), `scenes.js` — сцены и монтаж.
