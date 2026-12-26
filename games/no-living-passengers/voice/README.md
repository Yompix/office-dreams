# Живые голоса

Модель: Qwen3-TTS 1.7B (Apache 2.0), работает на процессоре через qwentts.cpp (MIT). Программа и веса лежат вне репозитория (`/home/user/tts`), при новом контейнере их надо скачать заново. Живых людей не копируем: каждый голос придуман по описанию.

1. Фразы: `godot --headless --path godot -- --tool=lines --out=ПАПКА`.
2. Образцы: `python3 voice/design.py ru ПАПКА ОБРАЗЦЫ` (и `en`). Описания — `voices.json`. Готовые образцы лежат в `samples/` (новый wav перегнать в flac и положить туда вместе с txt).
3. Сервер: `tts-server --model …base-Q8_0.gguf --codec …tokenizer-12hz-F32.gguf --port 8080`.
4. Озвучка: `python3 voice/say.py ru ПАПКА voice/samples gleb,radio`. Пишет `godot/voices/<язык>/*.ogg` и `godot/data/voices_<язык>.json`, продолжает с места остановки. Каждую фразу слушает распознавалка, плохие переписываются до трёх раз.
5. `godot --headless --path godot --import`, затем обычная сборка. Нет записи — персонаж говорит слогами, как раньше. Поменялся текст фразы — запись надо сделать заново.
