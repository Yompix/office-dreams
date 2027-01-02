#!/bin/bash
# bash make.sh ru|en звук.wav папка   — чистовой рендер 1080×1920@60 (4 процесса; готовые куски не пересчитывает) + склейка: со звуком и без
set -e; L=$1; W=$3; cd "$(dirname "$0")"; mkdir -p $W; N=16
seq 0 $((N-1)) | xargs -P4 -I{} sh -c "[ -f $W/$L{}.ok ] || { node render.js $L seg {} $N $W/$L{}.mkv 60 1080 > $W/$L{}.log 2>&1 && touch $W/$L{}.ok; }"
for i in $(seq 0 $((N-1))); do echo "file $W/$L$i.mkv"; done > $W/$L.txt
ffmpeg -v error -y -f concat -safe 0 -i $W/$L.txt -c:v libx264 -crf 17 -preset slow -pix_fmt yuv420p -maxrate 24M -bufsize 48M -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart $W/$L-mute.mp4
ffmpeg -v error -y -i $W/$L-mute.mp4 -i $2 -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -shortest -movflags +faststart $W/$L-music.mp4; echo ГОТОВО $L
