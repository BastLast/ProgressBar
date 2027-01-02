package com.bastlast.progressbar

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Rect
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.appcompat.widget.SwitchCompat
import androidx.core.view.children
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.SleepingCat
import com.bastlast.progressbar.levels.SliceBar
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/** What the game counts, and when it tells Google, which a fake one stands for. */
@RunWith(AndroidJUnit4::class)
class AchievementsTest : Player() {
    private class FakeGames(var accepts: Boolean = true) : Games {
        val given = mutableListOf<Pair<Achievement, Int>>()
        var connections = 0
        var isOnline = true
        var lists = 0
        var isHere = true

        override fun isHere(context: Context) = isHere

        override fun connect(activity: Activity, asking: Boolean, answer: (Boolean) -> Unit) {
            connections++
            answer(accepts)
        }

        override fun give(activity: Activity, achievement: Achievement, steps: Int, answer: (Boolean) -> Unit) {
            given += achievement to steps
            answer(isOnline)
        }

        override fun list(activity: Activity, answer: (Intent?) -> Unit) {
            lists++
            answer(null)
        }

        val times = mutableListOf<Long>()
        var rankings = 0

        override fun rank(activity: Activity, time: Long, answer: (Boolean) -> Unit) {
            times += time
            answer(isOnline)
        }

        override fun ranking(activity: Activity, answer: (Intent?) -> Unit) {
            rankings++
            answer(null)
        }
    }

    private val games = FakeGames()

    @Before fun forgetEverything() {
        Sharing.games = games
        Look.choose(context, Look.COLOUR)
        listOf("done", "skipped", "save").forEach(context::deleteFile)
        listOf("achievements", "tokens", "patience", "run").forEach { context.getSharedPreferences(it, 0).edit().clear().commit() }
    }

    @After fun giveGoogleBack() {
        onScreen { Sharing.turnOff(context) }
        Sharing.games = GooglePlayGames
        Look.choose(context, Look.entries.first())
    }

    private fun steps(achievement: Achievement) = Achievements.steps(context, achievement)

    /** Counted right after the win, which the test may see first. */
    private fun assertEarned(achievement: Achievement) {
        waitUntil { steps(achievement) == achievement.steps }
        assertEquals("$achievement", achievement.steps, steps(achievement))
    }

    private fun assertNotEarned(achievement: Achievement) = assertTrue("$achievement", steps(achievement) < achievement.steps)

    /** What a level does once its bar is full. */
    private fun win(id: Int, look: Look = Look.COLOUR, hinted: Boolean = false, seconds: Int = 0, now: Long = 0) {
        Achievements.win(context, id, look, hinted, seconds, now)
        Progress.win(context, id)
    }

    private fun ids(count: Int) = LEVELS.take(count).map { it.id }

    @Test fun nothingIsEarnedAtFirst() = Achievement.entries.forEach { assertEquals("$it", 0, steps(it)) }

    @Test fun theLevelsWonAreCountedOnce() {
        val milestones = mapOf(1 to Achievement.FIRST_DROP, 5 to Achievement.HANDFUL, 10 to Achievement.RISING, 25 to Achievement.QUARTER, 50 to Achievement.HALF)
        ids(50).forEachIndexed { index, id ->
            milestones[index + 1]?.let(::assertNotEarned)
            repeat(2) { win(id) }
            milestones[index + 1]?.let(::assertEarned)
        }
        assertEquals(1, steps(Achievement.FIRST_DROP))
    }

    @Test fun passingOverALevelIsNotWinning() {
        LEVELS.forEach { Progress.skip(context, it.id, Payment.FREE) }
        assertEquals(0, steps(Achievement.FIRST_DROP))
        assertEquals(0, steps(Achievement.BRIM))
    }

    @Test fun everyBarIsFullOnceWonAllThatThisPhonePlays() {
        val playable = LEVELS.filter { it.isPlayableOn(context) }.map { it.id }
        playable.dropLast(1).forEach { win(it) }
        Progress.skip(context, playable.last(), Payment.TOKEN)
        assertNotEarned(Achievement.BRIM)
        win(playable.last())
        assertEarned(Achievement.BRIM)
        context.deleteFile("done")
        assertEarned(Achievement.BRIM)
    }

    @Test fun aLevelIsWonInEachLook() {
        win(1, Look.COLOUR)
        win(2, Look.COLOUR)
        win(1, Look.MONO)
        assertEquals(2, steps(Achievement.OUTFITS))
        win(1, Look.FULL)
        assertEarned(Achievement.OUTFITS)
    }

    @Test fun tenLevelsInARowWithoutAHint() {
        ids(9).forEach { win(it) }
        win(LEVELS[0].id)
        assertNotEarned(Achievement.NO_NET)
        Achievements.readHint(context)
        ids(9).forEach { win(it) }
        assertNotEarned(Achievement.NO_NET)
        win(LEVELS[9].id)
        assertEarned(Achievement.NO_NET)
        Achievements.readHint(context)
        assertEarned(Achievement.NO_NET)
        assertNotEarned(Achievement.HIGH_WIRE)
    }

    @Test fun aLevelWonThanksToAHintDoesNotStartARow() {
        Achievements.readHint(context)
        win(LEVELS[0].id, hinted = true)
        ids(10).drop(1).forEach { win(it) }
        assertNotEarned(Achievement.NO_NET)
        win(LEVELS[0].id)
        assertEarned(Achievement.NO_NET)
    }

    @Test fun twentyFiveLevelsInARowWithoutAHint() {
        ids(24).forEach { win(it) }
        assertNotEarned(Achievement.HIGH_WIRE)
        win(LEVELS[24].id)
        assertEarned(Achievement.HIGH_WIRE)
    }

    @Test fun tenLevelsInTenMinutes() {
        val minute = 60_000L
        // One too many minutes from the first to the last, and one level twice
        ids(10).forEachIndexed { index, id -> win(id, now = index * 11 * minute / 9) }
        repeat(3) { win(LEVELS[9].id, now = 11 * minute) }
        assertNotEarned(Achievement.QUICK)
        ids(10).forEachIndexed { index, id -> win(id, now = 60 * minute + index * minute) }
        assertEarned(Achievement.QUICK)
    }

    @Test fun aClockPutBackDoesNotHelp() {
        ids(9).forEach { win(it, now = 1_000_000_000) }
        win(LEVELS[9].id, now = 0)
        assertNotEarned(Achievement.QUICK)
    }

    @Test fun wonAfterTenMinutes() {
        win(1, seconds = 599)
        assertNotEarned(Achievement.STUBBORN)
        win(1, seconds = 600)
        assertEarned(Achievement.STUBBORN)
    }

    @Test fun wonAfterHavingLeftIt() {
        Achievements.open(context, 1)
        win(1)
        Achievements.open(context, 1)
        win(1)
        assertNotEarned(Achievement.REMATCH)
        Achievements.open(context, 2)
        Achievements.open(context, 2)
        assertNotEarned(Achievement.REMATCH)
        win(2)
        assertEarned(Achievement.REMATCH)
    }

    @Test fun leavingTheLevelThatSleepsIsNoRematch() {
        repeat(2) { Achievements.open(context, 29) }
        win(29)
        assertNotEarned(Achievement.REMATCH)
    }

    @Test fun oneHundredMistakes() {
        repeat(99) { Achievements.mistake(context) }
        assertEquals(99, steps(Achievement.MISTAKES))
        repeat(2) { Achievements.mistake(context) }
        assertEarned(Achievement.MISTAKES)
    }

    @Test fun tenLevelsPlayedAgain() {
        ids(10).forEach { win(it) }
        assertEquals(0, steps(Achievement.FOR_FUN))
        ids(9).forEach { win(it) }
        win(LEVELS[0].id)
        assertEquals(9, steps(Achievement.FOR_FUN))
        win(LEVELS[9].id)
        assertEarned(Achievement.FOR_FUN)
    }

    @Test fun theCodeOfCrownicles() {
        Tokens.enter(context, "crownicles")
        assertNotEarned(Achievement.GOOD_COMPANY)
        Tokens.enter(context, "fzbyeifea")
        assertEarned(Achievement.GOOD_COMPANY)
    }

    // The levels themselves

    private fun Activity.press(id: Int) = onScreen { findViewById<View>(id).performClick() }

    @Test fun aMistakeIsCountedOnceAndOnlyWhenTheBarSuffers() {
        open(2).run {
            tap(at(R.id.left))
            tap(at(R.id.left))
            assertEquals(1, steps(Achievement.MISTAKES))
            // Already empty: neither emptied nor shaken
            tap(at(R.id.left))
        }
        assertEquals(1, steps(Achievement.MISTAKES))
        assertNotEarned(Achievement.NUDGE)
    }

    @Test fun theFirstHintIsRead() {
        open(1).run { onScreen { (this as Level).help(View(this)); findViewById<View>(R.id.yes).performClick() } }
        assertEarned(Achievement.NUDGE)
    }

    @Test fun aLevelLeftThenWonIsARematch() {
        open(1)
        play(1) { repeat(5) { tap(at(R.id.button)) } }
        assertEarned(Achievement.REMATCH)
        assertTrue(steps(Achievement.OUTFITS) == 1)
    }

    @Test fun theLevelWhereNothingIsToBeDoneIsWonWithoutATouch() {
        play(20) { rest(9_500) }
        assertEarned(Achievement.COOL_HEAD)
    }

    @Test fun oneTouchIsTooMany() {
        play(20) { rest(500); tap(at(R.id.button)); rest(9_500) }
        assertNotEarned(Achievement.COOL_HEAD)
    }

    private fun Activity.slice(place: Float) {
        val area = onScreen { IntArray(3).also { findViewById<View>(R.id.bar).run { getLocationOnScreen(it); it[2] = width } } }
        // Heard once it is done: a second one before that would come too soon
        var isCut = false
        Sounds.listener = { sound, _ -> if (sound == Sound.SLICE) isCut = true }
        tap(area[0] + area[2] * place to at(R.id.bar).second)
        assertTrue("cut at $place", waitUntil { isCut })
        Sounds.listener = null
    }

    @Test fun oneCutIsEnough() {
        play(43) { slice(0.625f) }
        assertEarned(Achievement.STEADY_HAND)
    }

    @Test fun twoCutsAreTooMany() {
        play(43) { slice(0.85f); rest(1_500); slice(onScreen { (this as SliceBar).content } + 0.02f); rest(800) }
        assertNotEarned(Achievement.STEADY_HAND)
    }

    @Test fun theCatIsStroked() {
        open(97).run {
            val cat = onScreen { (this as SleepingCat).run { scene.toScreen(x, y - 40) } }
            val down = SystemClock.uptimeMillis()
            fun stroke(milliseconds: Int, isEnough: () -> Boolean = { false }) {
                send(MotionEvent.ACTION_DOWN, down, cat)
                val limit = SystemClock.uptimeMillis() + milliseconds
                var side = 1
                while (SystemClock.uptimeMillis() < limit && !isEnough()) {
                    side = -side
                    send(MotionEvent.ACTION_MOVE, down, cat.first + side * 30 to cat.second)
                    rest(50)
                }
                send(MotionEvent.ACTION_UP, down, cat)
            }
            stroke(1_000)
            rest(1_200)
            assertNotEarned(Achievement.PURR)
            stroke(30_000) { steps(Achievement.PURR) == Achievement.PURR.steps }
        }
        assertEarned(Achievement.PURR)
        assertFalse(hasWon(97))
    }

    // Google Play Games

    private fun settings() = open(Intent(context, Settings::class.java))

    @Test fun nothingIsSentWhileItIsOff() {
        assertFalse(Sharing.isOn(context))
        play(1) { repeat(5) { tap(at(R.id.button)) } }
        rest(1_500)
        settings().run {
            assertFalse(onScreen { findViewById<SwitchCompat>(R.id.play_games).isChecked })
            assertFalse(onScreen { findViewById<View>(R.id.achievements).isShown })
        }
        assertEquals(0, games.connections)
        assertTrue(games.given.isEmpty())
    }

    @Test fun allThatIsDueIsSentWhenItIsTurnedOnThenOnlyWhatIsNew() {
        ids(7).forEach { win(it) }
        Achievements.mistake(context)
        settings().run {
            press(R.id.play_games)
            assertTrue(onScreen { findViewById<View>(R.id.achievements).isShown })
        }
        assertEquals(
            setOf(Achievement.FIRST_DROP to 1, Achievement.HANDFUL to 5, Achievement.RISING to 7, Achievement.QUARTER to 7, Achievement.HALF to 7, Achievement.OUTFITS to 1, Achievement.MISTAKES to 1),
            games.given.toSet()
        )
        games.given.clear()
        settings()
        assertTrue("told once", games.given.isEmpty())
        Achievements.mistake(context)
        settings()
        assertEquals(listOf(Achievement.MISTAKES to 2), games.given)
    }

    @Test fun whatDidNotGetThroughIsSentAgain() {
        Achievements.mistake(context)
        games.isOnline = false
        settings().press(R.id.play_games)
        games.isOnline = true
        games.given.clear()
        settings()
        assertEquals(listOf(Achievement.MISTAKES to 1), games.given)
    }

    @Test fun turnedOffAgainNothingIsSent() {
        settings().run {
            press(R.id.play_games)
            press(R.id.play_games)
            assertFalse(onScreen { findViewById<View>(R.id.achievements).isShown })
        }
        val connections = games.connections
        Achievements.mistake(context)
        settings()
        assertEquals(connections, games.connections)
    }

    @Test fun refusedByGoogleOrByThePlayerItStaysOff() {
        games.accepts = false
        Achievements.mistake(context)
        settings().run {
            press(R.id.play_games)
            assertFalse(onScreen { findViewById<SwitchCompat>(R.id.play_games).isChecked })
        }
        assertFalse(Sharing.isOn(context))
        assertTrue(games.given.isEmpty())
    }

    private fun Activity.count() = onScreen { findViewById<TextView>(R.id.achievements_count).text.toString() }

    @Test fun theCardCountsOnThePhoneAndTurnsItOnWhenTouched() {
        win(1)
        for (screen in listOf(MainActivity::class.java, TheEnd::class.java)) {
            open(Intent(context, screen)).run { assertTrue(count(), "1/${Achievement.entries.size}" in count()) }
        }
        assertEquals("only counted", 0, games.connections)
        open(Intent(context, MainActivity::class.java)).press(R.id.achievements_card)
        assertTrue(Sharing.isOn(context))
        assertTrue(Achievement.FIRST_DROP to 1 in games.given)
        assertEquals(1, games.lists)
    }

    @Test fun theCardRefusedLeavesItOff() {
        games.accepts = false
        open(Intent(context, MainActivity::class.java)).run {
            press(R.id.achievements_card)
            assertTrue("it can be tried again", onScreen { findViewById<View>(R.id.achievements_card).isEnabled })
        }
        assertFalse(Sharing.isOn(context))
        assertEquals(0, games.lists)
    }

    @Test fun withoutGoogleThereIsNoCard() {
        games.isHere = false
        open(Intent(context, MainActivity::class.java)).run {
            assertFalse(onScreen { findViewById<View>(R.id.achievements_card).isShown })
            assertTrue(onScreen { findViewById<View>(R.id.crownicles).isShown })
        }
    }

    /** Before the import in the Play Console, the identifiers are empty. */
    @Test fun anAchievementGoogleDoesNotKnowIsLeftAlone() {
        val unknown = Achievement.entries.firstOrNull { context.getString(GooglePlayGames.id(it)).isEmpty() } ?: return
        var isGiven = true
        settings().let { onScreen { GooglePlayGames.give(it, unknown, 1) { given -> isGiven = given } } }
        assertFalse(isGiven)
    }

    @Test fun theCardsAreWhollyOnScreen() {
        for (screen in listOf(MainActivity::class.java, TheEnd::class.java)) {
            open(Intent(context, screen)).run {
                rest(800)
                onScreen {
                    for (id in listOf(R.id.achievements_card, R.id.achievements_count, R.id.crownicles)) {
                        val view = findViewById<View>(id)
                        val name = "${resources.getResourceEntryName(id)} in ${screen.simpleName}"
                        val seen = Rect().also(view::getGlobalVisibleRect)
                        assertTrue(name, view.isShown && seen.width() == view.width && seen.height() == view.height)
                        // As tall as its picture and its margins, neither squeezed nor on two lines
                        if (view is ViewGroup) assertTrue(name, view.height >= 52 * resources.displayMetrics.density - 1)
                        if (view is TextView) assertEquals(name, 1, view.lineCount)
                    }
                }
            }
        }
    }

    @Test fun theSettingsAreWhollyOnScreen() {
        for (look in Look.entries) {
            Look.choose(context, look)
            settings().run {
                if (onScreen { !findViewById<SwitchCompat>(R.id.play_games).isChecked }) press(R.id.play_games)
                rest(300)
                onScreen {
                    val looks = findViewById<ViewGroup>(R.id.looks).children.flatMap { sequenceOf(it.findViewById<View>(R.id.preview), it.findViewById(R.id.name)) }
                    for (view in looks + listOf(R.id.play_games, R.id.achievements, R.id.tokens).map { findViewById(it) }) {
                        val name = "${resources.getResourceEntryName(view.id)} in $look"
                        val seen = Rect().also(view::getGlobalVisibleRect)
                        assertTrue(name, view.isShown && seen.width() == view.width && seen.height() == view.height)
                        if (view is TextView) assertTrue(name, view.lineCount == 1 && view.layout.height <= view.height)
                    }
                }
            }
        }
    }

    @Test fun theFirstAchievementOffersTheListOnce() {
        open(2)
        context.getSharedPreferences("achievements", 0).edit().clear().commit()
        fun isOffered(on: Activity) = onScreen { on.findViewById<View>(R.id.question)?.isShown == true }
        assertTrue("one level is already won", Sharing.mustOffer(context))
        val menu = open(Intent(context, MainActivity::class.java))
        rest(800)
        assertTrue("the menu offers", isOffered(menu))
        assertEquals("nothing starts before a yes", 0, games.connections)
        onScreen { menu.findViewById<View>(R.id.no).performClick() }
        assertTrue(!Sharing.isOn(context))
        assertTrue("only once", !Sharing.mustOffer(context))
        context.getSharedPreferences("achievements", 0).edit().clear().commit()
        val level = open(Intent(context, LEVELS[2]))
        rest(1_500)
        assertTrue("so does an early level", isOffered(level))
        onScreen { level.findViewById<View>(R.id.yes).performClick() }
        rest(300)
        assertTrue(Sharing.isOn(context))
    }

    @Test fun theBestTimeIsRankedOnceGamesIsOn() {
        val playable = LEVELS.count { it.isPlayableOn(context) }
        context.getSharedPreferences("run", 0).edit().putLong("record", 600_000).putInt("recordLevels", playable).commit()
        val time = 600_000 + (LEVELS.size - playable) * Run.PENALTY_MS
        val screen = open(Intent(context, Speedrun::class.java))
        assertEquals("nothing before a yes", emptyList<Long>(), games.times)
        onScreen { screen.findViewById<View>(R.id.ranking).performClick() }
        assertEquals(1, games.rankings)
        assertEquals(listOf(time), games.times)
        open(Intent(context, MainActivity::class.java))
        assertEquals("the same time only once", listOf(time), games.times)
    }

    @Test fun theEndAsksForStarsOnce() {
        context.getSharedPreferences("end", 0).edit().clear().commit()
        reach(null)
        fun asks(end: Activity) = onScreen { end.findViewById<View>(R.id.question)?.isShown == true }
        val first = open(Intent(context, TheEnd::class.java))
        assertTrue("not before the bars are full", !asks(first))
        rest(5_000)
        assertTrue(asks(first))
        onScreen { first.findViewById<View>(R.id.no).performClick() }
        assertTrue(!asks(first))
        val second = open(Intent(context, TheEnd::class.java))
        rest(5_000)
        assertTrue("only once", !asks(second))
    }
}
