# Живые голоса

Модель: Qwen3-TTS 1.7B (Apache 2.0), работает на процессоре через qwentts.cpp (MIT). Программа и веса лежат вне репозитория (`/home/user/tts`), при новом контейнере их надо скачать заново. Живых людей не копируем: каждый голос придуман по описанию.

1. Фразы: `godot --headless --path godot -- --tool=lines --out=ПАПКА`.
2. Образцы: `python3 voice/design.py ru ПАПКА ОБРАЗЦЫ` (и `en`). Описания — `voices.json`. Готовые образцы лежат в `samples/` (новый wav перегнать в flac и положить туда вместе с txt).
3. Сервер (собирать с `-DGGML_LLAMAFILE=ON`, это почти вдвое быстрее; русский и английский можно вести на двух портах сразу, `PORT=8081`): `tts-server --model …base-Q8_0.gguf --codec …tokenizer-12hz-F32.gguf --port 8080`.
4. Озвучка: `python3 voice/say.py ru ПАПКА voice/samples gleb,radio`. Пишет `godot/voices/<язык>/*.ogg` и `godot/voices/<язык>.json`, продолжает с места остановки. Каждую фразу слушает распознавалка, плохие переписываются до трёх раз.
5. `godot --headless --path godot --import`, затем обычная сборка. Нет записи — персонаж говорит слогами, как раньше. Поменялся текст фразы — запись надо сделать заново.

## Новая модель (с 0.11): VoxCPM2
VoxCPM2 2B (openbmb, Apache 2.0, 48 кГц) через `llama-tts` из llama.cpp (MIT). Вне репозитория: `/home/user/tts2` (`vox/VoxCPM2-Q8_0.gguf`, `vox/mmproj-VoxCPM2-BF16.gguf` из ggml-org/VoxCPM2-GGUF, сборка `lc/src/build`). На 4 ядрах в 4–5 раз дольше самой речи.
1. Фразы, как раньше: `--tool=lines --out=ПАПКА`.
2. Образцы ролей: `python3 voice/vox.py ru refs` (и `en`) → `samples2/`. Высота голоса держится прежнего образца из `samples/`.
3. Реплики: `python3 voice/vox.py ru ПАПКА [роль,роль]`. В `voices/<язык>.json` у новых записей третьим числом стоит 2.
