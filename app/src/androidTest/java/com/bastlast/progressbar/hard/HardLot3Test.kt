package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.PondReflection
import com.bastlast.progressbar.levels.RubberBand
import com.bastlast.progressbar.levels.Sticker
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** The third lot of the great redraw: 79 62 63 44 81 50 59, and 23 34 28 22 14. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot3Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        79 to {
            val band = this as RubberBand
            live(800)
            while (!isOver) {
                react()
                pull { band.trapezes.depth }
                live(1_800)
            }
        },
        62 to {
            live(600)
            while (!isOver) {
                // Where it was when the hand made up its mind
                val (x, y) = onScreen { (this as PondReflection).ghost().let { it.x to it.y } }
                react()
                tapHard(on(x, y))
                live(1_000)
            }
        },
        63 to {
            live(600)
            for (corner in 0..2) {
                react()
                peel { loose[corner] }
                live(900)
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        79 to { drag(40f to 0f, 60f to bottom * 0.75f) },
        62 to { PondReflection.SPOTS.forEach { (x, y) -> if (!isOver) press(on(x, y)); rest(700) } },
        63 to { peel { 1f to 1f } }
    )

    /** Draws the band down under the trapeze, and lets go. */
    private fun Activity.pull(depth: () -> Float) {
        val x = onScreen { (this as RubberBand).trapezes.home }
        val start = near(on(x, 0f))
        val shift = start.second - on(x, 0f).second
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, start)
        for (step in 1..20) {
            send(MotionEvent.ACTION_MOVE, down, start.first to on(x, onScreen { depth() } * step / 20).second + shift)
            rest(15)
        }
        send(MotionEvent.ACTION_MOVE, down, start.first to near(on(x, onScreen { depth() })).second + shift)
        rest(30)
        send(MotionEvent.ACTION_UP, down, start)
    }

    /** One corner of the poster, as far as the middle. */
    private fun Activity.peel(which: Sticker.() -> Pair<Float, Float>) {
        if (isOver) return
        val (x, y) = onScreen { (this as Sticker).which() }
        val low = (resources.displayMetrics.heightPixels - on(0f, 0f).second) / unit - 62 * dp / unit
        val high = -on(0f, 0f).second / unit + 32
        glide(x * (reach - 20) to if (y > 0) low else high, x * -120 to 20f, x * -260 to (if (y > 0) -60f else 90f), during = 250)
    }

    @Test fun aPinnedCornerIsTorn() {
        openHard(63).run {
            live(1_700)
            peel { -loose[0].first to -loose[0].second }
            rest(200)
        }
        assertEquals(1, falls)
    }

    @Test fun theTrapezeIsMissed() {
        for (share in listOf(0.45f, 1.6f)) {
            openHard(79).run {
                live(1_700)
                pull { (this as RubberBand).trapezes.depth * share }
                live(600)
            }
            assertEquals(if (share < 1) "too weak" else "too strong", 1, falls)
        }
    }
}
