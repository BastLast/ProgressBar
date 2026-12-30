#!/bin/bash
# Plays level 61 (the ear) and level 69 (the lamp), on a running emulator whose image allows `adb root`, and
# checks that what is not an ear does not win.
# Usage: scripts/play-sensors-ear-and-lamp.sh [emulator-5554]
set -u
# The numbers of the levels are their ids, not those they show
. "$(dirname "$0")/level.sh"
PKG=com.bastlast.progressbar
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
failed=0
$ADB root > /dev/null; $ADB wait-for-device

sensor() { $ADB emu sensor set "$1" "$2" > /dev/null; }
has() { $ADB shell "run-as $PKG cat files/$1 2>/dev/null" | tr ',' '\n' | grep -q "^$2"; }
# try <number> <file the level ends in, or "nothing"> <what is tried> <gravity on arrival> <moves>
try() {
	local number=$1 expected=$2 name=$3 start=$4 got=nothing; shift 4
	$ADB shell am force-stop $PKG
	$ADB shell "run-as $PKG sh -c 'mkdir -p files; rm -f files/done files/skipped files/save'"
	sensor proximity 1; sensor acceleration "$start"
	$ADB shell am start -W -n "$PKG/$(activity "$number")" > /dev/null 2>&1; sleep 2
	"$@"; sleep 1
	has done "$number\$" && got=done
	has skipped "$number:FREE\$" && got=skipped
	if [ $got = "$expected" ]; then echo "level $number, $name: $got, as expected"; else echo "level $number, $name: $got INSTEAD OF $expected"; failed=1; fi
}

# Held in landscape in front of the eyes, then upright against the ear
SITTING=6:0:7.7
LYING=5:0:-8.4
ear() { sensor acceleration "$1"; sensor proximity 0; sleep "$2"; }
answer() { ear 2:9:3 4; sensor proximity 1; }
too_short() { ear 2:9:3 0.3; sensor proximity 1; }
still_there() { ear 2:9:3 4; }
hand() { sensor proximity 0; sleep 4; sensor proximity 1; }
on_a_table() { ear 0:0:9.81 4; sensor proximity 1; }
turned_only() { sensor acceleration 2:9:3; sleep 4; }

# From the quick settings, as a player does
tile() {
	local place=""
	for _ in 1 2 3 4 5; do
		[ -n "$place" ] && break
		$ADB shell cmd statusbar expand-settings; sleep 2
		$ADB shell uiautomator dump /sdcard/tiles.xml > /dev/null 2>&1
		place=$($ADB shell cat /sdcard/tiles.xml | grep -oE 'content-desc="(Flashlight|Lampe)[^"]*"[^>]*bounds="[^"]*"' | grep -oE '[0-9]+' | tail -4 | xargs)
	done
	set -- $place
	[ $# = 4 ] && $ADB shell input tap $((($1 + $3) / 2)) $((($2 + $4) / 2)) || echo "no flashlight tile"
	sleep 1; $ADB shell cmd statusbar collapse; sleep 2
}
nothing() { sleep 3; }

try 61 done "to the ear" $SITTING answer
try 61 done "to the ear, lying down" $LYING answer
try 61 nothing "not long enough" $SITTING too_short
try 61 nothing "until it comes back from the ear" $SITTING still_there
try 61 nothing "a hand on the sensor" $SITTING hand
try 61 nothing "face up on a table" 9.8:0:0 on_a_table
try 61 nothing "turned, nothing near" $SITTING turned_only
try 69 nothing "left in the dark" $SITTING nothing
try 69 done "the lamp switched" $SITTING tile
sensor proximity 1; sensor acceleration 0:0:9.81
exit $failed
