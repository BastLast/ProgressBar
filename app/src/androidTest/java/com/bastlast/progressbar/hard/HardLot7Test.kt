package com.bastlast.progressbar.hard

import android.app.Activity
import android.content.Intent
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.MotionEvent
import android.view.ViewGroup
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.view.children
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.AskForHelp
import com.bastlast.progressbar.levels.BlindSearch
import com.bastlast.progressbar.levels.FarAwayBar
import com.bastlast.progressbar.levels.GlowInTheDark
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.LinkedPieces
import com.bastlast.progressbar.levels.SafeCracking
import com.bastlast.progressbar.levels.Scene
import com.bastlast.progressbar.levels.ScratchCoat
import com.bastlast.progressbar.levels.SwappedDigits
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.math.sqrt
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Lot 7 of the great redraw: 88 83 67 89 47 77, and 48 84 94 82 71. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot7Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // Above the bar, row after row, round the stones
        48 to {
            val coat = this as ScratchCoat
            waitFor { coat.stones.isNotEmpty() }
            val half = reach - 14
            val top = onScreen { scene().edges.top } + 20
            var y = -34f
            while (y > top && !isOver) {
                var from = -half
                // A hand that trembles keeps away
                for (stone in onScreen { coat.stones }.sortedBy { it.x }) if (abs(stone.y - y) < 38) {
                    val away = sqrt(40 * 40 - (stone.y - y) * (stone.y - y))
                    if (stone.x - away > from + 8 && !isOver) stroke(from to y, stone.x - away to y)
                    from = stone.x + away
                }
                if (!isOver) stroke(from to y, half to y)
                y -= 19
            }
            rest(2_000)
        },
        // As it reads 95, and not before
        71 to {
            val digits = this as SwappedDigits
            val (left, right) = onScreen { scene().digit(0).centerX() to scene().digit(1).centerX() }
            val y = onScreen { scene().digit(0).centerY() }
            glide(left to y, right + 10 to y)
            rest(400)
            react()
            // It waits for the hole to come under it
            val down = SystemClock.uptimeMillis()
            val goal = near(on(reach * 0.95f, -6f))
            send(MotionEvent.ACTION_DOWN, down, on(right, y))
            for (step in 1..10) {
                val (x, from) = on(right, y)
                send(MotionEvent.ACTION_MOVE, down, x + (goal.first - x) * step / 10 to from + (goal.second - from) * step / 10)
                rest(15)
            }
            waitFor(8) { abs(digits.hole(0.03f) - reach * 0.95f) < 6 }
            send(MotionEvent.ACTION_UP, down, goal)
            rest(600)
        },
        // No further as long as a hedgehog is there
        82 to {
            val road = this as FarAwayBar
            while (!isOver) {
                waitFor(12) { !road.hedgehog!!.isThere }
                glide(200f to 30f, 200f to bottom - 30, during = 250)
            }
        },
        // Once the ship looks this way
        84 to {
            val castaway = this as AskForHelp
            repeat(5) {
                waitFor(12) { !castaway.isLooking }
                waitFor(12) { castaway.isLooking }
                tapHard(at(R.id.help))
            }
            waitUntil(30) { isOver }
        },
        // A steady stroll, then off at once
        94 to {
            val glow = this as GlowInTheDark
            while (!isOver) {
                if (!onScreen { glow.isLit }) tapHard(on(onScreen { glow.lamp }, 60f))
                live(500)
                // To the very end, in as many strokes as it takes a machine out of breath
                while (!isOver && onScreen { glow.lamp } > -0.88f * reach) stroll(glow, -reach - 20, 0.6f)
                live(300)
                stroll(glow, reach + 20, 1.5f)
                tapHard(on(onScreen { glow.lamp }, 60f))
                live(1_500)
            }
        },
        // One touch at a time, each where it has to be
        47 to {
            val bed = this as LinkedPieces
            while (!isOver) {
                val next = onScreen { bed.next() } ?: break
                react()
                tapHard(on((next - 3) * 2 * reach / 7, 70f))
                rest(200)
            }
            rest(1_000)
        },
        // Three times, each from its own side; a computer out of breath may send a quick gesture slowly
        67 to {
            repeat(3) { turn ->
                react()
                val side = if (turn == 1) -1 else 1
                val x = (turn - 1) * 170f + side * 52
                if (!isOver) send(near(on(x, -20f)), near(on(x - side * 260, -35f)))
                rest(300)
            }
            rest(700)
        },
        // Towards where it beats faster, then along with the mole
        77 to {
            val desert = this as BlindSearch
            val down = SystemClock.uptimeMillis()
            var x = 0f
            var y = 150f
            send(MotionEvent.ACTION_DOWN, down, on(x, y))
            while (!isOver) {
                val (toX, toY) = onScreen { desert.spot.x to desert.spot.y }
                // No faster than a hand that hesitates
                val far = hypot(toX - x, toY - y)
                val share = if (far > 8) 8 / far else 1f
                x += (toX - x) * share
                y += (toY - y) * share
                send(MotionEvent.ACTION_MOVE, down, near(on(x, y)))
                rest(16)
            }
            send(MotionEvent.ACTION_UP, down, on(x, y))
        },
        // The one that makes a hundred
        83 to {
            rest(1_000)
            react()
            pressOnIcon { it == 100 }
            waitUntil(20) { hasWonHard(83) || falls > 0 }
        },
        // Slowly, and without a move as long as the watchman is near
        89 to { crackWatched() },
        // Held down with a finger, and pressed with another
        88 to {
            react()
            val down = SystemClock.uptimeMillis()
            send(MotionEvent.ACTION_DOWN, down, on(44f, 74f))
            for (step in 1..10) {
                send(MotionEvent.ACTION_MOVE, down, on(44f + 4.4f * step, 74f + 4.4f * step))
                rest(15)
            }
            react()
            val hands = arrayOf(on(88f, 118f), near(on(-60f, 118f)))
            send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *hands)
            send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *hands)
            send(MotionEvent.ACTION_UP, down, hands[0])
            rest(1_400)
        }
    ).mapValues { (_, way) -> unhurried(way) }

    /** On a busy machine a drawing lives more slowly than the fuse: the twin of this test on iPhone is the one that times it. */
    private fun unhurried(way: Activity.() -> Unit): Activity.() -> Unit = {
        Level.haste = 0.3f
        way()
        Level.haste = 1f
    }

    /** From one place of the screen to the other, each move dated as if the machine had kept up. */
    private fun send(from: Pair<Float, Float>, to: Pair<Float, Float>) {
        rest(130)
        val down = SystemClock.uptimeMillis() - 125
        send(MotionEvent.ACTION_DOWN, down, down, from)
        for (step in 1..8) {
            val way = step / 8f
            send(MotionEvent.ACTION_MOVE, down, down + step * 14, from.first + (to.first - from.first) * way to from.second + (to.second - from.second) * way)
        }
        send(MotionEvent.ACTION_UP, down, down + 120, to)
    }

    /** As in the game, but the hand stops as soon as it has seen the light under the door. */
    private fun Activity.crackWatched(isCareful: Boolean = true) {
        val safe = this as SafeCracking
        onScreen { getSystemService(SensorManager::class.java).unregisterListener(safe) }
        val scene = onScreen { findViewById<ViewGroup>(R.id.level).children.filterIsInstance<Scene>().first() }
        var x = 0f
        var way = 1f
        var pace = 16f
        var stopped = 0f
        var bolts = 0
        var seen = 0f
        var before = onScreen { scene.time }
        while (!isOver) {
            rest(10)
            onScreen {
                val seconds = scene.time - before
                before = scene.time
                seen = if (isCareful && safe.watchman!!.isComing) seen + seconds else 0f
                if (scene.time > 1 && seen < 0.4f) {
                    if (safe.lock.drawn > bolts) {
                        bolts = safe.lock.drawn
                        pace = 16f
                        way = -way
                    }
                    if (safe.lock.isOn) stopped = 0.35f else if (stopped > 0) {
                        stopped -= seconds
                        if (stopped <= 0) {
                            way = -way
                            pace = maxOf(4f, pace * 0.6f)
                        }
                    } else {
                        x += way * pace * seconds
                        if (x * way > 24) way = -way
                    }
                }
                safe.angle = x + sin(scene.time * 38) * 0.4f + sin(scene.time * 4) * 0.6f
            }
        }
    }

    private fun Activity.scene() = findViewById<ViewGroup>(R.id.level).children.filterIsInstance<Scene>().first()

    /** A straight line, no faster than a hand. */
    private fun Activity.stroke(from: Pair<Float, Float>, to: Pair<Float, Float>) = glide(from, to, during = (abs(to.first - from.first) * 1.1f).toLong().coerceAtLeast(60))

    /** The lamp taken that far, in the time of the drawing. */
    private fun Activity.stroll(glow: GlowInTheDark, to: Float, seconds: Float) {
        val from = onScreen { glow.lamp }
        val down = SystemClock.uptimeMillis()
        val start = onScreen { scene().time }
        send(MotionEvent.ACTION_DOWN, down, on(from, 60f))
        var way = 0f
        while (way < 1 && !isOver) {
            way = ((onScreen { scene().time } - start) / seconds).coerceAtMost(1f)
            send(MotionEvent.ACTION_MOVE, down, on(from + (to - from) * way, 60f))
            rest(10)
        }
        send(MotionEvent.ACTION_UP, down, on(to, 60f))
    }

    private fun sums() = ShortcutManagerCompat.getDynamicShortcuts(context).associateBy { one -> one.shortLabel.split(" × ").mapNotNull { it.toIntOrNull() }.reduceOrNull(Int::times) }

    /** As the home screen does, with the button that is worth so much. */
    private fun pressOnIcon(isIt: (Int) -> Boolean) {
        val (_, shortcut) = sums().entries.first { (worth, _) -> worth != null && isIt(worth) }
        context.startActivities(shortcut.intents.onEach { it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
    }

    override val old = mapOf<Int, Activity.() -> Unit>(
        48 to {
            val top = onScreen { scene().edges.top } + 20
            var y = -30f
            while (y > top && !isOver) {
                glide(10 - reach to y, reach - 10 to y, during = 500)
                y -= 26
            }
        },
        71 to {
            val (left, right) = onScreen { scene().digit(0).centerX() to scene().digit(1).centerX() }
            val y = onScreen { scene().digit(0).centerY() }
            glide(left to y, right + 10 to y)
            rest(300)
            glide(right to y, reach * 0.4f to -10f)
        },
        82 to { repeat(14) { if (!isOver) glide(200f to 30f, 200f to bottom - 30, during = 250) } },
        84 to { repeat(5) { if (!isOver) press(at(R.id.help)); rest(300) } },
        94 to {
            stroll(this as GlowInTheDark, -reach, 1f)
            live(300)
            stroll(this, reach, 4f)
            live(300)
            press(on(onScreen { lamp }, 60f))
        },
        47 to { listOf(0, 2, 3).forEach { press(on((it - 2) * 2 * reach / 5, 34f)); rest(250) } },
        67 to { send(on(225f, -30f), on(-60f, -60f)) },
        89 to { crackWatched(isCareful = false) },
        77 to { repeat(2) { val (x, y) = onScreen { (this as BlindSearch).spot.let { it.x to it.y } }; press(on(x, y), heldFor = 1_500) } },
        83 to { ShortcutManagerCompat.getDynamicShortcuts(context).firstOrNull { "100" in it.shortLabel }?.let { context.startActivities(it.intents) } },
        88 to {
            glide(44f to 88f, 74f to 118f, during = 150)
            rest(400)
            press(on(-60f, 118f))
        }
    )

    /** Beside a stone the finger hides it, but is not on it. */
    @Test fun theStones() {
        for ((away, expected) in listOf(20f to 0, 0f to 1)) {
            var before = 0
            openHard(48).run {
                live(1_700)
                // The try before, left halfway, is a fall of its own
                before = falls
                val stone = onScreen { (this as ScratchCoat).stones.first() }
                stroke(stone.x - 80 to stone.y + away, stone.x + 80 to stone.y + away)
                rest(300)
            }
            assertEquals(expected, falls - before)
        }
    }

    @Test fun theOtherSumsAreFalls() {
        for (isMore in listOf(false, true)) {
            openHard(83)
            assertEquals(3, sums().size)
            pressOnIcon { if (isMore) it > 100 else it < 100 }
            assertTrue(waitUntil(30) { falls == 1 })
            assertFalse(hasWonHard(83))
        }
    }
}
