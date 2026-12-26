#!/bin/bash
# build.sh [android|windows|linux|pc|web|all]: собирает игру в godot/build/. pc = Windows + Linux и zip для отправки. Ключ подписи лежит в ~/.android-upload/nlp.jks, не в git.
set -e; cd "$(dirname "$0")/godot"; G=${GODOT:-/home/user/tools/godot/godot}; W=${1:-all}; K=~/.android-upload; mkdir -p build/android build/windows build/linux build/web
[ -d people ] && [ -d tex ] && [ -d still ] && [ -f data/sil.json ] || { node ../art/bake.js people; node ../art/bake.js back; node ../art/bake.js world; }; $G --headless --path . --import >/dev/null 2>&1 || true
if [ $W = android ] || [ $W = all ]; then export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$K/nlp.jks GODOT_ANDROID_KEYSTORE_RELEASE_USER=nlp GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat $K/nlp.pass)"; $G --headless --path . --export-release Android build/android/NoLivingPassengers.apk; fi
if [ $W = windows ] || [ $W = pc ] || [ $W = all ]; then $G --headless --path . --export-release Windows build/windows/NoLivingPassengers.exe; cp ../pc-readme.txt build/windows/README.txt; (cd build/windows && rm -f ../NoLivingPassengers-Windows.zip && zip -q -9 ../NoLivingPassengers-Windows.zip NoLivingPassengers.exe README.txt); fi
if [ $W = linux ] || [ $W = pc ] || [ $W = all ]; then $G --headless --path . --export-release Linux build/linux/NoLivingPassengers.x86_64; fi
if [ $W = web ] || [ $W = all ]; then $G --headless --path . --export-release Web build/web/nlp.html; node ../web/pack.js; fi  # страница для сайта: build/site → yompix.github.io/studio/nlp
ls -la build/ build/*/
