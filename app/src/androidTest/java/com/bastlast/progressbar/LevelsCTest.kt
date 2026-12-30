package com.bastlast.progressbar

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.EditText
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.Level
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import kotlin.math.min

/**
 * Plays ten of the levels born from 39 to 57 with real touches, and checks that the likely mistake does not win.
 * Places are given from the middle of the bar, in the units of the drawings.
 */
@RunWith(AndroidJUnit4::class)
class LevelsCTest : Player() {
    private val Activity.bar get() = findViewById<View>(R.id.bar)
    private val Activity.unit get() = bar.rootView.let { min(it.width / 840f, it.height / 400f) }
    private val Activity.reach get() = bar.width / 2f / unit

    /** The bar moves in some levels: its first place is that of the layout. */
    private fun Activity.on(x: Float, y: Float): Pair<Float, Float> {
        val (middleX, middleY) = at(R.id.bar)
        return middleX - onScreen { bar.translationX } + x * unit to middleY - onScreen { bar.translationY } + y * unit
    }

    /** Without waiting for the screen to be still, as [tap] does: these levels never are. */
    private fun press(place: Pair<Float, Float>) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        send(MotionEvent.ACTION_UP, down, place)
        rest(50)
    }

    /** Goes from place to place without lifting the finger, at the same pace however slow the phone is. */
    private fun Activity.drag(vararg places: Pair<Float, Float>, during: Long = 200) {
        val points = places.map { on(it.first, it.second) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, points.first())
        points.zipWithNext { from, to ->
            val start = SystemClock.uptimeMillis()
            var way = 0f
            while (way < 1) {
                way = ((SystemClock.uptimeMillis() - start) / during.toFloat()).coerceAtMost(1f)
                send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * way to from.second + (to.second - from.second) * way)
                rest(8)
            }
        }
        send(MotionEvent.ACTION_UP, down, points.last())
        rest(50)
    }

    private fun mistake(birth: Int, highest: Int = 0, moves: Activity.() -> Unit) = open(birth).run {
        moves()
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(birth))
    }

    private fun Activity.pullTape() = drag(100 - reach to 5f, reach + 10 to 5f)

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
        drag(100 - reach + (2 * reach - 100) * filled() / 100f to 5f, reach + 20 to 5f)
    }

    @Test fun tapeMeasure_withoutTheBrake() = mistake(39) {
        repeat(3) {
            pullTape()
            rest(700)
        }
    }

    @Test fun otherQueue() = play(40) { repeat(6) { press(on(reach - 46, 112f)) } }

    @Test fun otherQueue_pushingItsOwn() = mistake(40) {
        repeat(9) { press(on(reach - 46, 0f)) }
        rest(500)
    }

    @Test fun pianoKeys() = play(45) { drag(-280f to 120f, 280f to 120f, during = 250) }

    @Test fun pianoKeys_tapping() = mistake(45, highest = 86) {
        repeat(3) { for (key in -3..3) { press(on(key * 84f, 120f)); rest(70) } }
        rest(900)
        assertEquals(0, filled())
    }

    private fun Activity.touchPiece(piece: Int) {
        press(on((piece - 2) * 2 * reach / 5, 34f))
        rest(250)
    }

    @Test fun linkedPieces() = play(47) { listOf(0, 2, 3).forEach { touchPiece(it) } }

    /** The second clue makes a piece beat: read, it does not get in the way. */
    @Test fun linkedPieces_afterTheClues() = play(47) {
        repeat(2) { onScreen { (this as Level).help(findViewById(R.id.help)); findViewById<View>(R.id.yes).performClick() } }
        rest(500)
        listOf(3, 0, 2).forEach { touchPiece(it) }
    }

    @Test fun linkedPieces_touchingTheEmptyOnes() = mistake(47, highest = 99) {
        repeat(4) {
            touchPiece(0)
            touchPiece(4)
        }
    }

    /** From one end of the bar to the other, at that height. */
    private fun Activity.scratch(vararg heights: Float) = heights.forEach { drag(10 - reach to it, reach - 10 to it, during = 500) }

    @Test fun scratchCoat() = play(48) { scratch(-135f, -108f, -81f, -54f, -30f) }

    @Test fun scratchCoat_onceAllTheRestIsScratched() = play(48) {
        scratch(0f, 30f, 60f, 90f, 120f, 150f, 180f)
        // What fell beside the bar is no loss for it
        scratch(-30f, -54f, -81f, -108f, -135f)
    }

    @Test fun scratchCoat_scratchingTheBarAndUnderIt() = mistake(48, highest = 3) {
        scratch(0f, 30f, 60f, 90f, 120f, 150f, 180f)
        rest(1500)
    }

    @Test fun scratchCoat_aSingleStroke() = mistake(48, highest = 50) {
        scratch(-100f)
        waitUntil(5) { filled() > 20 }
        rest(1500)
        val once = filled()
        assertTrue("filled $once", once > 20)
        // Nothing is left to fall from there
        scratch(-100f)
        rest(1500)
        assertEquals(once.toFloat(), filled().toFloat(), 2f)
    }

    private fun Activity.write(text: String) {
        onScreen { findViewById<EditText>(R.id.secret) }.let { field -> onScreen { field.setText("") } }
        instrumentation.sendStringSync(text)
        rest(300)
    }

    @Test fun passwordStrength() = play(49) {
        rest(800)
        write("tigre-1984-bleu")
    }

    @Test fun passwordStrength_aLongSentence() = play(49) {
        rest(800)
        write("the quick brown fox jumps")
    }

    @Test fun passwordStrength_weakPasswords() = mistake(49, highest = 49) {
        rest(800)
        for (weak in listOf("123456", "aaaaaaaaaaaaaaaaaaaaaaaa", "password")) {
            write(weak)
            assertTrue("$weak ${filled()}", filled() in 1..64)
        }
        write("123456")
        // Painted again, it has forgotten everything
        onScreen { recreate() }
        rest(1_500)
        val again = shown()!!
        assertEquals("", onScreen { again.findViewById<EditText>(R.id.secret).text.toString() })
    }

    @Test fun drawBar() = play(51) { drag(12 - reach to 0f, 0f to 40f, reach - 12 to 5f, during = 400) }

    @Test fun drawBar_fromTheOtherEnd() = play(51) { drag(reach - 12 to 0f, 12 - reach to 0f, during = 400) }

    @Test fun drawBar_liftingTheFinger() = mistake(51) {
        press(on(12 - reach, 0f))
        press(on(reach - 12, 0f))
        drag(12 - reach to 0f, reach * 0.8f to 0f, during = 400)
        drag(reach * 0.8f to 0f, reach - 12 to 0f, during = 100)
    }

    /** Two fingers, this far from the middle at the start and at the end. */
    private fun Activity.pinch(from: Float, to: Float) {
        val down = SystemClock.uptimeMillis()
        val second = MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT)
        send(MotionEvent.ACTION_DOWN, down, on(-from, 20f))
        send(second, down, on(-from, 20f), on(from, 20f))
        for (step in 1..20) {
            val away = from + (to - from) * step / 20
            send(MotionEvent.ACTION_MOVE, down, on(-away, 20f), on(away, 20f))
            rest(10)
        }
        send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, on(-to, 20f), on(to, 20f))
        send(MotionEvent.ACTION_UP, down, on(-to, 20f))
        rest(100)
    }

    @Test fun stepBack() = play(55) {
        rest(FALL_MS)
        repeat(3) { if (!hasWon(55)) pinch(240f, 70f) }
    }

    @Test fun stepBack_tappingTwice() = play(55) {
        rest(FALL_MS)
        repeat(6) { press(on(0f, 60f)) }
    }

    @Test fun stepBack_spreading() = mistake(55) {
        rest(FALL_MS)
        repeat(3) { pinch(70f, 240f) }
        press(on(0f, 60f))
        rest(1_500)
    }

    /** Keeps a finger down until this much is filled, then for a while. */
    private fun Activity.cook(until: Int, then: Long) {
        val place = on(0f, 100f)
        val down = SystemClock.uptimeMillis()
        val limit = down + 60_000
        send(MotionEvent.ACTION_DOWN, down, place)
        while (filled() < until && SystemClock.uptimeMillis() < limit) rest(20)
        rest(then)
        send(MotionEvent.ACTION_UP, down, place)
    }

    @Test fun popcorn() = play(56) { cook(until = 99, then = 500) }

    @Test fun popcorn_inTwoTimes() = play(56) {
        cook(until = 40, then = 0)
        rest(1_000)
        assertTrue("what has popped stays: ${filled()}", filled() in 40..70)
        cook(until = 99, then = 400)
    }

    @Test fun popcorn_lettingGoTooSoon() = mistake(56, highest = 80) {
        cook(until = 50, then = 0)
        rest(2_500)
    }

    @Test fun popcorn_burningIt() = mistake(56) {
        val place = on(0f, 100f)
        val down = SystemClock.uptimeMillis()
        val limit = down + 60_000
        send(MotionEvent.ACTION_DOWN, down, place)
        while (filled() < 99 && SystemClock.uptimeMillis() < limit) rest(20)
        // It burns, then the pan is empty again under the same finger
        while (filled() > 0 && SystemClock.uptimeMillis() < limit) rest(20)
        send(MotionEvent.ACTION_UP, down, place)
        rest(500)
    }

    /** On a slow emulator the snail stays behind the finger: it is taken again where it is, as a player does. */
    @Test fun slowSnail() = play(57) {
        val limit = SystemClock.uptimeMillis() + 60_000
        while (!hasWon(57) && SystemClock.uptimeMillis() < limit) {
            val way = filled() / 100f
            drag(62 - reach + way * (2 * reach - 124) to 60f, reach - 30 to 60f, during = (7_500 * (1 - way)).toLong() + 500)
        }
    }

    @Test fun slowSnail_pullingFast() = mistake(57, highest = 45) {
        repeat(4) { drag(62 - reach to 60f, reach - 30 to 60f, during = 600) }
        rest(500)
    }

    /** Painted again in the middle of the game, a level starts again and can still be won. */
    @Test fun paintedAgain() {
        for (birth in listOf(39, 40, 45, 47, 48, 51, 55, 56, 57)) {
            val level = open(birth)
            level.drag(-200f to 40f, 200f to 40f)
            onScreen { level.recreate() }
            rest(700)
            assertEquals(level.javaClass, shown()?.javaClass)
            assertFalse(hasWon(birth))
        }
    }

    private companion object {
        /** Falling into the level 55 takes longer on a slow emulator. */
        const val FALL_MS = 3_000L
    }
}
