package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.os.SystemClock
import android.view.View
import android.widget.TextView
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.Level1
import com.bastlast.progressbar.levels.Level2
import com.bastlast.progressbar.levels.Level29
import com.bastlast.progressbar.levels.birth
import com.bastlast.progressbar.levels.isPlayableOn
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** The run against the clock, for who has finished the game. */
class SpeedrunTest : Player() {
    private val kept get() = context.getSharedPreferences("run", 0)

    @Before fun finishTheGame() {
        kept.edit().clear().commit()
        context.getSharedPreferences("end", 0).edit().putBoolean("asked_for_stars", true).commit()
        reach(null)
    }

    private fun Activity.press(id: Int) = onScreen { findViewById<View>(id).performClick() }
    private fun Activity.shows(id: Int) = onScreen { findViewById<View>(id).isShown }
    private fun Activity.reads(id: Int) = onScreen { findViewById<TextView>(id).text.toString() }

    private fun waitFor(screen: Class<out Activity>): Activity {
        val limit = SystemClock.uptimeMillis() + 10_000
        while (SystemClock.uptimeMillis() < limit) {
            rest(100)
            shown()?.takeIf { it.javaClass == screen }?.let { return it }
        }
        throw AssertionError("${screen.simpleName} is not shown, but ${shown()}")
    }

    private fun startRun(level: Class<out Level>): Activity {
        val screen = open(Intent(context, Speedrun::class.java))
        onScreen { Run.start(context) }
        kept.edit().putInt("next", level.birth).commit()
        screen.press(R.id.go_on)
        return waitFor(level)
    }

    private fun Activity.passOver() {
        onScreen { (this as Level).skip(findViewById(R.id.skip)) }
        press(R.id.yes)
    }

    @Test fun itIsOnlyThereOnceTheGameIsFinished() {
        reach(Level2::class.java)
        assertFalse(open(Intent(context, MainActivity::class.java)).shows(R.id.speedrun))
        reach(null)
        open(Intent(context, MainActivity::class.java)).run {
            assertTrue(shows(R.id.speedrun))
            press(R.id.speedrun)
        }
        waitFor(Speedrun::class.java)
    }

    @Test fun aLevelWonLeadsToTheNextAndTheClockRuns() {
        open(Intent(context, Speedrun::class.java)).press(R.id.start)
        val level = waitFor(Level1::class.java)
        assertTrue(level.shows(R.id.clock))
        rest(1_000)
        assertTrue(Run.elapsed(context) in 900..5_000)
        val limit = SystemClock.uptimeMillis() + 10_000
        while (Run.isPlaying(context, 1) && SystemClock.uptimeMillis() < limit) tap(level.at(R.id.controls))
        assertTrue(waitFor(Level2::class.java).shows(R.id.clock))
        assertEquals(0, Run.passed(context))
    }

    @Test fun passingOverALevelCostsTime() {
        startRun(Level1::class.java).passOver()
        waitFor(Level2::class.java)
        assertEquals(1, Run.passed(context))
        assertTrue(Run.elapsed(context) >= Run.PENALTY_MS)
    }

    @Test fun theClockWaitsForWhoLeaves() {
        startRun(Level2::class.java)
        rest(500)
        open(Intent(context, MainActivity::class.java))
        val time = Run.elapsed(context)
        rest(1_000)
        assertEquals(time, Run.elapsed(context))
        // The same level from the list is not part of the run
        assertFalse(open(Intent(context, Level2::class.java)).shows(R.id.clock))
        open(Intent(context, Speedrun::class.java)).run {
            assertTrue(shows(R.id.go_on))
            press(R.id.go_on)
        }
        assertTrue(waitFor(Level2::class.java).shows(R.id.clock))
    }

    @Test fun theLevelWonAsleepGoesOnWithTheRun() {
        startRun(Level29::class.java)
        shell("input keyevent KEYCODE_SLEEP")
        rest(6_500)
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
        val next = LEVELS.drop(LEVELS.indexOf(Level29::class.java) + 1).first { it.isPlayableOn(context) }
        assertTrue(waitFor(next).shows(R.id.clock))
    }

    @Test fun theLastLevelTellsTheTimeAndKeepsTheRecord() {
        assertNull(Run.record(context))
        val last = LEVELS.last { it.isPlayableOn(context) }
        startRun(last).passOver()
        val end = waitFor(Speedrun::class.java)
        rest(500)
        val record = Run.record(context)
        assertNotNull(record)
        assertEquals(Run.write(record!!), end.reads(R.id.run_title))
        assertTrue(context.getString(R.string.run_new_record) in end.reads(R.id.run_text))
        assertFalse(end.shows(R.id.go_on))
        // A slower one does not replace it
        onScreen { Run.start(context) }
        kept.edit().putInt("next", last.birth).putLong("elapsed", 3_600_000).commit()
        end.press(R.id.go_on)
        waitFor(last).passOver()
        rest(1_500)
        assertTrue(Run.write(record) in waitFor(Speedrun::class.java).reads(R.id.run_text))
        assertEquals(record, Run.record(context))
    }

    @Test fun aTimeIsWrittenAsOnAStopwatch() {
        assertEquals("0:07.0", Run.write(7_049))
        assertEquals("4:05.3", Run.write(245_300))
        assertEquals("1:04:05.3", Run.write(3_845_399))
    }
}
