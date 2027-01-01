package com.bastlast.progressbar

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.GlowInTheDark
import com.bastlast.progressbar.levels.LongBrick
import com.bastlast.progressbar.levels.MarbleHerding
import com.bastlast.progressbar.levels.MouseArrow
import com.bastlast.progressbar.levels.SleepingCat
import com.bastlast.progressbar.levels.ZipFastener
import com.bastlast.progressbar.levels.id
import java.util.Calendar
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The levels won by taking something somewhere, and the likely mistakes. */
@RunWith(AndroidJUnit4::class)
class DragLevelsTest : LevelPlayer() {
    @Test fun missingPiece() = play(37) {
        val piece = at(R.id.button)
        val bar = box(R.id.bar)
        repeat(3) { tap(piece) }
        swipe(piece, piece.first + 150 * dp to piece.second)
        assertNotWonYet(37)
        swipe(piece, bar.centre to bar.middle)
    }

    @Test fun missingPiece_withoutDragging() = play(37) {
        val piece = at(R.id.button)
        val bar = box(R.id.bar)
        tap(bar.centre to bar.middle)
        assertNotWonYet(37)
        tap(piece)
        tap(bar.centre to bar.middle)
    }

    @Test fun seesaw() = play(44) {
        rest(400)
        val bar = box(R.id.bar)
        val (x, y) = at(R.id.number)
        swipe(bar.right - 60 * dp to bar.middle, bar.right - 60 * dp to bar.middle + 60 * dp)
        assertNotWonYet(44)
        swipe(x to y, bar.centre to y)
        rest(1_800)
        assertTrue("half full once level", filled() in 40..60)
        assertNotWonYet(44)
        swipe(bar.centre to y, bar.right to y)
        rest(2_500)
    }

    @Test fun umbrella() = play(53) {
        val bar = box(R.id.bar)
        val umbrella = resources.displayMetrics.widthPixels / 2f to bar.top * 0.5f
        swipe(umbrella, umbrella.first + 190 * dp to umbrella.second)
        rest(4_000)
        assertTrue("the edges get wet, no more", filled() in 5..26)
        assertNotWonYet(53)
        val moved = umbrella.first + 190 * dp to umbrella.second
        swipe(moved, moved.first to moved.second - 80 * dp)
        rest(5_000)
    }

    @Test fun wrongClock() = play(58) {
        rest(200)
        turnTo(0)
        assertNotWonYet(58)
        val now = Calendar.getInstance()
        turnTo(now[Calendar.HOUR] * 60 + now[Calendar.MINUTE])
        rest(1_300)
    }

    /** Takes the long hand, wherever it is, and turns it round as many times as it takes. */
    private fun Activity.turnTo(goal: Int) {
        val clock = clock()
        val top = onScreen { clock.top }
        val centre = onScreen { clock.x + clock.width / 2f }
        val radius = (top - 24 * dp) / 2
        fun around(minutes: Float): Pair<Float, Float> {
            val angle = minutes / 60 * 2 * PI
            return (centre + radius * 0.8f * sin(angle)).toFloat() to (18 * dp + radius - radius * 0.8f * cos(angle)).toFloat()
        }
        val (hours, minutes) = onScreen { clock.text.toString() }.split(':').map(String::toInt)
        val start = hours % 12 * 60 + minutes
        val way = (goal - start + 720 + 360) % 720 - 360
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, around(start.toFloat()))
        val steps = 60
        for (step in 1..steps) {
            send(MotionEvent.ACTION_MOVE, down, around(start + way.toFloat() * step / steps))
        }
        send(MotionEvent.ACTION_UP, down, around(start + way.toFloat()))
    }

    private fun Activity.clock() = onScreen {
        val level = findViewById<android.view.ViewGroup>(R.id.level)
        (0 until level.childCount).map(level::getChildAt).filterIsInstance<TextView>().first { ':' in it.text }
    }

    @Test fun sticker() = play(63) {
        val corner = corner()
        drag(corner, -120f to 20f, -260f to -60f)
    }

    private fun Activity.corner() = reach - 20 to (resources.displayMetrics.heightPixels - on(0f, 0f).second - 62 * resources.displayMetrics.density) / unit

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
        rest(1_200)
        assertEquals("1,00 is 1", 1, filled())
        press(on(-17f, 78f))
        rest(600)
    }

    @Test fun twoZeros_leavingTheComma() = mistake(85, highest = 1) {
        drag(-285f to 112f, 60f to 78f)
        rest(500)
        drag(285f to 112f, 120f to 78f)
        rest(1_200)
        // The zeros hold
        drag(100f to 78f, 100f to 150f)
        rest(400)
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

    /** The light goes out in the middle of its turn: it ends it all the same, rather than stay as flat as paper. */
    @Test fun sleepingCat_leftHalfwayRound() = mistake(97) {
        val level = this as SleepingCat
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, on(-200f, 60f))
        var turn = 0
        while (onScreen { level.facing } > 0.6f && SystemClock.uptimeMillis() < down + 6_000) {
            send(MotionEvent.ACTION_MOVE, down, on(-220f + if (turn++ % 2 == 0) 20 else -20, 60f))
            rest(16)
        }
        send(MotionEvent.ACTION_UP, down, on(-220f, 60f))
        val left = onScreen { level.facing }
        assertTrue("it was halfway round: $left", abs(left) < 0.9f)
        rest(700)
        assertTrue("it has ended its turn", onScreen { level.facing } < -0.97f)
    }

    @Test fun sleepingCat_pushingTheCat() = mistake(97) {
        val level = this as SleepingCat
        repeat(3) {
            drag(-40f to 70f, 250f to 70f)
            drag(0f to 60f, 0f to 190f)
        }
        assertTrue("it has not moved", hypot(onScreen { level.x }, onScreen { level.y } - SleepingCat.ON_THE_BAR) < 1)
    }

    private fun Activity.pullTape() = glide(100 - reach to 5f, reach + 10 to 5f)

    @Test fun tapeMeasure() = play(39) {
        press(on(50 - reach, -72f))
        pullTape()
    }

    @Test fun tapeMeasure_brakingAfterwards() = play(39) {
        val tape = on(100 - reach, 5f)
        val end = on(reach + 10, 5f)
        val button = on(50 - reach, -72f)
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, tape)
        send(MotionEvent.ACTION_MOVE, down, end)
        send(MotionEvent.ACTION_UP, down, end)
        press(button)
        rest(300)
        // Braked on its way back: it is only pulled a little further
        glide(100 - reach + (2 * reach - 100) * filled() / 100f to 5f, reach + 20 to 5f)
    }

    @Test fun tapeMeasure_withoutTheBrake() = mistake(39) {
        repeat(3) {
            pullTape()
            rest(700)
        }
    }

    /** From behind each marble, on the line from the gate through it. */
    @Test fun marbleHerding() = play(59) {
        val marbles = (this as MarbleHerding).marbles
        val limit = SystemClock.uptimeMillis() + 40_000
        val gate = -reach + MarbleHerding.PEN_WIDTH
        while (!hasWon(59) && !isFinishing && SystemClock.uptimeMillis() < limit) {
            val (x, y) = onScreen { marbles.filter { !it.isHome }.minByOrNull { it.x }?.let { it.x to it.y } } ?: break
            val awayX = x - (gate - 40)
            val awayY = y - 23
            val distance = hypot(awayX, awayY)
            press(on(x + awayX / distance * 75, y + awayY / distance * 75), heldFor = 50)
        }
    }

    @Test fun marbleHerding_catchingThem() = mistake(59) {
        val marbles = (this as MarbleHerding).marbles
        repeat(6) {
            for (marble in marbles) {
                // As who reaches for a marble from the side of the pen
                val (x, y) = onScreen { marble.x to marble.y }
                press(on(x - 30, y), heldFor = 60)
            }
        }
    }

    @Test fun plaster() = play(67) {
        // A computer out of breath may send a quick gesture slowly
        repeat(4) {
            if (!hasWon(67)) glide(225f to -30f, -200f to -60f, during = 100)
            rest(700)
        }
    }

    @Test fun plaster_pullingSlowly() = mistake(67, highest = 100) {
        // The bar is full from the start, under the plaster
        repeat(3) { glide(225f to -30f, -150f to -30f, during = 1_800); rest(300) }
    }

    private val gapX = LongBrick.LEFT + (LongBrick.GAP + 0.5f) * LongBrick.SIDE

    @Test fun longBrick() = play(70) {
        press(on(0f, LongBrick.HOVER))
        rest(400)
        glide(0f to LongBrick.HOVER, gapX - 16 to LongBrick.HOVER)
        rest(1_800)
    }

    @Test fun longBrick_droppedLying() = mistake(70) {
        glide(0f to LongBrick.HOVER, 70f to LongBrick.HOVER)
        rest(1_800)
        // Then upright, beside the gap
        press(on(64f, LongBrick.HOVER))
        rest(400)
        glide(64f to LongBrick.HOVER, -60f to LongBrick.HOVER)
        rest(1_800)
    }

    @Test fun unlockedPadlock() = play(76) { glide(0f to 60f, 0f to -20f) }

    @Test fun unlockedPadlock_searchingForTheCode() = mistake(76) {
        for (digit in 0..3) repeat(digit + 6) { press(on((digit - 1.5f) * 76, 186f)) }
        // Pushed in, as to lock it, then touched without pulling
        glide(0f to 60f, 0f to 130f)
        repeat(3) { press(on(0f, 60f)) }
        rest(500)
    }

    /** Takes the slider of the zip to these places, from 0 to 1, without letting it go. */
    private fun Activity.zip(vararg places: Float) {
        val level = this as ZipFastener
        val reach = onScreen { level.scene.reach }
        val start = onScreen { level.sliderX }
        val path = (listOf(start) + places.map { (it * 2 - 1) * reach }).map { on(it, 20f) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, path[0])
        for ((from, to) in path.zipWithNext()) for (step in 1..8) {
            send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / 8 to from.second)
            rest(16)
        }
        send(MotionEvent.ACTION_UP, down, path.last())
        rest(50)
    }

    @Test fun zipFastener() = play(78) {
        val back = ZipFastener.BACK + 0.04f
        zip(0.6f, ZipFastener.THREADS[0] - back, 0.9f, ZipFastener.THREADS[1] - back, 1.05f)
    }

    @Test fun zipFastener_pulledHarder() = mistake(78, highest = 47) { repeat(4) { zip(1.1f) } }

    @Test fun infinityEight() = play(88) {
        press(on(-60f, 118f))
        drag(44f to 88f, 74f to 118f)
        rest(400)
        press(on(-60f, 118f))
    }

    @Test fun infinityEight_takenByItsMiddle() = play(88) {
        drag(44f to 118f, 130f to 118f)
        rest(400)
        press(on(44f, 118f))
    }

    @Test fun infinityEight_eightByEight() = mistake(88) {
        repeat(20) { press(on(if (it % 2 == 0) -60f else 44f, 118f)) }
        // Hardly turned, it stands up again
        drag(44f to 88f, 60f to 90f)
        rest(400)
        press(on(44f, 118f))
    }

    /** On the lamp, wherever it is by now. */
    private fun Activity.lamp() = on(onScreen { (this as GlowInTheDark).lamp }, LAMP_Y)

    private fun Activity.switch() {
        press(lamp())
        live(700)
    }

    /** Takes the lamp from an end of the bar to the other, without hurry. */
    private fun Activity.sweep() {
        for (end in listOf(-420f, 420f)) {
            drag(onScreen { (this as GlowInTheDark).lamp } to LAMP_Y, end to LAMP_Y, steps = 60)
            live(400)
        }
    }

    @Test fun glowInTheDark() = winInItsTime(94) {
        sweep()
        assertEquals("the light shows nothing", 0, filled())
        switch()
        live(1_000)
    }

    @Test fun glowInTheDark_tooLate() = winInItsTime(94) {
        sweep()
        // Left in the light, all fades but what the lamp still lights
        live(14_000)
        switch()
        assertTrue("only where the lamp is", filled() in 10..30)
        switch()
        sweep()
        val (x, y) = onScreen { (this as GlowInTheDark).lamp } to LAMP_Y
        drag(x to y, x to y + 60)
        live(1_700)
    }

    @Test fun glowInTheDark_offAtOnce() = mistakeInItsTime(94, highest = 25) {
        switch()
        live(1_500)
        assertTrue("a bit of the bar glows", filled() in 15..25)
    }

    @Test fun glowInTheDark_inTheLight() = mistakeInItsTime(94) {
        sweep()
        live(3_000)
    }

    /** Two taps on the cap of the tube. */
    private fun Activity.unscrew() = repeat(2) {
        press(on(170f, 118f))
        live(400)
    }

    @Test fun toothpaste() = winInItsTime(95) {
        drag(170f to 118f, 260f to 60f)
        live(1_000)
        drag(-285f to 118f, 145f to 118f, steps = 30)
    }

    @Test fun toothpaste_unscrewed() = winInItsTime(95) {
        unscrew()
        drag(-285f to 118f, 145f to 118f, steps = 30)
    }

    @Test fun toothpaste_withItsCap() = mistakeInItsTime(95) {
        repeat(2) {
            drag(-285f to 118f, 130f to 118f, steps = 30)
            assertEquals("nothing comes out", 0, filled())
            live(600)
            // Loose is not off
            if (it == 0) press(on(170f, 118f))
        }
    }

    @Test fun toothpaste_fromTheMiddle() = mistakeInItsTime(95, highest = 99) {
        unscrew()
        repeat(2) {
            drag(-60f to 118f, 125f to 118f)
            live(900)
        }
        drag(-285f to 118f, 60f to 118f)
        live(900)
        assertEquals("all goes back in", 0, filled())
    }

    /** The bar, the big glass and the small one, where a finger takes them. */
    private val tube = 0f to 0f

    private val big = -262f to 120f
    private val small = 262f to 150f

    @Test fun pouringGlasses() = winInItsTime(96) {
        drag(tube, big)
        live(1_500)
        assertEquals("the bar is empty", 0, filled())
        drag(small, big)
        live(1_500)
        drag(big, tube)
        live(1_700)
    }

    @Test fun pouringGlasses_touchingEach() = winInItsTime(96) {
        listOf(tube to big, small to big, big to tube).forEach { (from, to) ->
            press(on(from.first, from.second))
            press(on(to.first, to.second))
            live(1_700)
        }
    }

    @Test fun pouringGlasses_oneTooMany() {
        mistakeInItsTime(96, highest = 60) {
            drag(small, tube)
            live(3_000)
            assertEquals("as it was", 60, filled())
        }
        // Then won from there
        shown()!!.run {
            drag(tube, big)
            live(1_500)
            assertEquals(0, filled())
            drag(small, big)
            live(1_500)
            drag(big, tube)
            live(1_700)
        }
        assertWon(96)
    }

    @Test fun pouringGlasses_whatDoesNotFitStays() = mistakeInItsTime(96, highest = 60) {
        drag(tube, big)
        live(1_500)
        drag(small, big)
        live(1_500)
        // Back from the big glass, now full, to the small one, which still holds one: two of them fit
        drag(big, small)
        live(1_500)
        drag(small, tube)
        live(1_500)
        assertEquals(60, filled())
    }

    private companion object {
        /** The shade of the lamp of GlowInTheDark. */
        const val LAMP_Y = 20f
    }
}
