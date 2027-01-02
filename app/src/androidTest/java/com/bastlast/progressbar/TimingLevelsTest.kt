package com.bastlast.progressbar

import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.BehindTheWall
import com.bastlast.progressbar.levels.Melody
import com.bastlast.progressbar.levels.ShutEye
import com.bastlast.progressbar.levels.id
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The levels won by moving at the right moment, and what comes too soon or too late. */
@RunWith(AndroidJUnit4::class)
class TimingLevelsTest : LevelPlayer() {
    /** The rhythm, joined at any of its three beats. */
    @Test fun rhythm() = rhythm("RLL")

    @Test fun rhythm_fromTheLeft() = rhythm("LLR")

    @Test fun rhythm_fromTheMiddle() = rhythm("LRL")

    private fun rhythm(beats: String) {
        val before = Achievements.steps(context, Achievement.MISTAKES)
        play(15) { repeat(12) { if (!isFinishing) beat(beats[it % 3]) } }
        assertEquals("no mistake", before, Achievements.steps(context, Achievement.MISTAKES))
    }

    private fun Activity.beat(key: Char) = tap(at(if (key == 'R') R.id.right else R.id.left))

    /** Each ends with its first wrong press: it empties the bar, and is felt and counted as one mistake. */
    @Test fun rhythm_outOfRhythm() {
        open(15).run {
            for (wrong in listOf("RR", "LLL", "RLR", "LRR", "RLLL", "LLRLR")) {
                val before = Achievements.steps(context, Achievement.MISTAKES)
                wrong.dropLast(1).forEach { beat(it) }
                assertEquals(wrong, (wrong.length - 1) * 9, filled())
                beat(wrong.last())
                assertEquals(wrong, 0, filled())
                assertEquals(wrong, before + 1, Achievements.steps(context, Achievement.MISTAKES))
            }
            assertFalse(hasWon(15))
        }
    }

    /** A note can be missed on a slow machine: as a player would, it is then played again after a mistake. */
    @Test fun melody() = play(26) {
        val squares = listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4)
        fun lit() = onScreen { squares.indexOfFirst { findViewById<View>(it).alpha == 1f } }
        // Each lights up for 350 ms, in the dark for 250 between two: looked at often enough for none to be missed
        fun see(isLit: Boolean): Int? {
            val limit = SystemClock.uptimeMillis() + 3_000
            while (SystemClock.uptimeMillis() < limit) {
                val now = lit()
                if (now >= 0 == isLit) return now
                rest(5)
            }
            return null
        }
        fun listen(length: Int): List<Int> {
            val heard = mutableListOf<Int>()
            while (heard.size < length) {
                heard += see(isLit = true) ?: break
                see(isLit = false)
            }
            return heard
        }
        val limit = SystemClock.uptimeMillis() + 90_000
        var guess = 0
        while (!hasWon(26) && SystemClock.uptimeMillis() < limit) {
            val length = 3 + filled() / 34
            val heard = listen(length)
            waitUntil { onScreen { (this as Melody).listening } }
            if (heard.size == length) heard.forEach { tap(at(squares[it])) } else tap(at(squares[guess++ % 4]))
            rest(400)
        }
    }

    @Test fun minuteStrike() = play(32) {
        waitForSecond(20)
        tap(at(R.id.button))
        assertTrue(!hasWon(32))
        // Too early by little, he sees stars, but the minute is not lost
        waitForSecond(57)
        tap(at(R.id.button))
        assertTrue(waitUntil(5) { onScreen { findViewById<View>(R.id.button).alpha } < 1 })
        assertTrue(waitUntil(5) { onScreen { findViewById<View>(R.id.button).alpha } == 1f })
        tap(at(R.id.button))
    }

    private fun waitForSecond(second: Long) {
        while (System.currentTimeMillis() / 1_000 % 60 != second) {
            rest(20)
        }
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
            drag(start + way * length to 0f, start + (way + 0.14f).coerceAtMost(1f) * length to 0f, steps = 2, pace = 1, settle = 0)
        }
    }

    @Test fun shutEye_neverStopping() = mistake(72, highest = 67) {
        val start = 16 - reach
        repeat(3) { drag(start to 0f, reach to 0f, steps = 50, pace = 50) }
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

    private fun BehindTheWall.pressAt(way: Float) {
        while (onScreen { this.way } < way) rest(5)
        press(at(R.id.button))
    }

    @Test fun behindTheWall() = winInItsTime(92) { (this as BehindTheWall).pressAt(0.96f) }

    @Test fun behindTheWall_tooSoonThenRight() = winInItsTime(92) {
        (this as BehindTheWall).pressAt(0.7f)
        live(800)
        assertFalse(hasWon(92))
        while (onScreen { way } > 0.5f) rest(20)
        pressAt(0.9f)
    }

    @Test fun behindTheWall_neverInTime() = mistakeInItsTime(92) {
        (this as BehindTheWall).pressAt(0.5f)
        live(1_700)
        pressAt(1.16f)
        repeat(4) { press(at(R.id.button)) }
    }
}
