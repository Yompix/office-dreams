#!/bin/bash
# build.sh [android|windows|all]: собирает игру в godot/build/. Ключ подписи лежит в ~/.android-upload/nlp.jks, не в git.
set -e; cd "$(dirname "$0")/godot"; G=${GODOT:-/home/user/tools/godot/godot}; W=${1:-all}; K=~/.android-upload; mkdir -p build/android build/windows
[ -d people ] && [ -d tex ] && [ -d still ] || { node ../art/bake.js people; node ../art/bake.js world; }; $G --headless --path . --import >/dev/null 2>&1 || true
if [ $W != windows ]; then export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$K/nlp.jks GODOT_ANDROID_KEYSTORE_RELEASE_USER=nlp GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat $K/nlp.pass)"; $G --headless --path . --export-release Android build/android/NoLivingPassengers.apk; fi
if [ $W != android ]; then $G --headless --path . --export-release Windows build/windows/NoLivingPassengers.exe; fi
ls -la build/*/
