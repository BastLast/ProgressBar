package com.bastlast.progressbar.hard

import android.hardware.Sensor
import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.os.SystemClock
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.Hardcore
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.BubbleWrap
import com.bastlast.progressbar.levels.CameraHole
import com.bastlast.progressbar.levels.CeilingButton
import com.bastlast.progressbar.levels.GoBack
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.NumberPadlock
import com.bastlast.progressbar.levels.SliceBar
import com.bastlast.progressbar.levels.SlowSnail
import com.bastlast.progressbar.levels.TapeMeasure
import com.bastlast.progressbar.levels.WavingHand
import kotlin.math.PI
import kotlin.math.hypot
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The great redraw, lot 4: 68 46 52 39 54 43 38, and 74 21 57 33 6. See [HardPlayer], and [Hard0Test] for examples.
 *
 * Not played here, for want of what they feel: the knocks (38), the light of the room (6). Their twins on iPhone are, and scripts/play-sensors.sh plays the game itself.
 */
@RunWith(AndroidJUnit4::class)
class HardLot4Test : HardPlayer() {
    override val ways = mapOf<Int, Activity.() -> Unit>(
        // A hand on theirs while it is there
        21 to {
            val train = this as WavingHand
            for (window in 0..4) {
                waitFor { train.isAwaited }
                press(near(onScreen { train.pane(window) }.let { on(it.x, it.y) }), heldFor = 950)
                rest(100)
            }
        },
        // A slide along each row, then the one of the number
        68 to {
            react()
            slideAll()
            react()
            val hidden = onScreen { (this as BubbleWrap).hidden }
            tapHard(on(hidden.centerX(), hidden.centerY()))
        },
        46 to { rock(28_000) },
        52 to {
            react()
            val code = onScreen { (this as NumberPadlock).code }
            for ((index, id) in listOf(R.id.digit1, R.id.digit2).withIndex()) {
                val shown = onScreen { findViewById<TextView>(id).text.toString().toInt() }
                repeat((code[index].digitToInt() - shown + 10) % 10) {
                    tapHard(at(id))
                    rest(90)
                }
            }
            rest(500)
        },
        39 to {
            live(600)
            tapHard(on(50 - reach, -72f))
            rest(200)
            val (mouth, length) = 100 - reach to 2 * reach - 100
            var from = 0f
            for (mark in onScreen { (this as TapeMeasure).marks }) {
                if (isOver) break
                val to = mark + if (dice.nextBoolean()) 0.006f else -0.006f
                drag(mouth + from * length to 5f, mouth + to * length to 5f, steps = 20, pace = 15)
                from = mark
                rest(200)
                react()
            }
        },
        54 to { steer(55_000) },
        // Where it comes back, which is where it is the slowest
        43 to {
            live(1_200)
            waitFor { (this as SliceBar).content > 0.696f }
            val x = (onScreen { (this as SliceBar).content } * 2 - 1) * reach + 4
            if (!isOver) glide(x to -60f, x to 60f, during = 90)
            rest(1_000)
        },
        // Up, down again, and up
        74 to {
            for (turn in 0..2) {
                repeat(60) { if (!isOver) { if (turn % 2 == 0) feel(0f, 6.3f, -7.5f) else feel(0f, 9.8f, 0f); rest(20) } }
                react()
                val y = onScreen { (this as CeilingButton).buttonY }
                tapHard(on(-186f, y))
                rest(700)
            }
        },
        // A little at a time, between two visits of the bird
        57 to {
            live(600)
            while (!isOver) {
                waitFor { (this as SlowSnail).safeFor > 2.7f }
                val way = filled() / 100f
                if (!isOver) glide(62 - reach + way * (2 * reach - 124) to 60f, 62 - reach + (way + 0.24f) * (2 * reach - 124) to 60f, during = 2_200)
            }
        },
        33 to {
            repeat(3) {
                waitFor { !(this as GoBack).isUp }
                waitFor { (this as GoBack).isUp }
                if (!isOver) goBack()
                rest(300)
            }
        }
    )

    override val old = mapOf<Int, Activity.() -> Unit>(
        // One wave for everybody
        21 to {
            pastTheGrace()
            waitFor { (this as WavingHand).isAwaited }
            feel(0f, 8f, 0f, Sensor.TYPE_PROXIMITY)
            feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        },
        46 to { rock(7_500) },
        54 to { steer(9_000, isStraight = true) },
        // The place of the level: that is not what the number says any more
        52 to {
            for ((id, presses) in listOf(R.id.digit1 to 5, R.id.digit2 to 4)) repeat(presses) { if (!isOver) press(at(id)) }
            rest(1_800)
        },
        39 to {
            press(on(50 - reach, -72f))
            drag(100 - reach to 5f, reach + 10 to 5f)
        },
        43 to {
            val x = (0.63f * 2 - 1) * reach
            glide(x to -60f, x to 60f, during = 90)
            rest(900)
        },
        74 to {
            repeat(60) { feel(0f, 6.3f, -7.5f); rest(20) }
            press(on(-186f, onScreen { (this as CeilingButton).buttonY }))
        },
        57 to { glide(62 - reach to 60f, reach - 30 to 60f, during = 9_000) },
        33 to { repeat(3) { if (!isOver) goBack(); rest(400) } }
    )

    override val oldStillWins = mapOf(
        68 to "the hand of the tests taps nineteen bubbles in a second: that of a player has to slide"
    )

    private fun goBack() = instrumentation.uiAutomation.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK)

    /** From one side to the other, as slowly as a cradle. */
    private fun Activity.rock(milliseconds: Long) {
        val start = SystemClock.uptimeMillis()
        while (SystemClock.uptimeMillis() - start < milliseconds && !isOver) {
            val lean = sin((SystemClock.uptimeMillis() - start) / 1_000.0 * PI).toFloat() * 3.4f
            feel(lean, 4.6f, 7.9f)
            rest(15)
        }
    }

    /** The ball always leans towards the hole: by the path between those of the mole, or straight into them. */
    private fun Activity.steer(milliseconds: Long, isStraight: Boolean = false) {
        // Flat at first, whichever way this emulator stands by itself
        feel(0f, 0f, 9.81f)
        onScreen { (this as CameraHole).forget() }
        repeat(12) { feel(0f, 0f, 9.81f); rest(20) }
        // By the time of the level, which a busy machine lets go more slowly
        val limit = SystemClock.uptimeMillis() + 8 * milliseconds
        val end = (this as Level).lived + milliseconds
        while (lived < end && SystemClock.uptimeMillis() < limit && !isOver) {
            val way = onScreen { (this as CameraHole).run { if (isStraight) straight else toHole } }
            val far = hypot(way.x, way.y).coerceAtLeast(1f)
            feel(-3f * way.x / far, 3f * way.y / far, 9f)
            rest(20)
        }
    }

    private fun Activity.slideAll() {
        glide(-4.5f * BubbleWrap.PITCH to BubbleWrap.FIRST_ROW, 4.5f * BubbleWrap.PITCH to BubbleWrap.FIRST_ROW, during = 600)
        glide(4f * BubbleWrap.PITCH to BubbleWrap.SECOND_ROW, -4f * BubbleWrap.PITCH to BubbleWrap.SECOND_ROW, during = 600)
    }

    @Test fun theBubblesSwellAgain() {
        openHard(68).run {
            rest(500)
            for (x in -4..4) {
                press(on((x - 0.5f) * BubbleWrap.PITCH, BubbleWrap.FIRST_ROW))
                rest(300)
            }
            assertTrue("${filled()}", filled() < 45)
            live(3_200)
            assertEquals(0, filled())
        }
    }

    @Test fun aWrongCodeIsNoFall() {
        openHard(52).run {
            live(1_600)
            press(at(R.id.digit1))
            rest(3_000)
        }
        assertEquals(0, falls)
    }

    @Test fun theTapeWithoutItsBrake() {
        openHard(39).run {
            pastTheGrace()
            drag(100 - reach to 5f, 0f to 5f)
            rest(300)
        }
        assertEquals(1, falls)
    }

    @Test fun theBarrierIsDown() {
        openHard(33).run {
            pastTheGrace()
            waitFor { (this as GoBack).isUp }
            waitFor { !(this as GoBack).isUp }
            goBack()
            rest(400)
        }
        assertEquals(1, falls)
    }

    /** The phone is put down, or hits something: that is over at once. */
    @Test fun aJoltDoesNotWakeTheSloth() {
        openHard(46).run {
            waitUntil(30) { onScreen { (this as Level).lived } > Hardcore.GRACE_MS }
            repeat(3) { feel(0f, 22f, 9f); repeat(10) { feel(0f, 4.6f, 8.6f); rest(20) } }
        }
        assertEquals(0, falls)
    }

    @Test fun theSlothIsWoken() {
        openHard(46).run {
            // The first moments forgive, by the time of the level
            waitUntil(30) { onScreen { (this as Level).lived } > Hardcore.GRACE_MS }
            repeat(40) { if (!isOver) { feel(0f, 22f, 9f); rest(20) } }
        }
        assertEquals(1, falls)
    }
}
