# shellcheck shell=bash
# Read by the scripts that play the levels: `activity 27` is the screen of the level whose id is 27, as told by the
# list of the game. An id is not the number the player sees.
activity() {
	sed -nE "s/^    Entry\($1, ([A-Za-z]+)::class\.java.*/.levels.\1/p" "$(dirname "${BASH_SOURCE[0]}")/../app/src/main/java/com/bastlast/progressbar/levels/Levels.kt"
}
