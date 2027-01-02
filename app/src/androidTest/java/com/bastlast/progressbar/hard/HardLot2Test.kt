package com.bastlast.progressbar.hard

import android.app.Activity
import android.os.SystemClock
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.BothButtons
import com.bastlast.progressbar.levels.HiddenBar
import com.bastlast.progressbar.levels.LongBrick
import com.bastlast.progressbar.levels.Melody
import com.bastlast.progressbar.levels.MissingPiece
import com.bastlast.progressbar.levels.ShakePhone
import com.bastlast.progressbar.levels.StandUp
import com.bastlast.progressbar.levels.VolumeUp
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** The great redraw, lot 2. See [HardPlayer]. Brightness (16) only has a longer fuse, and is not played again here. */
@RunWith(AndroidJUnit4::class)
class HardLot2Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // Let go where the hole is, as it slides
        37 to {
            waitFor { abs((this as MissingPiece).swing) > 146 }
            val side = if (onScreen { (this as MissingPiece).swing } > 0) 1 else -1
            if (!isOver) swipe(near(at(R.id.button)), near(on(side * 138f, 0f)))
            rest(1_500)
        },
        15 to {
            val beats = listOf(R.id.right, R.id.left, R.id.left, R.id.third, R.id.third, R.id.third)
            for (beat in 0 until 24) {
                tapHard(at(beats[beat % 6]))
                rest(150)
            }
        },
        24 to { balance() },
        26 to {
            val singers = listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4)
            repeat(3) {
                waitFor { (this as Melody).listening }
                for (singer in onScreen { (this as Melody).melody }) {
                    tapHard(at(singers[singer]))
                    rest(120)
                }
            }
        },
        // There, back and there again
        45 to {
            slide(-280f, 280f, -280f, 280f)
        },
        // Carried over its place, and let go as soon as it stands
        70 to {
            repeat(2) {
                live(700)
                if (!isOver) carry()
                live(1_700)
            }
        },
        // As the number does
        18 to {
            while (!isOver) {
                waitFor { (this as ShakePhone).isTrembling }
                while (!isOver && onScreen { (this as ShakePhone).isTrembling }) {
                    feel(4f, 18f, 9f)
                    rest(30)
                    feel(0f, 4f, 9f)
                    rest(100)
                }
            }
        },
        17 to {
            repeat(7) {
                rest(400)
                react()
                if (!isOver) instrumentation.sendKeyDownUpSync(if (onScreen { (this as VolumeUp).isUp }) KeyEvent.KEYCODE_VOLUME_UP else KeyEvent.KEYCODE_VOLUME_DOWN)
            }
        },
        // One end, then the other
        11 to {
            live(900)
            stand(1, 1)
            held(1_000, 0f, 4f, 9f)
            stand(-1, 2)
        },
        20 to { waitUntil(60) { isOver } },
        // Between two gusts
        42 to {
            repeat(3) {
                waitFor { (this as HiddenBar).calmFor > 2 }
                if (!isOver) pullDown()
                rest(1_300)
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        37 to {
            val bar = box(R.id.bar)
            swipe(at(R.id.button), bar.centre to bar.middle)
            rest(1_500)
        },
        15 to { for (beat in 0 until 12) if (!isOver) press(at(if (beat % 3 == 0) R.id.right else R.id.left)) },
        26 to {
            val singers = listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4)
            repeat(3) {
                waitFor { (this as Melody).listening }
                for (singer in onScreen { (this as Melody).melody }.take(4)) if (!isOver) press(at(singers[singer]))
            }
        },
        45 to { glide(-280f to 120f, 280f to 120f, during = 250) },
        70 to {
            press(on(0f, LongBrick.HOVER))
            rest(400)
            glide(0f to LongBrick.HOVER, 64f to LongBrick.HOVER)
            rest(1_800)
        },
        18 to {
            val limit = SystemClock.uptimeMillis() + 9_000
            while (!isOver && SystemClock.uptimeMillis() < limit) {
                feel(4f, 24f, 9f)
                rest(60)
                feel(0f, 4f, 9f)
                rest(60)
            }
        },
        17 to { repeat(7) { if (!isOver) instrumentation.sendKeyDownUpSync(KeyEvent.KEYCODE_VOLUME_UP) } },
        11 to { held(3_000, -9.7f, 1f, 1f) },
        24 to { hold(9_000) { R.id.left to R.id.right } },
        // Without looking at the flags, which is in the wind more often than not: by luck, it would win
        42 to {
            pastTheGrace()
            waitFor { (this as HiddenBar).calmFor in -1.5..-0.1 }
            pullDown()
            rest(1_500)
        }
    )

    override val oldStillWins = mapOf(20 to "nothing to do but wait, longer")

    private fun Activity.stand(end: Int, rockets: Int) {
        val limit = SystemClock.uptimeMillis() + 12_000
        while (!isOver && SystemClock.uptimeMillis() < limit && onScreen { (this as StandUp).left } < rockets) held(100, -9.7f * end, 1f, 1f)
    }

    /** One finger from place to place along the keys, as fast as the keys ask for. */
    private fun Activity.slide(vararg places: Float) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, near(on(places.first(), 120f)))
        for ((from, to) in places.toList().zipWithNext()) for (step in 1..8) {
            if (!isOver) send(MotionEvent.ACTION_MOVE, down, on(from + (to - from) * step / 8, 120f))
            // At the end, until the drawing has counted the keys: a hand does not turn back faster than it is drawn
            if (step == 8 && !isOver) live(60) else rest(20)
        }
        send(MotionEvent.ACTION_UP, down, on(places.last(), 120f))
    }

    private fun Activity.carry() {
        val x = onScreen { LongBrick.LEFT + ((this as LongBrick).gap + 0.5f) * LongBrick.SIDE }
        // Lowered on the way: over its place already, it would not have moved, and not be let go of
        // By its middle, which is not the same as it lies and as it stands
        val from = onScreen { (this as LongBrick).x }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, near(on(from, LongBrick.HOVER)))
        for (step in 1..8) {
            send(MotionEvent.ACTION_MOVE, down, on(from + (x - from) * step / 8, LongBrick.HOVER + step * 3))
            rest(20)
        }
        waitFor { (this as LongBrick).isReady }
        // Taken just as it turned, it is held askew: the eye sees it, and the hand follows
        val aside = x - onScreen { (this as LongBrick).x }
        if (aside != 0f) send(MotionEvent.ACTION_MOVE, down, on(x + aside, LongBrick.HOVER + 24))
        send(MotionEvent.ACTION_UP, down, on(x + aside, LongBrick.HOVER + 24))
    }

    /** From the very edge: the system hears it, not the level. */
    private fun Activity.pullDown() {
        val middle = resources.displayMetrics.widthPixels / 2f
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, middle to 2f)
        for (step in 1..12) {
            send(MotionEvent.ACTION_MOVE, down, middle to 2 + 200 * dp * step / 12)
            rest(18)
        }
        send(MotionEvent.ACTION_UP, down, middle to 200 * dp)
        // The notifications may have come along: put away, as a player does
        rest(300)
        shell("cmd statusbar collapse")
    }

    private fun Activity.balance() {
        val level = this as BothButtons
        var ahead = 0
        hold(20_000) {
            val leaning = onScreen { level.leaning }
            if (abs(leaning) > 6 && ahead == 0) {
                react()
                ahead = if (leaning > 0) 1 else -1
            } else if (ahead != 0 && ahead * leaning < 2) {
                react()
                ahead = 0
            }
            (if (ahead == 1) null else R.id.left) to (if (ahead == -1) null else R.id.right)
        }
    }

    /** Two fingers, one for each button, as long as it is asked for. */
    private fun Activity.hold(milliseconds: Long, keys: () -> Pair<Int?, Int?>) {
        val limit = SystemClock.uptimeMillis() + milliseconds
        while (SystemClock.uptimeMillis() < limit && !isOver) {
            val (left, right) = keys()
            onScreen {
                for ((id, held) in listOf(R.id.left to left, R.id.right to right)) findViewById<View>(id).isPressed = held != null
            }
            rest(20)
        }
    }

    @Test fun besideTheHole() {
        openHard(37).run {
            pastTheGrace()
            waitFor { (this as MissingPiece).swing > 120 }
            swipe(at(R.id.button), on(-100f, 0f))
            rest(300)
        }
        assertEquals(1, falls)
    }

    @Test fun tooSlowForTheStand() {
        openHard(15).run {
            pastTheGrace()
            press(at(R.id.right))
            live(1_300)
        }
        assertEquals(1, falls)
    }

    @Test fun inTheWind() {
        openHard(42).run {
            pastTheGrace()
            waitFor { (this as HiddenBar).calmFor < 0 }
            pullDown()
            rest(600)
        }
        assertEquals(1, falls)
    }
}
