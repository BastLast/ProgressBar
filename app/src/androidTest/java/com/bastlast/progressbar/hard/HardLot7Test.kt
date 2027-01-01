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
import com.bastlast.progressbar.levels.BlindSearch
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.LinkedPieces
import com.bastlast.progressbar.levels.SafeCracking
import com.bastlast.progressbar.levels.Scene
import kotlin.math.hypot
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Lot 7 of the great redraw: 88 83 67 89 47 77, and 48 84 94 82 71. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot7Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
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
            Level.haste = 0.5f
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
            Level.haste = 1f
        },
        // The one that makes a hundred
        83 to {
            rest(1_000)
            react()
            pressOnIcon { it == 100 }
            rest(1_500)
        },
        // Slowly, and without a move as long as the watchman is near
        89 to { crackWatched() },
        // Laid down three times, and pressed before it is up again
        88 to {
            while (!isOver) {
                react()
                glide(44f to 88f, 74f to 118f, during = 150)
                react()
                tapHard(on(-60f, 112f))
                rest(1_400)
            }
        }
    )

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
        // On a busy machine the safe lives more slowly than the fuse: its twin on iPhone is the one that times it
        Level.haste = 0.3f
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
        Level.haste = 1f
    }

    private fun sums() = ShortcutManagerCompat.getDynamicShortcuts(context).associateBy { one -> one.shortLabel.split(" × ").mapNotNull { it.toIntOrNull() }.reduceOrNull(Int::times) }

    /** As the home screen does, with the button that is worth so much. */
    private fun pressOnIcon(isIt: (Int) -> Boolean) {
        val (_, shortcut) = sums().entries.first { (worth, _) -> worth != null && isIt(worth) }
        context.startActivities(shortcut.intents.onEach { it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
    }

    override val old = mapOf<Int, Activity.() -> Unit>(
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

    @Test fun theOtherSumsAreFalls() {
        for (isMore in listOf(false, true)) {
            openHard(83)
            assertEquals(3, sums().size)
            pressOnIcon { if (isMore) it > 100 else it < 100 }
            assertTrue(waitUntil(8) { falls == 1 })
            assertFalse(hasWonHard(83))
        }
    }
}
