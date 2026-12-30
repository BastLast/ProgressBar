#!/bin/bash
# Plays level 80 (the pieces to line up), level 86 (the piggy bank) and level 83 (from the icon of the game, once killed),
# on a running emulator whose image allows `adb root`, and checks that the likely mistakes do not win.
# Usage: scripts/play-sensors-pieces-piggy-icon.sh [emulator-5554]
set -u
# The numbers of the levels are their ids, not those they show
. "$(dirname "$0")/level.sh"
PKG=com.bastlast.progressbar
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
failed=0
$ADB root > /dev/null; $ADB wait-for-device

hold() { $ADB emu sensor set acceleration "$1" > /dev/null; }
won() { $ADB shell "run-as $PKG cat files/done 2>/dev/null" | tr ',' '\n' | grep -q "^$1\$"; }
# try <number> <done or nothing> <what is tried> <gravity on arrival> <moves>
try() {
	local number=$1 expected=$2 name=$3 start=$4 got=nothing; shift 4
	$ADB shell am force-stop $PKG
	$ADB shell "run-as $PKG sh -c 'mkdir -p files; rm -f files/done files/skipped files/save'"
	# All those before it are won, or its shortcut would not open it
	[ "$number" = 83 ] && $ADB shell "run-as $PKG sh -c 'seq -s, 1 100 | sed s/,83,/,/ > files/done'"
	hold "$start"
	$ADB shell am start -W -n "$PKG/$(activity "$number")" > /dev/null 2>&1; sleep 2
	"$@"; sleep 1
	won "$number" && got=done
	if [ $got = "$expected" ]; then echo "level $number, $name: $got, as expected"; else echo "level $number, $name: $got INSTEAD OF $expected"; failed=1; fi
}

# In landscape in front of the eyes, leaning back by 38 degrees, then tilted by so many degrees sideways and forwards
SITTING=6.04:0:7.73
tilted() { awk -v a="$1" -v b="$2" 'BEGIN { r = atan2(0, -1) / 180; p = 38 * r + b * r; a *= r; g = 9.81; printf "%.2f:%.2f:%.2f", g * cos(a) * sin(p), -g * sin(a), g * cos(a) * cos(p) }'; }
# The right angle is in one of four corners
look_around() {
	for corner in "11.5 8.5" "-11.5 8.5" "11.5 -8.5" "-11.5 -8.5"; do
		won 80 || { hold "$(tilted $corner)"; sleep 3; }
	done
}
shake_about() { for _ in 1 2 3 4; do hold "$(tilted 25 20)"; sleep 0.3; hold "$(tilted -25 -20)"; sleep 0.3; done; }
still() { sleep 5; }

# Taps on the back of a phone held this way, more than needed: the emulator may miss one
tap_it() { local x=${1%%:*} rest=${1#*:}; for _ in 1 2 3 4 5 6 7 8; do hold "$(awk -v x="$x" 'BEGIN { print x + 5 }'):$rest"; sleep 0.05; hold "$1"; sleep 0.4; done; }
OVER=-8.5:0:4.9
turn_and_tap() { hold $OVER; sleep 1.2; tap_it $OVER; }
turn_only() { hold $OVER; sleep 4; }
tap_only() { tap_it $SITTING; }

# The middle of what is on the screen with this text
find_text() {
	$ADB shell uiautomator dump /sdcard/screen.xml > /dev/null 2>&1
	$ADB shell cat /sdcard/screen.xml | grep -oE "(text|content-desc)=\"$1\"[^>]*bounds=\"[^\"]*\"" | head -1 | grep -oE '[0-9]+,[0-9]+' | tr ',' ' ' | xargs | awk 'NF >= 4 { print int(($(NF-3) + $(NF-1)) / 2), int(($(NF-2) + $NF) / 2) }'
}
from_the_icon() {
	local icon="" entry
	$ADB shell input keyevent HOME; sleep 3
	$ADB shell am kill $PKG; sleep 1
	$ADB shell pidof $PKG > /dev/null && echo "the game is still alive"
	# All the apps, then the icon of the game
	for _ in 1 2 3; do
		[ -n "$icon" ] || { $ADB shell input swipe 540 1900 540 500 200; sleep 3; icon=$(find_text ProgressBar); }
	done
	[ -n "$icon" ] || { echo "no icon"; return; }
	$ADB shell input swipe $icon $icon 1200; sleep 1.5
	entry=$(find_text '100.?%')
	[ -n "$entry" ] || { echo "no shortcut"; return; }
	$ADB shell input tap $entry; sleep 4
	$ADB shell dumpsys activity activities | grep -E "Hist +#" | grep $PKG | sed 's/^ */  under the player: /'
}

try 80 done "looking around" $SITTING look_around
try 80 nothing "held still" $SITTING still
try 80 nothing "waved about" $SITTING shake_about
try 86 done "turned over, then tapped" $SITTING turn_and_tap
try 86 nothing "only turned over" $SITTING turn_only
try 86 nothing "tapped the right way up" $SITTING tap_only
try 83 done "from the icon, the game killed" $SITTING from_the_icon
try 83 nothing "left alone" $SITTING still
hold 0:0:9.81
exit $failed
