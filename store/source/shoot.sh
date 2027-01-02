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
xcrun simctl launch --terminate-running-process "$udid" com.bastlast.progressbar >/dev/null; sleep 3
trial=$(mktemp -d)/trial.png; xcrun simctl io "$udid" screenshot "$trial" >/dev/null 2>&1
[ "$(sips -g pixelWidth "$trial" | awk 'END{print $2}')" -gt "$(sips -g pixelHeight "$trial" | awk 'END{print $2}')" ] || { echo "turn the $kind on its side first"; exit 1; }
[ "$3" = workshop ] || {
    shot 1 -id 1 -then half
    for id in 4 57 97; do shot $id -id $id; done
    # The bar is broken for less than a second
    tries=$(mktemp -d)
    xcrun simctl launch --terminate-running-process "$udid" com.bastlast.progressbar -unlocked YES -look colour -id 1 -hard YES -then fall >/dev/null; sleep 3
    for i in 1 2 3 4 5 6 7 8; do xcrun simctl io "$udid" screenshot "$tries/$i.png" >/dev/null 2>&1; done
    python3 "$here/pick.py" "$here/$kind/hard-1.png" "$tries"/*.png
    rm -r "$tries"
}
for l in fr en de es pt-BR it nl pl tr ru id ja ko zh-Hans; do
    shot "workshop-${l%%-*}" -screen editor -draft "$here/workshop.json" -AppleLanguages "($l)"
done
