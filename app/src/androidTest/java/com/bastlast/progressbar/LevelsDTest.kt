package com.bastlast.progressbar

import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.BubbleWrap
import com.bastlast.progressbar.levels.FakeEnding
import com.bastlast.progressbar.levels.LongBrick
import com.bastlast.progressbar.levels.MarbleHerding
import kotlin.math.hypot
import kotlin.math.min
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Plays with real touches the levels born from 59 to 76 that are won by touch, and checks that the likely mistake
 * does not win. Places are given from the middle of the bar, in the units of the drawings. 66 and 74 are played by
 * scripts/play-sensors-d.sh.
 */
@RunWith(AndroidJUnit4::class)
class LevelsDTest : Player() {
    private val Activity.bar get() = findViewById<View>(R.id.bar)
    private val Activity.unit get() = bar.rootView.let { min(it.width / 840f, it.height / 400f) }
    private val Activity.reach get() = bar.width / 2f / unit

    /** The bar moves in some levels: its first place is that of the layout. */
    private fun Activity.on(x: Float, y: Float) = onScreen {
        bar.left + bar.width / 2f + x * unit to bar.top + bar.height / 2f + y * unit
    }

    /** Without waiting for the screen to be still, as [tap] does: these levels never are. */
    private fun press(place: Pair<Float, Float>, heldFor: Long = 0) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        rest(heldFor)
        send(MotionEvent.ACTION_UP, down, place)
        rest(40)
    }

    /** Goes from one place to the other in this time, however slow the phone is. */
    private fun Activity.drag(from: Pair<Float, Float>, to: Pair<Float, Float>, lasting: Long = 200) {
        val (startX, startY) = on(from.first, from.second)
        val (endX, endY) = on(to.first, to.second)
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, startX to startY)
        do {
            val way = ((SystemClock.uptimeMillis() - down) / lasting.toFloat()).coerceAtMost(1f)
            send(MotionEvent.ACTION_MOVE, down, startX + (endX - startX) * way to startY + (endY - startY) * way)
            rest(6)
        } while (way < 1)
        send(MotionEvent.ACTION_UP, down, endX to endY)
        rest(50)
    }

    private fun mistake(birth: Int, highest: Int = 0, moves: Activity.() -> Unit) = open(birth).run {
        moves()
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(birth))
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

    @Test fun videoBar() = play(64) {
        repeat(13) { if (!hasWon(64)) press(on(250f, 60f)) }
    }

    @Test fun videoBar_pullingTheBar() = mistake(64, highest = 12) {
        repeat(3) { drag(-300f to 0f, 300f to 0f) }
        // Too slow to be a double tap: it pauses, and plays again
        repeat(2) { press(on(250f, 60f)); rest(600) }
        // To the left, it goes back
        repeat(4) { press(on(-250f, 60f)) }
    }

    @Test fun videoBar_pause() {
        val level = open(64)
        level.run { press(on(0f, 106f)) }
        rest(200)
        val before = level.filled()
        rest(2_500)
        assertEquals(before, level.filled())
    }

    @Test fun plaster() = play(67) {
        // A computer out of breath may send a quick gesture slowly
        repeat(4) {
            if (!hasWon(67)) drag(225f to -30f, -200f to -60f, lasting = 100)
            rest(700)
        }
    }

    @Test fun plaster_pullingSlowly() = mistake(67, highest = 100) {
        // The bar is full from the start, under the plaster
        repeat(3) { drag(225f to -30f, -150f to -30f, lasting = 1_800); rest(300) }
    }

    @Test fun bubbleWrap() = play(68) {
        burstAll()
        assertEquals(95, filled())
        val hidden = onScreen { (this as BubbleWrap).hidden }
        press(on(hidden.centerX(), hidden.centerY()))
    }

    private fun Activity.burstAll() {
        for (index in 0 until 19) {
            val x = if (index < 10) (index - 4.5f) * BubbleWrap.PITCH else (index - 14) * BubbleWrap.PITCH
            press(on(x, if (index < 10) BubbleWrap.FIRST_ROW else BubbleWrap.SECOND_ROW))
        }
    }

    @Test fun bubbleWrap_pressingTheFlatOnes() = mistake(68, highest = 95) {
        val hidden = onScreen { (this as BubbleWrap).hidden }
        press(on(hidden.centerX(), hidden.centerY()))
        repeat(2) { burstAll() }
        press(on(-200f, -80f))
    }

    @Test fun bubbleWrap_withTwoFingers() {
        val level = open(68)
        val places = arrayOf(level.on(-0.5f * BubbleWrap.PITCH, BubbleWrap.FIRST_ROW), level.on(0.5f * BubbleWrap.PITCH, BubbleWrap.FIRST_ROW))
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, places[0])
        send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *places)
        send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *places)
        send(MotionEvent.ACTION_UP, down, places[0])
        rest(200)
        assertEquals(10, level.filled())
    }

    private val gapX = LongBrick.LEFT + (LongBrick.GAP + 0.5f) * LongBrick.SIDE

    @Test fun longBrick() = play(70) {
        press(on(0f, LongBrick.HOVER))
        rest(400)
        drag(0f to LongBrick.HOVER, gapX - 16 to LongBrick.HOVER)
        rest(1_800)
    }

    @Test fun longBrick_droppedLying() = mistake(70) {
        drag(0f to LongBrick.HOVER, 70f to LongBrick.HOVER)
        rest(1_800)
        // Then upright, beside the gap
        press(on(64f, LongBrick.HOVER))
        rest(400)
        drag(64f to LongBrick.HOVER, -60f to LongBrick.HOVER)
        rest(1_800)
    }

    @Test fun wrongOnPurpose() = play(73) { repeat(7) { if (!hasWon(73)) tap(at(R.id.left)) } }

    @Test fun wrongOnPurpose_inTurn() = mistake(73, highest = 1) {
        repeat(3) { tap(at(R.id.left)); tap(at(R.id.right)) }
    }

    private fun Activity.shortBar(): Pair<Float, Float> = onScreen {
        val bar = (this as FakeEnding).short
        val place = IntArray(2).also(bar::getLocationOnScreen)
        place[0] + bar.width / 2f to place[1] + bar.height / 2f
    }

    @Test fun fakeEnding() = play(75) {
        rest(4_500)
        press(shortBar())
        rest(900)
    }

    @Test fun fakeEnding_playingAgain() = mistake(75) {
        rest(1_000)
        val dp = resources.displayMetrics.density
        val (x, y) = shortBar()
        press(x + 90 * dp to y)
        val again = onScreen {
            val credits = findViewById<View>(R.id.level75_bars).parent as ViewGroup
            val button = credits.getChildAt(credits.childCount - 1)
            val place = IntArray(2).also(button::getLocationOnScreen)
            place[0] + button.width / 2f to place[1] + button.height / 2f
        }
        press(again)
        rest(4_500)
        assertEquals("it is still there", this, shown())
        rest(6_000)
        assertTrue("a clue comes sooner than elsewhere", onScreen { findViewById<View>(R.id.help).isShown })
        assertEquals("71", onScreen { findViewById<TextView>(R.id.number).text.toString() })
    }

    @Test fun fakeEnding_canBeLeft() {
        val level = open(75)
        instrumentation.uiAutomation.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK)
        val limit = SystemClock.uptimeMillis() + 5_000
        while (!level.isFinishing && shown() === level && SystemClock.uptimeMillis() < limit) rest(50)
        assertTrue(level.isFinishing || shown() !== level)
        assertFalse(hasWon(75))
    }

    @Test fun unlockedPadlock() = play(76) { drag(0f to 60f, 0f to -20f) }

    @Test fun unlockedPadlock_searchingForTheCode() = mistake(76) {
        for (digit in 0..3) repeat(digit + 6) { press(on((digit - 1.5f) * 76, 186f)) }
        // Pushed in, as to lock it, then touched without pulling
        drag(0f to 60f, 0f to 130f)
        repeat(3) { press(on(0f, 60f)) }
        rest(500)
    }

    /** The window is kept while the screen is made again: another path than a first opening. */
    @Test fun eachCanBeMadeAgain() {
        for (birth in listOf(59, 64, 66, 67, 68, 70, 73, 74, 75, 76)) {
            val level = open(birth)
            onScreen { level.recreate() }
            rest(600)
            assertEquals("level $birth is made again", level.javaClass, shown()?.javaClass)
        }
    }
}
