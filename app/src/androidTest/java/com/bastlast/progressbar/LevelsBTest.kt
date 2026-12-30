package com.bastlast.progressbar

import android.app.Activity
import android.hardware.camera2.CameraManager
import android.os.SystemClock
import android.view.MotionEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.Flashlight
import com.bastlast.progressbar.levels.MouseArrow
import com.bastlast.progressbar.levels.PondReflection
import com.bastlast.progressbar.levels.ShutEye
import com.bastlast.progressbar.levels.SleepingCat
import kotlin.math.hypot
import kotlin.math.min
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Plays the drawn levels of ids 60 to 97 with real touches, and checks that the likely mistake does not win.
 * Places are given from the middle of the bar, in the units of the drawings. 61 and 69 are played by
 * scripts/play-sensors-b.sh.
 */
@RunWith(AndroidJUnit4::class)
class LevelsBTest : Player() {
    private fun Activity.on(x: Float, y: Float): Pair<Float, Float> {
        val (middleX, middleY) = middle()
        return middleX + x * unit to middleY + y * unit
    }

    /** The bar moves in some levels: its first place is that of the layout. */
    private fun Activity.middle(): Pair<Float, Float> = at(R.id.bar).let { (x, y) -> x - onScreen { bar.translationX } to y - onScreen { bar.translationY } }

    private val Activity.bar get() = findViewById<android.view.View>(R.id.bar)
    private val Activity.unit get() = bar.rootView.let { min(it.width / 840f, it.height / 400f) }
    private val Activity.reach get() = bar.width / 2f / unit

    /** Without waiting for the screen to be still, as [tap] does: these levels never are. */
    private fun press(place: Pair<Float, Float>) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        send(MotionEvent.ACTION_UP, down, place)
        rest(50)
    }

    /** Goes through every place without lifting the finger, at this pace. */
    private fun Activity.drag(vararg places: Pair<Float, Float>, pace: Long = 10, steps: Int = 6) {
        val points = places.map { on(it.first, it.second) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, points.first())
        points.zipWithNext { from, to ->
            for (step in 1..steps) {
                send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / steps to from.second + (to.second - from.second) * step / steps)
                rest(pace)
            }
        }
        send(MotionEvent.ACTION_UP, down, points.last())
        rest(50)
    }

    private fun mistake(id: Int, highest: Int = 0, moves: Activity.() -> Unit) = open(id).run {
        moves()
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(id))
    }

    /** A flick at this speed, in units per second, however slow the phone is. */
    private fun Activity.flick(right: Float, up: Float) {
        val home = -reach * 0.64f
        val down = SystemClock.uptimeMillis()
        fun place(milliseconds: Long) = on(home + right * milliseconds / 1000, -27f - up * milliseconds / 1000)
        send(MotionEvent.ACTION_DOWN, down, down, place(0))
        for (time in 10L..100L step 10) {
            rest((down + time - SystemClock.uptimeMillis()).coerceAtLeast(0))
            send(MotionEvent.ACTION_MOVE, down, down + time, place(time))
        }
        send(MotionEvent.ACTION_UP, down, down + 101, place(101))
        rest(2_000)
    }

    @Test fun zeroBasket() = play(60) {
        // As a player does, a little stronger or weaker until it goes in; a miss widens the basket
        val strengths = listOf(1f, 1f, 1f, 0.95f, 1.05f, 0.9f, 1.1f)
        val limit = SystemClock.uptimeMillis() + 90_000
        var throws = 0
        while (!hasWon(60) && SystemClock.uptimeMillis() < limit) {
            val strength = strengths[throws++ % strengths.size]
            flick(500f * strength, 380f * strength)
        }
    }

    @Test fun zeroBasket_tappingTheZero() = mistake(60) { repeat(4) { press(at(R.id.number)); press(on(30f, -85f)) } }

    @Test fun pondReflection() = play(62) { PondReflection.SPOTS.forEach { (x, y) -> press(on(x, y)); rest(700) } }

    @Test fun pondReflection_pressingTheReflection() = mistake(62) { repeat(4) { PondReflection.SPOTS.forEach { (x, y) -> press(on(x, -y)) } } }

    @Test fun sticker() = play(63) {
        val corner = corner()
        drag(corner, -120f to 20f, -260f to -60f)
    }

    private fun Activity.corner() = reach - 20 to (resources.displayMetrics.heightPixels - middle().second - 62 * resources.displayMetrics.density) / unit

    @Test fun sticker_pressingThePrintedButton() = mistake(63, highest = 100) {
        // Under the sheet, the bar is full from the start
        repeat(5) { press(on(0f, 88f)) }
        rest(1_500)
        // Let go too soon, the sheet sticks again
        drag(corner(), 200f to 60f)
        rest(600)
    }

    private fun MouseArrow.pointAt() {
        val place = onScreen { floatArrayOf(arrow.x, arrow.y, key.first, key.second) }
        val x = (place[2] - place[0]) / 1.25f
        val y = (place[3] - place[1]) / 1.25f
        drag(-x / 2 to 60 - y / 2, x / 2 to 60 + y / 2)
    }

    @Test fun mouseArrow() = play(65) {
        repeat(3) {
            (this as MouseArrow).pointAt()
            press(on(-250f, 20f))
            rest(400)
        }
    }

    @Test fun mouseArrow_pressingTheButton() = mistake(65) { repeat(5) { onScreen { (this as MouseArrow).key }.let { (x, y) -> press(on(x, y)) } } }

    /** Another app holds the camera, or the battery is low: the level gives way, without costing anything. */
    @Test fun flashlight_withoutLamp() {
        val level = open(69) as Flashlight
        onScreen { context.getSystemService(CameraManager::class.java).cameraIdList.forEach(level.lamps::onTorchModeUnavailable) }
        rest(2_000)
        assertFalse(level.isFinishing)
        val limit = SystemClock.uptimeMillis() + 15_000
        while (!level.isFinishing && SystemClock.uptimeMillis() < limit) rest(100)
        assertEquals(Payment.FREE, Progress.skipped(context)[69])
        assertFalse(hasWon(69))
    }

    private fun Activity.digits(): List<Pair<Float, Float>> = at(R.id.number).let { (x, y) ->
        val side = onScreen { findViewById<android.view.View>(R.id.number).width / 4f }
        listOf(x - side to y, x + side to y)
    }

    /** From a digit to the bar, on its empty end. */
    private fun Activity.pour(digit: Int) {
        swipe(digits()[digit], on(reach * 0.8f, 0f))
        rest(700)
    }

    @Test fun swappedDigits() = play(71) {
        assertEquals("as full as the number says", 59, filled())
        val (left, right) = digits()
        swipe(left, right)
        rest(500)
        assertEquals(95, filled())
        pour(1)
    }

    @Test fun swappedDigits_touchingEach() = play(71) {
        digits().forEach { press(it) }
        rest(500)
        assertEquals(95, filled())
        // There and back, then the wrong digit
        digits().forEach { press(it) }
        rest(500)
        assertEquals(59, filled())
        swipe(digits()[1], digits()[0])
        rest(500)
        pour(0)
        assertEquals("the 9 is too much", 95, filled())
        pour(1)
    }

    @Test fun swappedDigits_pouringTooSoon() = mistake(71, highest = 59) {
        pour(0)
        pour(1)
        repeat(6) { press(digits()[1]) }
        assertEquals(59, filled())
    }

    /** Swapped, but the screen is made again: nothing is lost, and it is not won yet. */
    @Test fun swappedDigits_onlySwapping() = mistake(71, highest = 95) {
        digits().forEach { press(it) }
        onScreen { recreate() }
        rest(1_500)
        assertEquals(95, shown()!!.filled())
    }

    @Test fun shutEye() = play(72) {
        val level = this as ShutEye
        val length = 2 * (reach - 16)
        val start = 16 - reach
        val limit = SystemClock.uptimeMillis() + 90_000
        while (!hasWon(72) && !isFinishing && SystemClock.uptimeMillis() < limit) {
            if (onScreen { level.eye } != ShutEye.Eye.SHUT) {
                rest(15)
                continue
            }
            val way = onScreen { level.way }
            drag(start + way * length to 0f, start + (way + 0.14f).coerceAtMost(1f) * length to 0f, steps = 2, pace = 1)
        }
    }

    @Test fun shutEye_neverStopping() = mistake(72, highest = 67) {
        val start = 16 - reach
        repeat(3) { drag(start to 0f, reach to 0f, steps = 50, pace = 50) }
    }

    private fun Activity.pushKey() {
        drag(-200f to 45f, 130f to 45f)
        rest(700)
    }

    @Test fun usbKey() = play(81) {
        pushKey()
        press(on(-250f, 45f))
        rest(300)
        pushKey()
        press(on(-250f, 45f))
        rest(300)
        pushKey()
    }

    @Test fun usbKey_pushingHarder() = mistake(81) {
        repeat(4) { pushKey() }
        press(on(-250f, 45f))
        repeat(2) { pushKey() }
    }

    @Test fun twoZeros() = play(85) {
        drag(-285f to 112f, 60f to 78f)
        rest(500)
        assertEquals(10, filled())
        drag(285f to 112f, 120f to 78f)
    }

    @Test fun twoZeros_onTheLeft() = mistake(85, highest = 1) {
        drag(-285f to 112f, -60f to 78f)
        rest(400)
        drag(285f to 112f, -90f to 78f)
        rest(400)
    }

    @Test fun shoeLace() = play(91) { drag(205f to 152f, 280f to 180f) }

    @Test fun shoeLace_pullingTheLoops() = mistake(91) {
        repeat(3) {
            drag(-170f to 40f, -260f to 20f)
            drag(170f to 40f, 260f to 20f)
        }
    }

    @Test fun sleepingCat() = play(97) {
        val level = this as SleepingCat
        val down = SystemClock.uptimeMillis()
        val limit = down + 12_000
        var turn = 0
        send(MotionEvent.ACTION_DOWN, down, on(200f, 60f))
        while (!hasWon(97) && SystemClock.uptimeMillis() < limit) {
            // First beside it, then under the bar
            val y = if (onScreen { level.x } > 60) 190f else 60f
            send(MotionEvent.ACTION_MOVE, down, on(220f + if (turn++ % 2 == 0) 20 else -20, y))
            rest(40)
        }
        send(MotionEvent.ACTION_UP, down, on(220f, 190f))
    }

    /** A finger that only rests on it, lifted for an instant: the cat ends up on its back, and the level is still to be won. */
    @Test fun sleepingCat_strokingTheCat() = mistake(97) {
        val level = this as SleepingCat
        fun touch(milliseconds: Long) {
            val down = SystemClock.uptimeMillis()
            send(MotionEvent.ACTION_DOWN, down, on(0f, 60f))
            rest(milliseconds)
            send(MotionEvent.ACTION_UP, down, on(0f, 60f))
        }
        touch(1_000)
        rest(900)
        val before = onScreen { level.stroked }
        assertTrue("resting on it counts: $before", before > 0.5f)
        val limit = SystemClock.uptimeMillis() + 15_000
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, on(0f, 60f))
        while (onScreen { level.rolled } == null && SystemClock.uptimeMillis() < limit) rest(50)
        assertTrue("it rolls over", onScreen { level.rolled } != null)
        send(MotionEvent.ACTION_UP, down, on(0f, 60f))
        assertTrue("it has not moved", hypot(onScreen { level.x }, onScreen { level.y } - SleepingCat.ON_THE_BAR) < 1)
    }

    @Test fun sleepingCat_pushingTheCat() = mistake(97) {
        val level = this as SleepingCat
        repeat(3) {
            drag(-40f to 70f, 250f to 70f)
            drag(0f to 60f, 0f to 190f)
        }
        assertTrue("it has not moved", hypot(onScreen { level.x }, onScreen { level.y } - SleepingCat.ON_THE_BAR) < 1)
    }
}
