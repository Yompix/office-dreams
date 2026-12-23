# Пульт PS4 с телефона (Bluetooth, опыт 23 дек)

У владельца сломался DualShock 4, сети у приставки нет, нужно бесплатно. Android-приложение (9+): телефон регистрируется
как Bluetooth-устройство ввода (`BluetoothHidDevice`) и показывает экран джойстика.

- **Клавиатура и мышь** (основной вид). PS4 принимает Bluetooth-клавиатуры и мыши: меню и игры с их поддержкой.
- **Джойстик** — обычный HID-геймпад. PS4 его, скорее всего, не примет: ей нужен джойстик Sony (VID/PID и проверка подлинности),
  а подменить это обычное приложение Android не может. Для ПК, Android и ТВ.

**На настоящей PS4 не проверено** — проверяет владелец. iPhone не подходит: Apple не даёт приложениям такую роль.

- `Hid.java` — описания и отчёты; тест: `javac -d /tmp/ht src/com/yompix/ps4pad/Hid.java test/HidTest.java && java -cp /tmp/ht com.yompix.ps4pad.HidTest`.
- `Link.java` — связь; `PadView.java` — экран; `Main.java` — меню, разрешения, поиск.
- Сборка: `SDK=/путь/sdk ./build.sh /tmp/out` (нужны `platforms;android-34`, `build-tools;34.0.0`). APK и ключ в git не кладём.
