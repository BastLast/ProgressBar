package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.runner.RunWith

/** Lot C, strokes and patience - 45 42 53 62 57 41 51 59 43 68 60 72 48 82 93 94 77 97 54 63. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardCTest : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        51 to {
            // Over the magnet of below, under that of above, close by both; then the same from the other end
            rest(1_000)
            react()
            // A half that did not reach the other is drawn again, for nothing but the time it takes
            repeat(3) {
                for (side in listOf(-1f, 1f)) {
                    val end = reach - 8 * dp / unit
                    val first = if (side < 0) -38f else 38f
                    val way = listOf(1f to 0f, 0.66f to first, 0.33f to -first, -0.02f to 0f).map { (share, y) -> near(on(side * end * share, y)) }
                    if (!isOver) trace(way)
                    rest(700)
                    react()
                }
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        51 to {
            glide(12 - reach to 0f, reach - 12 to 5f, during = 400)
            if (!isOver) glide(reach - 12 to 0f, 0f to 20f, during = 400)
        }
    )

    /** Through places of the screen, half a second from each to the next. */
    private fun trace(points: List<Pair<Float, Float>>) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, points.first())
        points.zipWithNext { from, to ->
            for (step in 1..25) {
                send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / 25 to from.second + (to.second - from.second) * step / 25)
                rest(16)
            }
        }
        send(MotionEvent.ACTION_UP, down, points.last())
    }
}
