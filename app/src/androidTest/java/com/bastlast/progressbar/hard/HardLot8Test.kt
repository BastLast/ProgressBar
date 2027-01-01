package com.bastlast.progressbar.hard

import android.app.Activity
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.GreasyPattern
import com.bastlast.progressbar.levels.Toothpaste
import org.junit.runner.RunWith

/** The end of the game - 93 96 97 98 99 100, by their places. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot8Test : HardPlayer() {
    private val tube = 0f to 0f
    private val big = -262f to 120f
    private val small = 262f to 150f

    override val ways = mapOf<Int, Activity.() -> Unit>(
        // The only way in five pours
        96 to {
            live(1_500)
            for ((from, to) in listOf(big to tube, small to big, tube to small, small to big, big to tube)) {
                react()
                tapHard(on(from.first, from.second))
                react()
                tapHard(on(to.first, to.second))
                if (!isOver) live(1_900)
            }
        },
        // The cap off, the tube from its very end, and the cap back on
        95 to {
            val paste = this as Toothpaste
            live(1_500)
            drag(170f to 118f, 260f to 60f)
            live(1_000)
            drag(-285f to 118f, 145f to 118f, steps = 30, settle = 900)
            waitFor(4) { paste.isEmpty }
            if (!isOver) drag(onScreen { paste.capAt.let { it.x to it.y } }, 169f to 118f, steps = 20)
            live(500)
        },
        // Drawn; what the light shows is not played here
        93 to {
            live(1_500)
            react()
            drag(*onScreen { (this as GreasyPattern).path }.map { GreasyPattern.dotX(it) to GreasyPattern.dotY(it) }.toTypedArray(), steps = 8)
            rest(600)
        },
        // One side, then at once the other
        87 to {
            live(1_500)
            for (share in listOf(-0.97f, 0.97f)) {
                if (!isOver) drag(20f to 0f, 20f to bottom * share, steps = 14)
                react()
            }
            rest(1_500)
        },
        // Left twice
        99 to {
            repeat(2) {
                if (!isOver) live(4_500)
                sleep(1_500)
            }
            rest(3_000)
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        96 to { for ((from, to) in listOf(tube to big, small to big, big to tube)) { if (!isOver) press(on(from.first, from.second)); if (!isOver) press(on(to.first, to.second)); live(1_700) } },
        95 to {
            drag(170f to 118f, 260f to 60f)
            live(1_000)
            drag(-285f to 118f, 145f to 118f, steps = 30)
        },
        87 to { drag(100f to 0f, 100f to bottom * 0.97f) },
        99 to {
            live(3_000)
            sleep(1_500)
        }
    )

    override val oldStillWins = mapOf(93 to "that way knows the pattern without looking: what is harder is to learn it in four seconds")
}
