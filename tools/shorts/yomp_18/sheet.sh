#!/bin/bash
# sheet.sh OUT.jpg files... → полоса по 6 кадров 360x640
out=$1;shift;n=$#;ffmpeg -nostdin -v error -y $(for f in "$@";do echo -i $f;done) -filter_complex "$(i=0;for f in "$@";do echo -n "[$i:v]scale=360:640[v$i];";i=$((i+1));done;i=0;for f in "$@";do echo -n "[v$i]";i=$((i+1));done;echo -n "hstack=inputs=$n")" -q:v 3 $out
