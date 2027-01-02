#!/bin/sh
# Takes the screens make.py needs from a booted simulator that has the Debug game: store/source/shoot.sh <udid> iphone|ipad [workshop, for it alone]
# An iPad has to lie on its side.
# The levels go by the number they were born with; the workshop shows words, so it is taken in every language.
here=$(cd "$(dirname "$0")" && pwd)
shot() { # name, arguments of the game
    name=$1; shift
    xcrun simctl launch --terminate-running-process "$udid" com.bastlast.progressbar -unlocked YES -look colour "$@" >/dev/null && sleep 4
    xcrun simctl io "$udid" screenshot "$here/$kind/$name.png" >/dev/null 2>&1 || echo "$name is missing"
}
udid=$1 kind=$2
[ "$3" = workshop ] || { for id in 18 34 52 71 73 84 87 90; do shot $id -id $id; done
shot hard-7 -id 7 -hard YES; }
for l in fr en de es pt-BR it nl pl tr ru id ja ko zh-Hans; do
    shot "workshop-${l%%-*}" -screen editor -draft "$here/workshop.json" -AppleLanguages "($l)"
done
