package com.bastlast.progressbar

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.birth
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.util.Calendar
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * Plays the levels 37 to 58 won by touch, after the most likely mistake of each. Those played with sensors
 * (38, 46, 50, 54) are played by scripts/play-sensors-a.sh.
 */
@RunWith(AndroidJUnit4::class)
class LevelsATest : Player() {
    private class Box(val left: Float, val top: Float, val right: Float, val bottom: Float) {
        val width = right - left
        val middle = (top + bottom) / 2
        val centre = (left + right) / 2
    }

    private fun Activity.box(id: Int) = onScreen {
        val view = findViewById<View>(id)
        Box(view.left.toFloat(), view.top.toFloat(), view.right.toFloat(), view.bottom.toFloat())
    }

    private val Activity.dp get() = resources.displayMetrics.density

    private fun Activity.assertNotWonYet(birth: Int) {
        rest(700)
        assertTrue("this mistake must not win level $birth", !hasWon(birth) && !isFinishing)
    }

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

    @Test fun leakyBar() = play(41) {
        val bar = box(R.id.bar)
        waitUntilFull(35)
        tap(bar.left + bar.width * 0.35f to bar.bottom + 90 * dp, heldFor = 1_100)
        tap(bar.left + bar.width * 0.35f to bar.middle, heldFor = 400)
        assertNotWonYet(41)
        assertEquals("it does not rise past the leak", 35, filled())
        for (hole in listOf(35, 62, 86)) {
            waitUntilFull(hole)
            hold(bar.left + bar.width * hole / 100 to bar.middle) { filled() > hole || hasWon(41) }
        }
    }

    private fun Activity.waitUntilFull(percent: Int) {
        val limit = SystemClock.uptimeMillis() + 20_000
        while (filled() < percent && SystemClock.uptimeMillis() < limit) {
            rest(30)
        }
        rest(100)
    }

    /** The panel of notifications may come down too: left open, it would hide the next levels. */
    @After fun closeThePanel() {
        shell("cmd statusbar collapse")
        rest(300)
    }

    @Test fun hiddenBar() = play(42) {
        val bar = box(R.id.bar)
        swipe(bar.centre to bar.middle, bar.centre to bar.middle + 120 * dp)
        assertNotWonYet(42)
        val width = resources.displayMetrics.widthPixels
        shell("input swipe ${width / 2} 2 ${width / 2} ${(200 * dp).toInt()} 250")
        rest(1_500)
    }

    /** Home shows the bars of the system too, but does not find them. */
    @Test fun hiddenBar_leavingIsNoAnswer() {
        open(42).run {
            shell("input keyevent KEYCODE_HOME")
            rest(1_500)
        }
        assertTrue(!hasWon(42))
    }

    @Test fun sliceBar() = play(43) {
        val bar = box(R.id.bar)
        fun slice(place: Float) = (bar.left + bar.width * place).let { swipe(it to bar.top - 40 * dp, it to bar.bottom + 40 * dp) }
        slice(0.85f)
        assertNotWonYet(43)
        slice(0.3f)
        assertNotWonYet(43)
        rest(1_200)
        slice(0.63f)
        rest(800)
    }

    @Test fun sliceBar_aTouchCutsToo() = play(43) {
        val bar = box(R.id.bar)
        tap(bar.left + bar.width * 0.62f to bar.middle)
        rest(800)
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

    @Test fun numberPadlock() {
        val code = (LEVELS.indexOfFirst { it.birth == 52 } + 1).toString()
        play(52) {
            tap(at(R.id.digit1))
            assertNotWonYet(52)
            assertEquals("the bar gives no clue", 0, filled())
            repeat(code[0].digitToInt() - 1) { tap(at(R.id.digit1)) }
            repeat(code[1].digitToInt()) { tap(at(R.id.digit2)) }
        }
    }

    /** A wrong code opens nothing and says nothing; the number only nods at the sixth stop. */
    @Test fun numberPadlock_wrongCodes() {
        val level = open(52)
        val number = level.findViewById<View>(R.id.number)
        fun nods(): Boolean {
            level.run { tap(at(R.id.digit1)) }
            val limit = SystemClock.uptimeMillis() + 2_300
            var moved = false
            while (SystemClock.uptimeMillis() < limit) {
                moved = moved || onScreen { number.translationY != 0f || number.translationX != 0f }
                rest(20)
            }
            return moved
        }
        repeat(5) { assertFalse("stop ${it + 1}", nods()) }
        assertTrue("the sixth stop", nods())
        assertEquals(0, level.filled())
        level.assertNotWonYet(52)
    }

    /** The shackle was held once: it still opens. */
    @Test fun numberPadlock_afterAWrongCode() {
        val code = (LEVELS.indexOfFirst { it.birth == 52 } + 1).toString()
        play(52) {
            tap(at(R.id.digit1))
            rest(2_200)
            repeat(code[0].digitToInt() - 1) { tap(at(R.id.digit1)) }
            repeat(code[1].digitToInt()) { tap(at(R.id.digit2)) }
        }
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
}
