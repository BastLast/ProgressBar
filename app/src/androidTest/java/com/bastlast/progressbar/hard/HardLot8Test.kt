package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.Hard
import com.bastlast.progressbar.levels.GrandFinale
import com.bastlast.progressbar.levels.GreasyPattern
import com.bastlast.progressbar.levels.HardFinale
import com.bastlast.progressbar.levels.HardFinale.Memory
import com.bastlast.progressbar.levels.LostPercent
import com.bastlast.progressbar.levels.NinetyNine
import com.bastlast.progressbar.levels.OneButton
import com.bastlast.progressbar.levels.Toothpaste
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** The end of the game - 93 96 97 98 99 100, by their places. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot8Test : HardPlayer() {
    private val y = HardFinale.Y
    private val tube = 0f to 0f
    private val big = -262f to 120f
    private val small = 262f to 150f

    /** A phone left asleep by an earlier test. */
    @Before fun wakeUp() {
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
    }

    override val ways = mapOf<Int, Activity.() -> Unit>(
        // The only way in five pours
        96 to {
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
            drag(170f to 118f, 260f to 60f)
            live(1_000)
            drag(-285f to 118f, 145f to 118f, steps = 30, settle = 900)
            waitFor(4) { paste.isEmpty }
            if (!isOver) drag(onScreen { paste.capAt.let { it.x to it.y } }, 169f to 118f, steps = 20)
            live(500)
        },
        // Drawn; what the light shows is not played here
        93 to {
            react()
            drag(*onScreen { (this as GreasyPattern).path }.map { GreasyPattern.dotX(it) to GreasyPattern.dotY(it) }.toTypedArray(), steps = 8)
            rest(600)
        },
        // One side, then at once the other
        87 to {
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
        // Behind its door, as soon as it has its back turned
        99 to {
            val level = this as NinetyNine
            waitFor { level.phase == NinetyNine.Phase.GONE }
            tapHard(onScreen { level.doorAt }.let { on(it.first, it.second) })
            waitFor { level.isRoomOpen }
            waitFor { !level.isLooking }
            tapHard(NinetyNine.LOST_AT.let { on(it.first, it.second) })
            waitUntil(10) { isOver }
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
        // The door, then at once whoever is behind it
        99 to {
            waitFor { (this as NinetyNine).phase == NinetyNine.Phase.GONE }
            press(onScreen { (this as NinetyNine).doorAt }.let { on(it.first, it.second) })
            waitFor { (this as NinetyNine).isRoomOpen }
            repeat(3) { if (!isOver) press(NinetyNine.LOST_AT.let { on(it.first, it.second) }) }
        }
    )

    /** Another test may have left it in level 1. */
    @Before fun bringTheLostPercentHome() = LostPercent.write(context, LostPercent.HOME)

    private fun behindTheDoor(): NinetyNine = (openHard(99) as NinetyNine).also { level ->
        level.waitFor { level.phase == NinetyNine.Phase.GONE }
        level.touch(level.doorAt)
        level.waitFor { level.isRoomOpen }
    }

    private fun NinetyNine.touch(place: Pair<Float, Float>) = press(on(place.first, place.second))

    @Test fun theLostPercentCaughtTooSoonIsAFall() {
        val level = behindTheDoor()
        rest(300)
        assertTrue("it is on its guard first", onScreen { level.isLooking })
        level.touch(NinetyNine.LOST_AT)
        assertTrue(level.isFallen)
        assertEquals(1, falls)
        // The next try starts at the door
        assertTrue(waitUntil { shown().let { it is NinetyNine && it !== level } })
        assertEquals(NinetyNine.Phase.GONE, (shown() as NinetyNine).let { again -> onScreen { again.phase } })
    }

    /** Nothing is written down there, and a new climb starts from nothing. */
    @Test fun nobodyIsLeftBehindByAClimb() {
        behindTheDoor()
        assertEquals(LostPercent.HOME, LostPercent.of(context))
        assertNull((open(Hard.start(context)) as OneButton).let { onScreen { it.guest } })
    }

    override val oldStillWins = mapOf(93 to "that way knows the pattern without looking: what is harder is to learn it in four seconds")
}
