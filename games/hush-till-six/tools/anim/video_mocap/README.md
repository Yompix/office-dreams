# Мокап с обычного видео (опыт 23 дек, в игру НЕ подключено)

Владелец снял себя на телефон (тело и лицо). Нейросеть MediaPipe находит 33 точки тела и 478 точек лица с 52 параметрами мимики.
Это переносится на Итана из игры: кости поворачиваются по направлениям «плечо → локоть» и т. п., мимика идёт прямо в морфы модели (имена ARKit совпадают).

1. `python3 -m venv mpenv && mpenv/bin/pip install mediapipe opencv-python-headless`. Нужен `apt-get install libegl1 libgles2`.
   Модели: pose_landmarker_heavy.task и face_landmarker.task из storage.googleapis.com/mediapipe-models/…
2. `mpenv/bin/python -I pose.py in.mp4 pose_heavy.task pose.json`, `face.py face.mp4 face.task face.json`.
   В скриптах размер кадра 624×1112, как у видео владельца; для другого видео поменять.
3. Сгладить (гаусс, σ ≈ 1,6 кадра) → `pose_s.json` / `face_s.json`. Как это сделано — в истории сессии; формат виден в index.html.
4. Папка просмотра: `index.html`, рядом ссылки на `web/lib`, `web/models`, `i18n.js world.js chars.js chars2.js` и json. Запуск: `python3 -m http.server 8790`.
5. Кадры: `node shoot.js body|face "0,1,2,…" папка [W H]`. Склейка — ffmpeg hstack с `overlay.py` (скелет поверх видео).

Нейтраль — первые 20 кадров: человек стоит ровно, лицо спокойное. Пальцы не отслеживаются (нужен HandLandmarker).
