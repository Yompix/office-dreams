#!/usr/bin/env bash
# Проверка перед каждой выкладкой: игра проходится до конца разными людьми, ничего не зависает.
#   bash qa.sh          — фигуры и стены + 8 прохождений (по 4 сразу, около 4 минут)
#   GODOT=путь bash qa.sh
# Выход 1 — есть застревание, зависшее окно, ошибка скрипта или партия без концовки. Тогда не выкладывать.
cd "$(dirname "$0")/godot" || exit 1
G=${GODOT:-/home/user/tools/godot/godot}; O=$(mktemp -d); export G O
run() { local n="$1"; shift; XDG_DATA_HOME="$O/$n" timeout 400 "$G" --headless --path . --fixed-fps 20 -- "$@" > "$O/$n.txt" 2>&1; }; export -f run
run check --tool=check
printf '%s\n' "wise 21 ru" "kind 5 ru" "cruel 3 en" "random 9 ru" "keeper 21 en" "loop 4 ru" "fake 7 en" "sloppy 12 ru" | xargs -P4 -L1 bash -c 'run "$0-$1" --tool=bot --how=$0 --seed=$1 --lang=$2'
bad=0
grep -q "всё чисто" "$O/check.txt" || { echo "ФИГУРЫ И СТЕНЫ: есть замечания"; grep -v "^$" "$O/check.txt" | head -20; bad=1; }
for f in "$O"/*-*.txt; do
	n=$(basename "$f" .txt); end=$(grep -m1 -o "КОНЕЦ [a-z]*" "$f"); e=$(grep -E "ЗАСТРЯЛ|ЗАВИС|SCRIPT ERROR|КИРИЛЛИЦА" "$f" | sort -u | head -5)
	echo "$n: ${end:-БЕЗ КОНЦОВКИ}"; [ -n "$e" ] && echo "$e"; [ -z "$end" ] || [ -n "$e" ] && bad=1
done
echo "журналы: $O"; [ $bad = 0 ] && echo "МОЖНО ВЫКЛАДЫВАТЬ" || echo "НЕ ВЫКЛАДЫВАТЬ"; exit $bad
