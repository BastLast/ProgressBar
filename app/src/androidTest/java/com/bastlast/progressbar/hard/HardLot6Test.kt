package com.bastlast.progressbar.hard

import android.app.Activity
import android.hardware.Sensor
import android.os.SystemClock
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.PhoneCall
import com.bastlast.progressbar.levels.ShutEye
import com.bastlast.progressbar.levels.SixFaces
import com.bastlast.progressbar.levels.StuckButton
import com.bastlast.progressbar.levels.ZipFastener
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import org.junit.runner.RunWith

/** Places 64, 70 to 81. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot6Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        78 to {
            val level = this as ZipFastener
            zip(onScreen { level.threads }.flatMap { listOf(it + 0.02f, it - 0.11f) } + 1.03f)
        },
        66 to {
            val die = this as SixFaces
            while (!isOver) {
                val asked = onScreen { die.asked } ?: break
                react()
                val limit = SystemClock.uptimeMillis() + 4_000
                while (!isOver && onScreen { die.asked } == asked && SystemClock.uptimeMillis() < limit) held(60, asked.x * 9.8f, asked.y * 9.8f, asked.z * 9.8f)
            }
        },
        61 to {
            val phone = this as PhoneCall
            held(800, 0f, 5f, 8f)
            waitFor { phone.isCalling }
            answer { phone.isOver }
            react()
            // Back in front of the eyes
            feel(0f, 8f, 0f, Sensor.TYPE_PROXIMITY)
            held(600, 0f, 5f, 8f)
        },
        98 to {
            val robot = this as StuckButton
            while (!isOver) {
                rest(300)
                react()
                val turn = onScreen { robot.way } * PI.toFloat() / 180
                if (!isOver) drag(0f to 128f, 90 * sin(turn) to 128 - 90 * cos(turn), settle = 20)
                if (!onScreen { robot.up }) continue
                react()
                tapHard(on(0f, 128f))
            }
        },
        72 to { sneak(pace = 200f) }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        78 to { zip(listOf(0.6f, 0.35f, 0.9f, 0.68f, 1.05f)) },
        66 to {
            for ((x, y, z) in listOf(Triple(0f, 0f, 1f), Triple(1f, 0f, 0f), Triple(0f, 1f, 0f), Triple(-1f, 0f, 0f), Triple(0f, -1f, 0f), Triple(0f, 0f, -1f))) held(1_000, x * 9.8f, y * 9.8f, z * 9.8f)
        },
        61 to {
            held(800, 0f, 5f, 8f)
            answer { false }
        },
        98 to {
            repeat(2) {
                drag(0f to 128f, 0f to 38f)
                rest(300)
                press(on(0f, 128f))
                rest(500)
            }
        },
        72 to { sneak(pace = 420f) }
    )

    /** Held at the ear, for as long as there is something to hear, and six seconds at most. */
    private fun Activity.answer(isOverThere: () -> Boolean) {
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        val limit = SystemClock.uptimeMillis() + 6_000
        while (!isOver && !onScreen(isOverThere) && SystemClock.uptimeMillis() < limit) held(50, -9f, 1f, 3f)
    }

    /** Takes the slider there, one place after the other, without letting it go. */
    private fun Activity.zip(places: List<Float>) {
        val level = this as ZipFastener
        val down = SystemClock.uptimeMillis()
        var (x, y) = near(on(onScreen { level.sliderX }, 20f))
        send(MotionEvent.ACTION_DOWN, down, x to y)
        for (place in places) {
            val (to, _) = near(on((place * 2 - 1) * reach, 20f))
            for (step in 1..12) if (!isOver) {
                send(MotionEvent.ACTION_MOVE, down, x + (to - x) * step / 12 to y)
                rest(30)
            }
            x = to
            react()
        }
        send(MotionEvent.ACTION_UP, down, x to y)
    }

    /** Along the bar while the eye is shut, at so many units a second. */
    private fun Activity.sneak(pace: Float) {
        val level = this as ShutEye
        val down = SystemClock.uptimeMillis()
        val (from, y) = near(on(-reach + 16, 0f))
        var x = from
        send(MotionEvent.ACTION_DOWN, down, x to y)
        while (!isOver) {
            waitFor { level.eye == ShutEye.Eye.SHUT }
            var last = SystemClock.uptimeMillis()
            while (!isOver && onScreen { level.eye } == ShutEye.Eye.SHUT) {
                rest(12)
                val now = SystemClock.uptimeMillis()
                x = (x + pace * unit * (now - last) / 1_000).coerceAtMost(from + (2 * reach + 20) * unit)
                last = now
                send(MotionEvent.ACTION_MOVE, down, x to y)
            }
        }
        send(MotionEvent.ACTION_UP, down, x to y)
    }
}
