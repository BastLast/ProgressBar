#!/bin/bash
# Plays level 89, the safe, after its most likely mistakes, on a running emulator whose image allows `adb root`.
# Usage: scripts/play-sensors-f.sh [emulator-5554]
set -u
PKG=com.bastlast.progressbar
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
failed=0
$ADB root > /dev/null; $ADB wait-for-device

sensor() { $ADB emu sensor set "$1" "$2" > /dev/null; }
won() { $ADB shell "run-as $PKG cat files/done 2>/dev/null" | tr ',' '\n' | grep -qx 89; }
now=0
side=1
# Holds the phone upright, in landscape, turned clockwise by so many degrees: the axes are those of the phone
hold() {
	now=$1
	sensor acceleration "$(awk -v a="$1" -v back="${2:-1}" 'BEGIN { a *= atan2(0, -1) / 180; printf "%.2f:%.2f:2", back * 9.6 * cos(a), back * 9.6 * sin(a) }')"
}
# Turns it from where it is, by steps small enough for a hand
turn() {
	local to=$1 way=3
	[ "$to" -lt "$now" ] && way=-3
	while [ $(((to - now) * way)) -gt 0 ]; do hold $((now + way)) "$side"; sleep 0.03; done
	sleep 0.6
}
# try <won or nothing> <what is tried> <moves>
try() {
	local expected=$1 name=$2 got=nothing
	$ADB shell am force-stop $PKG
	$ADB shell "run-as $PKG sh -c 'mkdir -p files; rm -f files/done files/skipped files/save'"
	# Upright before it opens: from there on, any change is a turn
	hold 0 "$side"; sleep 0.5
	$ADB shell am start -W -n "$PKG/.levels.Level89" > /dev/null 2>&1
	side=1
	$ADB shell dumpsys window displays | grep -q 'mCurrentRotation=ROTATION_270' && side=-1
	hold 0 $side; sleep 2
	$3; sleep 1.5
	won && got=won
	if [ $got = "$expected" ]; then echo "level 89, $name: $got, as expected"; else echo "level 89, $name: $got INSTEAD OF $expected"; failed=1; fi
}

wheel() { turn 51; turn -42; turn 42; }
one_way() { turn 57; turn 0; turn 57; }
wrong_way() { turn -51; turn 0; }
finger() { for _ in 1 2 3; do $ADB shell input swipe 1200 600 1400 800 300; sleep 0.4; done; }
shake() { for _ in 1 2 3 4 5 6 7 8; do sensor acceleration 9.6:14:2; sleep 0.1; sensor acceleration 9.6:-14:2; sleep 0.1; done; hold 0 $side; }
# On a table only the gyroscope feels it turn: 1 radian per second, clockwise first
on_a_table() {
	sensor acceleration 0:0:9.81; sleep 1
	sensor gyroscope 0:0:-1; sleep 1; sensor gyroscope 0:0:1; sleep 3; sensor gyroscope 0:0:-1; sleep 3; sensor gyroscope 0:0:0
}

try nothing "the dial turned with a finger" finger
try nothing "always the same way" one_way
try nothing "shaken" shake
try nothing "the wrong way first" wrong_way
try won "right, left, right" wheel
try won "lying on a table" on_a_table
sensor gyroscope 0:0:0; sensor acceleration 0:0:9.81
exit $failed
