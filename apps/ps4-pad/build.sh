#!/bin/bash
# Сборка без gradle: SDK=/путь/к/sdk ./build.sh ПАПКА → ps4-pad.apk. Ключ отладочный, хранится вне git (~/.android-upload/ps4pad.jks).
set -e; cd "$(dirname "$0")"; O=${1:?папка}; BT=$SDK/build-tools/34.0.0; AJ=$SDK/platforms/android-34/android.jar; K=~/.android-upload/ps4pad.jks
rm -rf "$O"; mkdir -p "$O/c" "$O/d" ~/.android-upload
[ -f $K ] || keytool -genkeypair -keystore $K -storepass android -keypass android -alias k -keyalg RSA -keysize 2048 -validity 10000 -dname CN=ps4pad 2>/dev/null
$BT/aapt2 compile --dir res -o "$O/r.zip"; $BT/aapt2 link -o "$O/u.apk" -I $AJ --manifest AndroidManifest.xml "$O/r.zip"
# -parameters: без него старый d8 падает на анонимных классах от нового javac
javac -parameters -encoding UTF-8 -source 11 -target 11 -Xlint:-options -cp $AJ -d "$O/c" src/com/yompix/ps4pad/*.java
$BT/d8 --release --min-api 28 --lib $AJ --output "$O/d" $(find "$O/c" -name '*.class'); (cd "$O/d" && zip -q ../u.apk classes.dex)
$BT/zipalign -f 4 "$O/u.apk" "$O/ps4-pad.apk"; $BT/apksigner sign --ks $K --ks-pass pass:android "$O/ps4-pad.apk"; $BT/apksigner verify "$O/ps4-pad.apk"; ls -la "$O/ps4-pad.apk"
