package com.bastlast.progressbar.hard

import android.app.Activity
import android.content.Context
import android.os.SystemClock
import android.view.MotionEvent
import androidx.core.content.edit
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.Hard
import com.bastlast.progressbar.levels.GrandFinale
import com.bastlast.progressbar.levels.GreasyPattern
import com.bastlast.progressbar.levels.HardFinale
import com.bastlast.progressbar.levels.HardFinale.Memory
import com.bastlast.progressbar.levels.Toothpaste
import org.junit.Before
import org.junit.runner.RunWith

/** The end of the game - 93 96 97 98 99 100, by their places. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot8Test : HardPlayer() {
    private val y = HardFinale.Y
    private val tube = 0f to 0f
    private val big = -262f to 120f
    private val small = 262f to 150f

    /** What an earlier test may have left behind; and a phone left asleep by it. */
    @Before fun forgetNinetyNine() {
        context.getSharedPreferences("${Hard.FILE}_level99", Context.MODE_PRIVATE).edit(commit = true) { clear() }
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
    }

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
        // The ten memories, each by its own rules
        100 to {
            val m = (this as GrandFinale).memories
            live(1_500)
            while (!isOver && !isFinishing && onScreen { m.index } < 9) remember(m)
            for (way in listOf(-1, 1)) {
                if (!isOver) drag(0f to 0f, 0f to way * 125f, steps = 14)
                react()
            }
            rest(3_500)
        },
        // Left twice
        99 to {
            repeat(2) {
                if (!isOver) live(4_500)
                sleep(1_500)
                waitUntil { onScreen { hasWindowFocus() } }
            }
            // Won, the next level opens by itself: not over the next try
            waitUntil(8) { falls > 0 || shown().let { it != null && it !== this } }
            rest(500)
        }
    )

    /** One move for what is asked now. */
    private fun Activity.remember(m: HardFinale) {
        val before = onScreen { m.memory }
        fun toss(way: Float) {
            if (!isOver) drag(-way * 60 to 150f, way * 60 to 150f, steps = 4, settle = 20)
        }
        when (before) {
            Memory.SIGNS -> {
                waitFor { m.isPlus }
                tapHard(on(0f, y))
                rest(60)
            }
            Memory.NUMBERS -> {
                react()
                tapHard(on((onScreen { m.place } - 1) * 190f, y))
                live(300)
            }
            Memory.LANE -> {
                react()
                toss(-onScreen { m.side })
                live(900)
            }
            Memory.SNOW -> {
                react()
                val down = SystemClock.uptimeMillis()
                send(MotionEvent.ACTION_DOWN, down, near(on(0f, y)))
                while (!isOver && onScreen { m.memory } == Memory.SNOW) {
                    send(MotionEvent.ACTION_MOVE, down, near(on(onScreen { m.x }, y)))
                    rest(40)
                }
                send(MotionEvent.ACTION_UP, down, on(0f, y))
            }
            Memory.TENNIS -> {
                // Seen coming, as a hand does
                waitUntil(4) { isOver || onScreen { m.way >= 0.72f || m.memory != Memory.TENNIS } }
                if (onScreen { m.memory } == Memory.TENNIS) toss(-onScreen { m.side })
            }
            Memory.LEDGES -> {
                react()
                tapHard(onScreen { m.button.x to m.button.y }.let { on(it.first, it.second) })
                live(250)
            }
            Memory.BELL -> {
                waitFor { m.second > 7.5f || m.memory != Memory.BELL }
                if (onScreen { m.memory } == Memory.BELL) tapHard(on(HardFinale.KEY, y))
                rest(60)
            }
            Memory.HANDS -> rest(100)
            Memory.LACE -> for (side in listOf(1f, -1f)) {
                react()
                if (!isOver) drag(side * 128 to y + 44, side * 200 to y + 50)
                live(300)
            }
            Memory.PULL -> Unit
        }
        if (onScreen { m.memory } != before) live(350)
    }

    override val old = mapOf<Int, Activity.() -> Unit>(
        96 to { for ((from, to) in listOf(tube to big, small to big, big to tube)) { if (!isOver) press(on(from.first, from.second)); if (!isOver) press(on(to.first, to.second)); live(1_700) } },
        95 to {
            drag(170f to 118f, 260f to 60f)
            live(1_000)
            drag(-285f to 118f, 145f to 118f, steps = 30)
        },
        87 to { drag(100f to 0f, 100f to bottom * 0.97f) },
        100 to { repeat(12) { if (!isOver) press(on(0f, 118f)) } },
        99 to {
            live(3_000)
            sleep(1_500)
        }
    )

    override val oldStillWins = mapOf(93 to "that way knows the pattern without looking: what is harder is to learn it in four seconds")
}
