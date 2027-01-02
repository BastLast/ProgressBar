#!/bin/bash
# Takes the screens make.py needs from a running emulator that has the debug game: store/source/shoot-android.sh [serial]
# It leaves as soon as tests start there, and goes on from where it was when run again. What was on the shelf of the
# workshop is put back at the end. The image of the emulator must have `su`.
here=$(cd "$(dirname "$0")" && pwd); out=$here/android; mkdir -p "$out"
source "$here/../../scripts/level.sh"
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
PKG=com.bastlast.progressbar; ID=00000000-0000-4000-8000-000000000001; SHELF=files/levels.json SPOKEN=/data/local/tmp/progressbar-language
restore() {
	busy && { echo "busy: the shelf and the language are to be put back, by running this again"; return; }
	$ADB shell "am force-stop $PKG; cmd locale set-app-locales $PKG --locales \"\$(cat $SPOKEN)\"; rm -f $SPOKEN; run-as $PKG sh -c '[ -f $SHELF.kept ] && mv $SHELF.kept $SHELF || rm -f $SHELF'"
}
# An emulator that does not answer is no more free than one where tests run
busy() { local all; all=$($ADB shell ps -A -o ARGS 2> /dev/null) && [ -n "$all" ] || return 0; grep -q "[i]nstrument -w" <<< "$all"; }
shot() { # name, activity and its extras
	[ -s "$out/$1.png" ] && return
	busy && { echo "$1: tests are running, or the emulator is off"; exit 1; }
	$ADB shell "am force-stop $PKG; su 0 am start -n $PKG/$2" > /dev/null 2>&1; sleep 4
	[ -n "$3" ] && { $ADB shell input tap $3; sleep 1; }
	busy && { echo "$1: tests are running, or the emulator is off"; exit 1; }
	$ADB shell dumpsys activity activities | grep -q "ResumedActivity.*$PKG" || { echo "$1 did not open"; return; }
	$ADB exec-out screencap -p > "$out/$1.png"
}
size=$($ADB shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+'); low=${size%x*} long=${size#*x}
plus="$((long / 2)) $((low * 79 / 100))"
# Three presses of twenty
shot 1 "$(activity 1)" "$plus; input tap $plus; input tap $plus"
for id in 4 57 97; do shot $id "$(activity $id)"; done
# In HARDCORE, a press on the minus breaks the bar: pressed until it does, looking all the while
for try in 1 2 3; do
	[ -s "$out/hard-1.png" ] && break
	busy && { echo "hard-1: tests are running, or the emulator is off"; exit 1; }
	tries=$(mktemp -d)
	$ADB shell "am force-stop $PKG; su 0 am start -n $PKG/$(activity 1) --es mode PRACTICE" > /dev/null 2>&1; sleep 3
	$ADB shell "for i in 1 2 3 4 5 6 7 8 9 10 11 12; do input tap $plus; screencap -p /data/local/tmp/shot-\$i.png; done"
	for i in 1 2 3 4 5 6 7 8 9 10 11 12; do $ADB pull "/data/local/tmp/shot-$i.png" "$tries/$(printf %02d $i).png" > /dev/null 2>&1; done
	$ADB shell 'rm -f /data/local/tmp/shot-*.png'
	python3 "$here/pick.py" "$out/hard-1.png" "$tries"/*.png
	rm -r "$tries"
done
busy && exit 1
trap restore EXIT
# The language the game was in, unless an earlier go already wrote it down
$ADB shell "[ -f $SPOKEN ] || cmd locale get-app-locales $PKG | sed -n 's/.*\[\(.*\)\].*/\1/p' > $SPOKEN"
printf '[{"id":"%s","recipes":[%s]}]' $ID "$(cat "$here/workshop.json")" | $ADB shell "run-as $PKG sh -c 'mkdir -p files; [ -f $SHELF ] && [ ! -f $SHELF.kept ] && cp $SHELF $SHELF.kept; cat > $SHELF'"
for l in fr en de es pt-BR it nl pl tr ru id ja ko zh-CN; do
	busy && exit 1
	$ADB shell cmd locale set-app-locales $PKG --locales $l
	shot "workshop-${l%%-*}" ".workshop.Editor --es draft $ID"
done
for name in 1 4 57 97 hard-1 workshop-{fr,en,de,es,pt,it,nl,pl,tr,ru,id,ja,ko,zh}; do [ -s "$out/$name.png" ] || { echo "$name is missing"; lacking=1; }; done
exit ${lacking:-0}
