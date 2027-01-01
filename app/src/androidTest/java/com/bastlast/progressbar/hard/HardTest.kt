package com.bastlast.progressbar.hard

import android.app.Activity
import android.content.Intent
import android.os.SystemClock
import android.view.View
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.Challenges
import com.bastlast.progressbar.Hard
import com.bastlast.progressbar.HardEnd
import com.bastlast.progressbar.HardPage
import com.bastlast.progressbar.Hardcore
import com.bastlast.progressbar.LevelChoice
import com.bastlast.progressbar.LevelPlayer
import com.bastlast.progressbar.MainActivity
import com.bastlast.progressbar.Mode
import com.bastlast.progressbar.R
import com.bastlast.progressbar.levels.FastButton
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.OneButton
import com.bastlast.progressbar.levels.RollingBall
import com.bastlast.progressbar.levels.SlowButton
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** The climb of the HARDCORE mode, its screens, and that nothing of it reaches the game itself. */
@RunWith(AndroidJUnit4::class)
class HardTest : LevelPlayer() {
    private val kept get() = context.getSharedPreferences(Hard.FILE, 0)

    @Before fun forgetTheClimb() {
        context.getSharedPreferences("achievements", 0).edit().clear().putBoolean("offered", true).commit()
        kept.edit().clear().commit()
        reach(null)
    }

    private fun Activity.press(id: Int) = onScreen { findViewById<View>(id).performClick() }
    private fun Activity.reads(id: Int) = onScreen { findViewById<TextView>(id).text.toString() }

    private fun <T : Activity> waitFor(screen: Class<T>, but: Activity? = null): T {
        val limit = SystemClock.uptimeMillis() + 15_000
        while (SystemClock.uptimeMillis() < limit) {
            rest(50)
            shown()?.takeIf { it.javaClass == screen && it !== but }?.let { return screen.cast(it)!! }
        }
        throw AssertionError("${screen.simpleName} is not shown, but ${shown()}")
    }

    private fun climb(level: Class<out Level>): Level {
        Hard.start(context)
        kept.edit().putInt("next", level.id).commit()
        return open(Hard.goOn(context)) as Level
    }

    @Test fun fromTheMenuToTheFirstLevel() {
        open(Intent(context, MainActivity::class.java)).press(R.id.challenges_card)
        waitFor(Challenges::class.java).press(R.id.card_hardcore)
        waitFor(HardPage::class.java).run {
            assertFalse(onScreen { findViewById<View>(R.id.go_on).isShown })
            press(R.id.start)
        }
        assertEquals(Mode.CLIMB, waitFor(OneButton::class.java).mode)
    }

    @Test fun aFallStartsAgainAndAWinGoesOn() {
        val first = climb(SlowButton::class.java)
        rest(1_200)
        onScreen { first.fall() }
        val second = waitFor(SlowButton::class.java, but = first)
        assertEquals(1, Hard.total(context))
        assertNotNull(onScreen { second.findViewById<View>(R.id.number).foreground })
        repeat(5) {
            waitUntil { onScreen { second.findViewById<View>(R.id.button).alpha == 1f } }
            tap(second.at(R.id.button))
            rest(60)
        }
        waitFor(RollingBall::class.java)
        assertEquals(1, Hard.total(context))
        assertTrue(Hard.elapsed(context) > 2_000)
        assertTrue(Hard.canPractise(context, SlowButton::class.java))
    }

    @Test fun leavingAfterATouchIsAFall() {
        climb(FastButton::class.java)
        rest(1_500)
        open(Intent(context, HardPage::class.java)).press(R.id.go_on)
        assertEquals("untouched, it can be left", 0, Hard.total(context))
        val level = waitFor(FastButton::class.java)
        rest(1_700)
        tap(level.at(R.id.button))
        level.sleep(1_000)
        assertTrue(waitUntil { Hard.total(context) == 1 })
        waitFor(FastButton::class.java, but = level)
        assertEquals(1, Hard.total(context))
        // The game killed in the middle of a try
        Hard.begin(context, FastButton::class.java.id)
        Hard.goOn(context)
        assertEquals(2, Hard.total(context))
    }

    @Test fun afterTenFallsTheLevelMayBeLeft() {
        Hard.start(context)
        kept.edit().putInt("next", 3).putString("falls", "3:10").commit()
        val level = open(Hard.goOn(context))
        assertTrue(waitUntil(5) { onScreen { level.findViewById<View>(R.id.skip).isShown } })
        assertFalse(onScreen { level.findViewById<View>(R.id.more).isShown })
        level.press(R.id.skip)
        level.press(R.id.yes)
        waitFor(RollingBall::class.java)
        assertEquals(10, Hard.total(context))
        assertEquals(setOf(3), Hard.passed(context))
    }

    @Test fun theEndKeepsTheBestClimb() {
        fun finish(falls: Map<Int, Int>, minutes: Int): HardEnd {
            val last = LEVELS.last { it.isPlayableOn(context) }
            Hard.start(context)
            kept.edit().putInt("next", last.id).putString("falls", falls.map { "${it.key}:${it.value}" }.joinToString(",")).putLong("elapsed", minutes * 60_000L).commit()
            Hard.win(context, last.id)
            return open(Hard.goOn(context)) as HardEnd
        }
        finish(mapOf(3 to 2, 7 to 1), 95).run {
            assertEquals("3", reads(R.id.hard_count))
            assertTrue(getString(R.string.hard_new_record) in reads(R.id.hard_text))
            assertEquals(1200, onScreen { picture() }.width)
        }
        val missing = LEVELS.count { !it.isPlayableOn(context) } * Hardcore.MISSING
        assertEquals((3L + missing) * 1_000 + 95, Hard.ranked(context))
        finish(mapOf(3 to 4), 30)
        assertEquals("fewer falls first", 3, Hard.best(context)?.first)
        finish(emptyMap(), 5).run { assertEquals(getString(R.string.hard_none), reads(R.id.hard_count)) }
        assertNull("too short to be true", Hard.ranked(context))
    }

    @Test fun theFuseOfALevelThatMayBeLeft() {
        Hard.start(context)
        kept.edit().putInt("next", 99).commit()
        Hard.keep(context, 99, 4_000, now = 1_000_000)
        assertEquals(99, Hard.left(context))
        assertEquals(14_000L, Hard.takeBurnt(context, 99, whileAway = true, now = 1_010_000))
        assertNull("only once", Hard.takeBurnt(context, 99, whileAway = true))
    }

    @Test fun practiceCountsForNothing() {
        val list = open(Mode.PRACTICE.open(context, LevelChoice::class.java))
        onScreen { (list.findViewById<View>(R.id.levels) as android.view.ViewGroup).getChildAt(2).performClick() }
        val level = waitFor(SlowButton::class.java)
        assertEquals(Mode.PRACTICE, level.mode)
        rest(1_700)
        onScreen { level.fall() }
        assertEquals(Mode.PRACTICE, waitFor(SlowButton::class.java, but = level).mode)
        assertEquals(0, Hard.total(context))
        assertNull(Hard.next(context))
        assertEquals(emptyList<Achievement>(), earned)
    }

    // The achievements

    private val earned get() = OWN.filter { Achievements.steps(context, it) == 1 }

    /** Wins the levels of the climb, out of reach of the screen. */
    private fun win(count: Int = 1) = repeat(count) { Hard.win(context, Hard.next(context)!!.id) }

    private fun fall(times: Int = 1) = repeat(times) { Hard.fall(context, Hard.next(context)!!.id) }

    private fun place() = LEVELS.indexOf(Hard.next(context)) + 1

    @Test fun theFirstFallIsRewarded() {
        assertEquals(emptyList<Achievement>(), earned)
        Hard.start(context)
        win(3)
        assertEquals(emptyList<Achievement>(), earned)
        fall()
        assertEquals(listOf(Achievement.OUCH), earned)
    }

    @Test fun tenInARowWithoutAFall() {
        Hard.start(context)
        win(9)
        fall()
        win(10)
        assertFalse("the level one fell on breaks the row", Achievement.NOT_A_SCRATCH in earned)
        Hard.passOver(context, Hard.next(context)!!.id, isMissing = false)
        win(9)
        assertFalse("so does one passed over", Achievement.NOT_A_SCRATCH in earned)
        win()
        assertTrue(Achievement.NOT_A_SCRATCH in earned)
    }

    /** Levels passed over, or that this phone cannot play, prevent nothing. */
    @Test fun higherAndHotter() {
        Hard.start(context)
        win(10)
        Hard.passOver(context, Hard.next(context)!!.id, isMissing = true)
        while (place() <= 25) {
            assertFalse(Achievement.WARMING_UP in earned)
            win()
        }
        assertTrue(Achievement.WARMING_UP in earned)
        while (place() <= 75) {
            assertFalse(Achievement.WHITE_HOT in earned)
            win()
        }
        assertTrue(Achievement.WHITE_HOT in earned)
        while (Hard.next(context) != null) {
            assertFalse(Achievement.UNBREAKABLE in earned || Achievement.MASTERSTROKE in earned)
            win()
        }
        assertTrue(Achievement.UNBREAKABLE in earned && Achievement.MASTERSTROKE in earned)
    }

    @Test fun fiftyFallsAreNoMasterstroke() {
        Hard.start(context)
        repeat(5) { fall(10); win() }
        while (Hard.next(context) != null) win()
        assertTrue(Achievement.UNBREAKABLE in earned)
        assertFalse(Achievement.MASTERSTROKE in earned)
    }

    @Test fun theTenthRound() {
        Hard.start(context)
        fall(8)
        win()
        fall(9)
        Hard.passOver(context, Hard.next(context)!!.id, isMissing = false)
        assertFalse("neither eight falls, nor a level passed over", Achievement.TENTH_ROUND in earned)
        fall(9)
        win()
        assertTrue(Achievement.TENTH_ROUND in earned)
    }

    @Test fun theLastSpark() {
        Hard.start(context)
        Hard.win(context, 1, left = 1_200)
        assertFalse(Achievement.CLOSE_CALL in earned)
        Hard.win(context, 2, left = 800)
        assertTrue(Achievement.CLOSE_CALL in earned)
    }

    /** All that the game wrote down, but for what belongs to the mode, or the reverse. */
    private fun saved(ofHard: Boolean): Map<String, String> {
        val prefs = File(context.dataDir, "shared_prefs").listFiles().orEmpty().filter { it.name.startsWith(Hard.FILE) == ofHard && it.extension == "xml" }
            .associate { file -> file.name to context.getSharedPreferences(file.nameWithoutExtension, 0).all.filterKeys { it != "earned" }.toSortedMap().toString() }.filterValues { it != "{}" && it != "{on=false}" }
        return if (ofHard) prefs else prefs + listOf("done", "skipped").associateWith { file -> runCatching { context.openFileInput(file).bufferedReader().use { it.readText() } }.getOrDefault("") }
    }

    /** One level of each way of remembering, in both modes, each with the save of the other full. */
    @Test fun nothingCrossesFromOneModeToTheOther() {
        val some = listOf(3, 29, 76, 84, 99).map { id -> LEVELS.first { it.id == id } }
        for (level in some) {
            climb(level)
            rest(300)
        }
        val base = saved(ofHard = false)
        for (level in some) {
            val screen = climb(level)
            rest(2_000)
            onScreen { screen.fall() }
            rest(900)
        }
        open(Intent(context, HardPage::class.java))
        rest(500)
        assertEquals(base, saved(ofHard = false))
        val hard = saved(ofHard = true)
        for (level in some) {
            val screen = open(Intent(context, level)) as Level
            assertFalse(screen.isHard)
            rest(1_200)
            onScreen { screen.fall() }
            assertFalse("no fall in the game itself", screen.isFallen)
        }
        open(Intent(context, MainActivity::class.java))
        rest(500)
        assertEquals(hard, saved(ofHard = true))
    }

    private companion object {
        val OWN = listOf(
            Achievement.OUCH, Achievement.WARMING_UP, Achievement.WHITE_HOT, Achievement.UNBREAKABLE,
            Achievement.NOT_A_SCRATCH, Achievement.TENTH_ROUND, Achievement.MASTERSTROKE, Achievement.CLOSE_CALL
        )
    }
}
