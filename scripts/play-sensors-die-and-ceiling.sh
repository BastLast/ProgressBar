#!/bin/bash
# Plays level 66 (the die) and level 74 (the ceiling), on a running emulator whose image allows `adb root`, and
# checks that the likely mistakes do not win. The debug build has to be installed.
# Usage: scripts/play-sensors-die-and-ceiling.sh [emulator-5554]
set -u
# The numbers of the levels are their ids, not those they show
. "$(dirname "$0")/level.sh"
PKG=com.bastlast.progressbar
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
failed=0
$ADB root > /dev/null; $ADB wait-for-device

# hold <gravity> <seconds>: x to the right of the phone held upright, y to its top, z out of the screen
hold() { $ADB emu sensor set acceleration "$1" > /dev/null; sleep "$2"; }
has_won() { $ADB shell "run-as $PKG cat files/done 2>/dev/null" | tr ',' '\n' | grep -q "^$1\$"; }
# try <number> <done or nothing> <what is tried> <gravity on arrival> <moves>
try() {
	local number=$1 expected=$2 name=$3 start=$4 got=nothing; shift 4
	$ADB shell am force-stop $PKG
	$ADB shell "run-as $PKG sh -c 'mkdir -p files; rm -f files/done files/skipped files/save'"
	hold "$start" 0
	$ADB shell am start -W -n "$PKG/$(activity "$number")" > /dev/null 2>&1; sleep 2
	"$@"; sleep 1
	has_won "$number" && got=done
	if [ $got = "$expected" ]; then echo "level $number, $name: $got, as expected"; else echo "level $number, $name: $got INSTEAD OF $expected"; failed=1; fi
}

SIZE=$($ADB shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+')
SHORT=${SIZE%x*}; LONG=${SIZE#*x}
# tap <from the left> <from the top>, in thousandths of the screen in landscape
tap() { $ADB shell input tap $((LONG * $1 / 1000)) $((SHORT * $2 / 1000)); }

five_faces() { for side in 0:0:9.8 0:9.8:0 0:-9.8:0 9.8:0:0 -9.8:0:0; do hold $side 2.5; done; }
six_faces() { five_faces; hold 0:0:-9.8 2.5; }
in_between() { for side in 7:0:7 0:7:7 0:-7:7 -7:0:7 -7:0:-7 7:0:-7; do hold $side 1; done; }
touch_the_cells() { for x in 550 610 665 720; do tap $x 690; done; tap 610 580; tap 610 810; }

# The balloon is at the height of the bar, 186 units to the left of its middle, 50 degrees above where the phone looked at first
raise_and_press() { hold 9.77:0:-0.85 2; tap 291 428; }
lower_and_press() { hold 9.8:0:0.2 2; tap 291 428; }
raise_only() { hold 9.77:0:-0.85 2; }
press_at_once() { tap 291 428; tap 291 200; tap 291 690; }
scroll() { for _ in 1 2 3; do $ADB shell input swipe $((LONG / 2)) $((SHORT / 4)) $((LONG / 2)) $((SHORT * 4 / 5)) 200; tap 291 428; done; }

# Held in landscape in front of the eyes, the back of the phone looking 45 degrees below the horizon
SITTING=6.93:0:6.93
try 66 done "six faces" $SITTING six_faces
try 66 nothing "five faces" $SITTING five_faces
try 66 nothing "held askew" $SITTING in_between
try 66 nothing "the cells touched" $SITTING touch_the_cells
try 74 done "raised, then pressed" $SITTING raise_and_press
try 74 done "lying, lowered, then pressed" 6.3:0:-7.5 lower_and_press
try 74 nothing "raised only" $SITTING raise_only
try 74 nothing "pressed at once" $SITTING press_at_once
try 74 nothing "scrolled" $SITTING scroll
hold 0:0:9.81 0
exit $failed
