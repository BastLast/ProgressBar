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
for id in 18 34 52 71 73 84 87 90; do shot $id "$(activity $id)"; done
shot hard-7 "$(activity 7) --es mode PRACTICE"
busy && exit 1
trap restore EXIT
# The language the game was in, unless an earlier go already wrote it down
$ADB shell "[ -f $SPOKEN ] || cmd locale get-app-locales $PKG | sed -n 's/.*\[\(.*\)\].*/\1/p' > $SPOKEN"
printf '[{"id":"%s","recipes":[%s]}]' $ID "$(cat "$here/workshop.json")" | $ADB shell "run-as $PKG sh -c 'mkdir -p files; [ -f $SHELF ] && [ ! -f $SHELF.kept ] && cp $SHELF $SHELF.kept; cat > $SHELF'"
size=$($ADB shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+'); low=${size%x*} long=${size#*x}
for l in fr en de es pt-BR it nl pl tr ru id ja ko zh-CN; do
	busy && exit 1
	$ADB shell cmd locale set-app-locales $PKG --locales $l
	# A touch on the hare, for its tools to show
	shot "workshop-${l%%-*}" ".workshop.Editor --es draft $ID" "$((long * 59 / 100)) $((low * 46 / 100))"
done
for name in 18 34 52 71 73 84 87 90 hard-7 workshop-{fr,en,de,es,pt,it,nl,pl,tr,ru,id,ja,ko,zh}; do [ -s "$out/$name.png" ] || { echo "$name is missing"; lacking=1; }; done
exit ${lacking:-0}
