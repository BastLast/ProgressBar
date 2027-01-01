package com.bastlast.progressbar.hard

import android.app.Activity
import android.hardware.Sensor
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.SeekBar
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.HoldButton
import com.bastlast.progressbar.levels.InTheDark
import com.bastlast.progressbar.levels.OneButton
import com.bastlast.progressbar.levels.Padlock
import com.bastlast.progressbar.levels.PingPong
import com.bastlast.progressbar.levels.RollingBall
import com.bastlast.progressbar.levels.SliderStop
import org.junit.runner.RunWith

/** The beginning of the game - 1 2 3 4 5 6 7 9 10 11 16 17, by their places. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot1Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // Only on a plus
        1 to {
            rest(1_500)
            while (!isOver) {
                waitFor { (this as OneButton).isPlus }
                tapHard(at(R.id.button))
                rest(60)
            }
        },
        2 to {
            rest(500)
            var turn = 0
            while (!isOver) tapHard(at(if (turn++ % 2 == 0) R.id.left else R.id.right))
        },
        19 to {
            rest(1_500)
            while (!isOver) {
                rest(250)
                react()
                tapHard(at(R.id.number))
            }
        },
        // Towards the skittle
        4 to {
            val lane = this as RollingBall
            rest(1_500)
            while (!isOver) {
                waitFor { lane.isReady }
                if (!isOver) swipeTo(-onScreen { lane.side })
                rest(60)
            }
        },
        // The place where the note is right, as it goes
        8 to {
            val horn = this as SliderStop
            rest(1_600)
            val down = SystemClock.uptimeMillis()
            send(MotionEvent.ACTION_DOWN, down, onSlide(0f))
            while (!isOver) {
                send(MotionEvent.ACTION_MOVE, down, onSlide(onScreen { horn.peak }))
                rest(if (reacts) 120 else 16)
            }
            send(MotionEvent.ACTION_UP, down, onSlide(0.6f))
        },
        // Followed from ledge to ledge
        9 to {
            rest(1_500)
            while (!isOver) {
                rest(200)
                react()
                tapHard(at(R.id.button))
            }
        },
        // Held, and followed on the ice
        12 to {
            val button = this as HoldButton
            rest(1_500)
            val down = SystemClock.uptimeMillis()
            send(MotionEvent.ACTION_DOWN, down, on(0f, 108f))
            while (!isOver) {
                send(MotionEvent.ACTION_MOVE, down, near(on(onScreen { button.x }, 108f)))
                rest(if (reacts) 150 else 16)
            }
            send(MotionEvent.ACTION_UP, down, on(0f, 108f))
        },
        // A digit at a time, as long as it gets warmer
        13 to {
            val lock = this as Padlock
            rest(1_500)
            for (id in listOf(R.id.digit1, R.id.digit2, R.id.digit3, R.id.digit4)) {
                var best = filled() to 0
                var turn = 0
                while (turn < 9 && !isOver) {
                    tapHard(at(id))
                    turn++
                    waitFor { !lock.isThinking }
                    val now = if (isOver) break else filled()
                    if (now > best.first) best = now to turn else if (turn > best.second + 1 && best.second > 0) break
                }
                repeat((best.second - turn + 10) % 10) { tapHard(at(id)); rest(60) }
                waitFor { !lock.isThinking }
            }
        },
        // One end, then the other
        91 to {
            rest(1_500)
            for (side in listOf(1f, -1f)) {
                react()
                if (!isOver) pullEnd(side)
                rest(500)
            }
            rest(1_000)
        },
        // Night, until the owl is out, then day
        6 to {
            val owl = this as InTheDark
            fun lit(light: Float, seconds: Int, isEnough: () -> Boolean) {
                val end = SystemClock.uptimeMillis() + seconds * 1_000
                while (!isOver && !onScreen(isEnough) && SystemClock.uptimeMillis() < end) { feel(0f, light, 0f, Sensor.TYPE_LIGHT); rest(40) }
            }
            lit(300f, 2) { false }
            lit(0f, 15) { owl.isOut }
            react()
            lit(300f, 5) { false }
        },
        // As it gets there, which is seen coming
        10 to {
            val table = this as PingPong
            rest(1_500)
            swipeTo(1f)
            var turn = -1f
            while (!isOver) {
                waitFor { table.way in 0.45f..0.62f }
                if (!reacts) waitFor { table.isThere }
                if (!isOver) swipeTo(turn)
                turn = -turn
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        1 to { repeat(5) { if (!isOver) press(at(R.id.button)) } },
        2 to { repeat(4) { if (!isOver) { press(at(R.id.left)); press(at(R.id.right)) } } },
        4 to { repeat(8) { if (!isOver) swipeTo(1f); rest(200) } },
        12 to { hold(at(R.id.button)) { isOver || filled() >= 40 } },
        13 to {
            for (id in listOf(R.id.digit1, R.id.digit2, R.id.digit3)) {
                val best = (0..9).map { turned -> if (turned > 0 && !isOver) press(at(id)); if (isOver) 0 else filled() }
                repeat(best.indexOf(best.max()) + 1) { if (!isOver) press(at(id)) }
            }
        },
        91 to { pullEnd(1f); rest(1_000) },
        6 to { for (light in listOf(300f, 0f)) repeat(40) { if (!isOver) feel(0f, light, 0f, Sensor.TYPE_LIGHT); rest(40) } },
        8 to {
            val down = SystemClock.uptimeMillis()
            send(MotionEvent.ACTION_DOWN, down, onSlide(0f))
            for (step in 1..10) send(MotionEvent.ACTION_MOVE, down, onSlide(0.062f * step))
            send(MotionEvent.ACTION_UP, down, onSlide(0.62f))
        },
        10 to { repeat(8) { if (!isOver) swipeTo(if (it % 2 == 0) 1f else -1f) } }
    )

    override val oldStillWins = mapOf(19 to "that way is to press the number, wherever it is: what is harder is to tell it from the others", 9 to "that way is told where the button is: what is harder is to follow one that does not wait")

    /** Whether the hand that plays is of flesh. */
    private val reacts get() = near(0f to 0f) != (0f to 0f)

    /** A short swipe in the middle of the screen, that way. */
    private fun Activity.swipeTo(way: Float) {
        val (x, y) = onScreen { findViewById<View>(R.id.level).let { it.width / 2f to it.height * 0.75f } }
        val far = 110 * resources.displayMetrics.density * way
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, x - far / 2 to y)
        for (step in 1..3) send(MotionEvent.ACTION_MOVE, down, x - far / 2 + far * step / 3 to y)
        send(MotionEvent.ACTION_UP, down, x + far / 2 to y)
    }

    private fun Activity.pullEnd(side: Float) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, near(on(side * 205, 152f)))
        for (step in 1..6) send(MotionEvent.ACTION_MOVE, down, on(side * (205 + step * 14), 152f + step * 5))
        send(MotionEvent.ACTION_UP, down, on(side * 289, 182f))
    }

    private fun Activity.onSlide(share: Float): Pair<Float, Float> = onScreen {
        val slider = findViewById<SeekBar>(R.id.slider)
        val place = IntArray(2).also(slider::getLocationOnScreen)
        place[0] + slider.paddingLeft + (slider.width - slider.paddingLeft - slider.paddingRight) * share to place[1] + slider.height / 2f
    }
}
