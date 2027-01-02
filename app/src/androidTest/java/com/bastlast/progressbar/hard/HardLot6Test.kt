package com.bastlast.progressbar.hard

import android.app.Activity
import android.hardware.Sensor
import android.os.SystemClock
import android.view.MotionEvent
import android.widget.ProgressBar
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.Hardcore
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.FakeEnding
import com.bastlast.progressbar.levels.Flashlight
import com.bastlast.progressbar.levels.FloatingPieces
import com.bastlast.progressbar.levels.PhoneCall
import com.bastlast.progressbar.levels.SecretSignals
import com.bastlast.progressbar.levels.ShutEye
import com.bastlast.progressbar.levels.SixFaces
import com.bastlast.progressbar.levels.StuckButton
import com.bastlast.progressbar.levels.WrongOnPurpose
import com.bastlast.progressbar.levels.ZeroBasket
import com.bastlast.progressbar.levels.ZipFastener
import kotlin.math.PI
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** Places 64, 70 to 81. See [HardPlayer], and [Hard0Test] for examples. */
@RunWith(AndroidJUnit4::class)
class HardLot6Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        69 to {
            // Once after each flash of the lighthouse
            val cave = this as Flashlight
            var isLit = false
            onScreen { cave.lamps.onTorchModeChanged("0", false) }
            while (!isOver) {
                waitFor { cave.isWaiting }
                isLit = !isLit
                if (!isOver) onScreen { cave.lamps.onTorchModeChanged("0", isLit) }
            }
        },
        80 to {
            // Level at first, then towards where it looks right, in small steps
            val work = this as FloatingPieces
            held(900, 0f, 5f, 8.4f)
            react()
            var (side, front) = 0.0 to Math.toDegrees(atan2(5.0, 8.4))
            while (!isOver) {
                val left = onScreen { work.left }
                side -= left.x * 0.3
                front -= left.y * 0.3
                val (x, flat) = sin(Math.toRadians(side)) to cos(Math.toRadians(side))
                repeat(3) { if (!isOver) feel((9.8 * x).toFloat(), (9.8 * flat * sin(Math.toRadians(front))).toFloat(), (9.8 * flat * cos(Math.toRadians(front))).toFloat()) }
                rest(40)
            }
        },
        35 to {
            val telegraph = this as SecretSignals
            while (!isOver) {
                waitFor { telegraph.listening }
                for (long in onScreen { telegraph.message }) if (!isOver) {
                    pulse(at(R.id.button), lasts = if (long) 400 else 60)
                    rest(60)
                }
            }
        },
        75 to {
            rest(4_600)
            while (!isOver) {
                val short = shortBar()
                react()
                tapHard(short)
                rest(700)
            }
        },
        55 to {
            while (!isOver) {
                react()
                // Full, it is over: one more would be for the next level
                if (filled() == 100) {
                    rest(50)
                    continue
                }
                tapHard(on(0f, 60f))
                rest(40)
                tapHard(on(0f, 60f))
                live(450)
            }
        },
        97 to { wriggle(90_000) },
        73 to {
            while (!isOver) {
                waitFor { (this as WrongOnPurpose).right.alpha == 1f }
                val minus = onScreen { (this as WrongOnPurpose).right.id }
                react()
                tapHard(at(minus))
            }
        },
        60 to {
            val basket = this as ZeroBasket
            while (!isOver) {
                waitFor { basket.isWaiting }
                val (from, to) = onScreen { basket.rest to basket.hoop }
                if (isOver) break
                val start = near(from)
                val goal = near(to)
                toss(start, goal)
                live(1_200)
            }
        },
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
            feel(0f, 5f, 8f)
            while (!isOver && onScreen { lived } <= Hardcore.GRACE_MS) held(50, 0f, 5f, 8f)
            waitFor { phone.isCalling }
            answer { findViewById<ProgressBar>(R.id.bar).progress >= 99 }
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
        72 to { sneak(pace = 150f) }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        69 to {
            onScreen { (this as Flashlight).lamps.run { onTorchModeChanged("0", false); onTorchModeChanged("0", true) } }
        },
        80 to {
            held(900, 0f, 5f, 8.4f)
            val left = onScreen { (this as FloatingPieces).left.let { it.x to it.y } }
            val side = Math.toRadians(-left.first.toDouble())
            val front = atan2(5.0, 8.4) - Math.toRadians(left.second.toDouble())
            held(5_000, (9.8 * sin(side)).toFloat(), (9.8 * cos(side) * sin(front)).toFloat(), (9.8 * cos(side) * cos(front)).toFloat())
        },
        55 to {
            live(1_600)
            repeat(3) {
                repeat(2) { if (!isOver) press(on(0f, 60f)) }
                rest(700)
            }
        },
        97 to { wriggle(5_000) },
        73 to { repeat(5) { if (!isOver) tap(at(onScreen { (this as WrongOnPurpose).right.id })) } },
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

    override val oldStillWins = mapOf(
        35 to "one signal more and shorter ones, which are for the hand to tell apart: a robot is told what they are",
        75 to "a robot is told which bar is short; the eye has to look for it again",
        60 to "a good throw stays one: the basket only has to be followed, and a miss costs"
    )

    @Test fun theFacesThatLetTheOthersBeRead() {
        openHard(66).run {
            held(600, 0f, 0f, 9.8f)
            onScreen { (this as SixFaces).forget() }
            for (turn in 0..3) if (turn % 2 == 0) held(2_500, 0f, 0f, 9.8f) else held(2_500, 0f, 9.8f, 0f)
            assertEquals(0, falls)
            val side = if (onScreen { (this as SixFaces).asked }?.x == 1f) -9.8f else 9.8f
            held(4_000, side, 0f, 0f)
        }
        assertEquals("on its side, which nobody asked for", 1, falls)
    }

    @Test fun nobodyIsThereBetweenTwoCalls() {
        openHard(61).run {
            val phone = this as PhoneCall
            held(800, 0f, 5f, 8f)
            waitFor { phone.isCalling }
            waitFor { !phone.isCalling }
            // By the time of the level: who picks up hardly late is forgiven
            live(1_300)
            answer { false }
        }
        assertEquals(1, falls)
    }

    /** In a tenth of a second, as the events say it even where they come late. */
    private fun Activity.toss(from: Pair<Float, Float>, goal: Pair<Float, Float>) {
        val down = SystemClock.uptimeMillis()
        fun place(time: Long) = (0.35f * time / 100).let { on(from.first + (goal.first - from.first) * it, from.second + (goal.second - from.second) * it) }
        send(MotionEvent.ACTION_DOWN, down, down, place(0))
        for (time in 10L..100L step 10) {
            rest((down + time - SystemClock.uptimeMillis()).coerceAtLeast(0))
            send(MotionEvent.ACTION_MOVE, down, down + time, place(time))
        }
        send(MotionEvent.ACTION_UP, down, down + 101, place(101))
    }

    private fun Activity.shortBar(): Pair<Float, Float> = onScreen {
        val bar = (this as FakeEnding).short
        val place = IntArray(2).also(bar::getLocationOnScreen)
        place[0] + bar.width / 2f to place[1] + bar.height / 2f
    }

    /** Away from the cat and from its bar, for so long. */
    private fun Activity.wriggle(milliseconds: Long) {
        val down = SystemClock.uptimeMillis()
        val far = near(on(230f, -60f))
        var turn = 0
        send(MotionEvent.ACTION_DOWN, down, far)
        while (!isOver && SystemClock.uptimeMillis() < down + milliseconds) {
            send(MotionEvent.ACTION_MOVE, down, far.first + (if (turn++ % 2 == 0) 24 else -24) * unit to far.second)
            rest(25)
        }
        send(MotionEvent.ACTION_UP, down, far)
    }

    /** Held at the ear, not as the emulator stands by itself, which would not be a turn: as long as there is something to hear. */
    private fun Activity.answer(isOverThere: () -> Boolean) {
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        val limit = SystemClock.uptimeMillis() + 6_000
        while (!isOver && !onScreen(isOverThere) && SystemClock.uptimeMillis() < limit) held(50, 1f, 9.6f, -1f)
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
