#!/usr/bin/env bash
# Проверка перед каждой выкладкой: игра проходится до конца разными людьми, ничего не зависает.
#   bash qa.sh          — фигуры и стены + 8 быстрых прохождений + 2 живых (около 5 минут)
#   GODOT=путь bash qa.sh
# Выход 1 — есть застревание, зависшее окно, ошибка скрипта или партия без концовки. Тогда не выкладывать.
cd "$(dirname "$0")/godot" || exit 1
G=${GODOT:-/home/user/tools/godot/godot}; O=$(mktemp -d); export G O
run() { local n="$1"; shift; XDG_DATA_HOME="$O/$n" timeout 400 "$G" --headless --path . ${RES:+--resolution $RES} --fixed-fps 20 -- "$@" > "$O/$n.txt" 2>&1; }; export -f run
(cd .. && node art/uk.js) || exit 1  # украинский: все фразы переведены, подстановки целы
run check --tool=check
printf '%s\n' "wise 21 uk" "kind 5 ru" "cruel 3 en" "random 9 uk" "keeper 21 en" "loop 4 ru" "fake 7 uk" "sloppy 12 ru" | xargs -P4 -L1 bash -c 'run "$0-$1" --tool=bot --how=$0 --seed=$1 --lang=$2'
RES=540x1170 run learn1 --tool=learn --learn=1 --joy=1 --lang=ru & run learn2 --tool=learn --learn=1 --joy=1 --lang=uk & run learn3 --tool=learn --learn=1 --joy=1 --lang=en --skip=5 & wait
# живое прохождение: ходит ногами и касается экрана, как игрок; семь ночей с обычных сохранений, до рычага и моря
# погиб — жмёт «Повторить эту ночь», как игрок (не больше четырёх раз за игру)
walk() { local d="$O/walk$1" l="$O/walk$1.log" n=0 r=0; mkdir -p "$d"; while [ $n -lt 7 ]; do XDG_DATA_HOME="$d" timeout 260 "$G" --headless --path . --resolution 1280x720 --fixed-fps 30 --disable-render-loop -- --tool=run --log=1 --joy=1 --lang=ru --night=$n --seed=$(($1 + r * 100)) >> "$l" 2>&1
	grep -q "ЗАСТРЯЛ\|SCRIPT ERROR\|ИТОГ: sea\|ИТОГ: keeper\|ИТОГ: loop\|ИТОГ: fake" "$l" && break; if grep -q "ИТОГ" "$l"; then r=$((r + 1)); [ $r -gt 4 ] && break; sed -i "s/ИТОГ:/ПОГИБ (ночь $((n + 1))):/" "$l"; else n=$((n + 1)); fi; done; }
XDG_DATA_HOME="$O/langt" timeout 90 "$G" --headless --path . -- --tool=langt --due=1 > "$O/langt.txt" 2>&1 &
walk 30 & walk 32 & wait
# игрок-проверяльщик ошибается, как человек: если его пять раз уволили или убили честно, за него доходит запасной. Поломка запасного не спасает
A=30; l="$O/walk30.log"; grep -q "ИТОГ: sea" "$l" || grep -q "SCRIPT ERROR\|ЗАСТРЯЛ\|мимо кнопки" "$l" || { echo "проход 30: не справился с ночью, идёт запасной 34"; A=34; walk 34; }
bad=0
grep -q "ИТОГ язык: не прошло 0" "$O/langt.txt" && ! grep -q "SCRIPT ERROR" "$O/langt.txt" && echo "язык в настройках: проходит" || { echo "ЯЗЫК В НАСТРОЙКАХ: сломан"; grep "НЕТ\|SCRIPT" "$O/langt.txt" | head -5; bad=1; }
for n in $A 32; do l="$O/walk$n.log"; if grep -q "ИТОГ: sea" "$l" && ! grep -q "SCRIPT ERROR\|ЗАСТРЯЛ\|мимо кнопки" "$l"; then echo "живое прохождение $n: до моря; повторов ночи: $(grep -c "ПОГИБ" "$l")"; else echo "ЖИВОЕ ПРОХОЖДЕНИЕ $n: не дошло"; grep "SCRIPT ERROR\|ЗАСТРЯЛ\|мимо\|ИТОГ" "$l" | head -5; bad=1; fi; done
cat "$O"/walk$A.log "$O"/walk32.log | grep -q "дело lever" && echo "рычаг в паровозе: найден" || { echo "РЫЧАГ: ни один не дошёл до паровоза"; bad=1; }
for n in learn1 learn2 learn3; do grep -q "ОБУЧЕНИЕ: всё работает" "$O/$n.txt" && echo "обучение $n: проходит" || { echo "ОБУЧЕНИЕ $n: новичок застрял"; grep "НЕТ" "$O/$n.txt" | head -3; bad=1; }; done
grep -q "всё чисто" "$O/check.txt" || { echo "ФИГУРЫ И СТЕНЫ: есть замечания"; grep -v "^$" "$O/check.txt" | head -20; bad=1; }
for f in "$O"/*-*.txt; do
	n=$(basename "$f" .txt); end=$(grep -m1 -o "КОНЕЦ [a-z]*" "$f"); e=$(grep -E "ЗАСТРЯЛ|ЗАВИС|SCRIPT ERROR|КИРИЛЛИЦА" "$f" | sort -u | head -5)
	echo "$n: ${end:-БЕЗ КОНЦОВКИ}"; [ -n "$e" ] && echo "$e"; [ -z "$end" ] || [ -n "$e" ] && bad=1
done
echo "журналы: $O"; [ $bad = 0 ] && echo "МОЖНО ВЫКЛАДЫВАТЬ" || echo "НЕ ВЫКЛАДЫВАТЬ"; exit $bad
