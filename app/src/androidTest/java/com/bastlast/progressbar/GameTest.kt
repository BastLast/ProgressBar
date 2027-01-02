package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.os.SystemClock
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.content.edit
import androidx.core.view.children
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.GrandFinale
import com.bastlast.progressbar.levels.GrandFinale.Move
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Scene
import com.bastlast.progressbar.levels.hints
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** What holds the levels together: their order, the save, the tokens, the list, the looks and the end. */
@RunWith(AndroidJUnit4::class)
class GameTest : LevelPlayer() {
    /** The save goes by these ids. One may be added or moved, but never given to another level. */
    @Test fun theIdsAndTheirOrderAreThoseOfTheSaves() {
        val ids = listOf(
            1, 2, 3, 4, 19, 5, 6, 7, 8, 9, 10, 18, 37, 17, 11, 13, 12, 16, 20, 90,
            23, 15, 34, 24, 26, 28, 22, 14, 74, 45, 42, 21, 70, 53, 79, 62, 27, 57, 33, 41,
            91, 25, 56, 63, 51, 30, 44, 32, 81, 50, 29, 59, 46, 52, 39, 54, 43, 68, 38, 58,
            31, 36, 40, 35, 65, 85, 92, 49, 64, 66, 75, 55, 80, 78, 97, 69, 61, 73, 98, 60,
            72, 88, 48, 83, 67, 84, 89, 47, 94, 77, 76, 86, 96, 82, 71, 95, 93, 87, 99, 100
        )
        assertEquals(ids, LEVELS.map { it.id })
    }

    /** A line of Levels.kt copied for another level may keep the clues of the first. */
    @Test fun everyLevelHasItsOwnClues() {
        for (level in LEVELS) {
            val own = context.resources.getIdentifier("hints_${level.id}", "array", context.packageName)
            val hints = level.hints(context)
            assertEquals("$level", context.resources.getStringArray(own).toList(), hints)
            assertTrue("$level", hints.isNotEmpty() && hints.none { it.isBlank() })
        }
    }

    @Test fun everyLevelOpens_andTheGameEnds() {
        LEVELS.filter { it.isPlayableOn(context) }.forEach {
            val level = open(it.id)
            // A drawing that nothing calls for is never there; the few that have none play with their number or their bar
            val isThereSomething = it.id in listOf(18, 19, 34, 75) || onScreen { level.findViewById<ViewGroup>(R.id.level).children.any { it is Scene } || level.findViewById<ViewGroup>(R.id.controls).childCount > 0 }
            assertTrue("there is nothing in $it but its number and its bar", isThereSomething)
        }
        reach(null)
        assertEquals(TheEnd::class.java, open(Progress.resume(context)).javaClass)
    }

    @Test fun theLevelsThatPlayWithTheirNumberHaveTheRightOne() {
        fun place(id: Int) = (LEVELS.indexOfFirst { it.id == id } + 1).toString()
        assertTrue('0' in place(60))
        assertEquals(2, place(52).toSet().size)
        assertEquals("its last digit is what it lacks to reach 100", "95", place(71))
        assertTrue(place(68).any { it in "0689" })
        assertEquals(listOf("50", "99", "100"), listOf(50, 99, 100).map(::place))
        assertEquals("no level is there twice", LEVELS.size, LEVELS.toSet().size)
    }

    /** The window is kept while the screen is made again: another path than a first opening. */
    @Test fun everyLevelCanBeMadeAgain() {
        LEVELS.filter { it.isPlayableOn(context) }.forEach {
            val level = open(it.id)
            onScreen { level.recreate() }
            rest(400)
            // A simulated phone may stand as a level asks, and win it by itself
            assertTrue("$it is made again", shown()!!.javaClass == it || hasWon(it.id))
        }
    }

    @Test fun theLookIsChosenInTheSettings() {
        try {
            for (look in listOf(Look.FULL, Look.MONO, Look.COLOUR)) {
                Look.choose(context, Look.entries.first { it != look })
                context.startActivity(Intent(context, Settings::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
                letItAnswer()
                rest(1_500)
                val settings = shown()!!
                onScreen { settings.findViewById<ViewGroup>(R.id.looks).getChildAt(look.ordinal).performClick() }
                rest(1_000)
                assertEquals(look, Look.of(context))
                // The colour goes by the place: coral at the eighth
                val level = open(LEVELS[7].id)
                val tint = onScreen { level.getColor(R.color.coral) }
                assertEquals(if (look == Look.FULL) tint else onScreen { level.getColor(R.color.black) }, onScreen { level.paint(R.attr.ground) })
                assertEquals(look == Look.COLOUR, onScreen { level.paint(R.attr.fill) } == tint)
            }
        } finally {
            Look.choose(context, Look.entries.first())
        }
    }

    /** The player of the first 60 levels meets the new ones, and goes through none of the others again. */
    @Test fun aLevelSlippedInBetweenGivesWayToTheNextNewOne() {
        reach(null)
        val slipped = listOf(LEVELS[19], LEVELS[28])
        context.openFileOutput("done", 0).use { out -> out.write((LEVELS - slipped.toSet()).joinToString(",") { it.id.toString() }.toByteArray()) }
        assertEquals(slipped[0], Progress.current(context))
        Progress.win(context, slipped[0].id)
        assertEquals(slipped[1].name, Progress.after(context, slipped[0], isNew = true).component?.className)
        assertEquals("played again, the next in order", LEVELS[20].name, Progress.after(context, slipped[0], isNew = false).component?.className)
        Progress.win(context, slipped[1].id)
        assertEquals(TheEnd::class.java.name, Progress.after(context, slipped[1], isNew = true).component?.className)
    }

    @Test fun playingAnOldLevelAgainKeepsTheLaterOnes() {
        reach(LEVELS[20])
        Progress.win(context, LEVELS[3].id)
        assertEquals(LEVELS[20], Progress.current(context))
    }

    private fun forgetTokens() = listOf("tokens", "patience").forEach { context.getSharedPreferences(it, 0).edit().clear().commit() }

    @Test fun aTokenIsLentUntilTheLevelIsWon() {
        forgetTokens()
        open(1).run { click(R.id.skip); rest(500); click(R.id.yes); rest(1_500) }
        assertEquals(0, Tokens.left(context))
        assertTrue(!hasWon(1))
        assertEquals(LEVELS[1], Progress.current(context))
        // No token, no way out, but the way to the level that holds it
        shown()!!.run { click(R.id.skip); rest(500); click(R.id.yes) }
        assertTrue("level 1 is back", waitUntil { shown()?.let { it.javaClass == LEVELS[0] && onScreen { it.hasWindowFocus() } } == true })
        rest(500)
        shown()!!.run {
            repeat(5) { tap(at(R.id.button)) }
            assertTrue("the token is seen coming back", waitUntil { onScreen { findViewById<View>(R.id.token_back).isShown } })
        }
        assertWon(1)
        assertEquals(1, Tokens.left(context))
        Tokens.giveBack(context, 1)
        assertEquals("only once", 1, Tokens.left(context))
    }

    @Test fun aLevelIsPassedOverForFreeAfterALongTime() {
        forgetTokens()
        Tokens.spend(context)
        context.getSharedPreferences("patience", 0).edit().putInt("20", Patience.LIMIT_SECONDS).commit()
        open(20).run {
            assertTrue("the game asks", waitUntil { onScreen { findViewById<View>(R.id.question).isShown } })
            val before = filled()
            tap(at(R.id.no))
            assertTrue("the answer is not a move of the level", filled() >= before)
            click(R.id.skip); rest(500); click(R.id.yes); rest(1_500)
        }
        assertEquals(Payment.FREE, Progress.skipped(context)[20])
        assertEquals(0, Tokens.left(context))
    }

    /** Nobody is stuck for want of a charger: the way out comes soon, and leaves the token alone. */
    @Test fun theChargerCanBeDoneWithout() {
        forgetTokens()
        val level = open(14)
        val shows = { id: Int -> onScreen { level.findViewById<View>(id).isShown } }
        assertTrue(!shows(R.id.skip))
        rest(16_000)
        assertTrue(shows(R.id.skip))
        assertTrue("no clue was given", !shows(R.id.hint))
        level.click(R.id.skip)
        level.click(R.id.yes)
        assertEquals(Payment.FREE, Progress.skipped(context)[14])
        assertEquals(1, Tokens.left(context))
    }

    /** Two clues each, asked for one by one, that stay in sight; who comes back finds those already read at once. */
    @Test fun theCluesStayAndAreFoundAgain() {
        forgetTokens()
        LEVELS.forEach { assertEquals("$it", 2, it.hints(context).size) }
        val hints = LEVELS[0].hints(context)
        fun Activity.text(id: Int) = onScreen { findViewById<TextView>(id).takeIf { it.isShown }?.text?.toString() }
        open(1).run {
            click(R.id.help); click(R.id.yes)
            assertEquals(hints[0], text(R.id.hint))
            assertEquals(null, text(R.id.hint_before))
            click(R.id.more); click(R.id.yes)
            assertEquals(hints[0], text(R.id.hint_before))
            assertEquals(hints[1], text(R.id.hint))
            assertEquals(null, text(R.id.more))
        }
        open(1).run {
            assertTrue("as they were left", waitUntil { text(R.id.hint) == hints[1] && text(R.id.hint_before) == hints[0] })
        }
    }

    @Test fun theCodeOfCrowniclesIsWorthOneToken() {
        forgetTokens()
        assertEquals(Tokens.Answer.WRONG, Tokens.enter(context, "crownicles"))
        assertEquals(Tokens.Answer.GOOD, Tokens.enter(context, " FZBY eifea "))
        assertEquals(Tokens.Answer.ALREADY_USED, Tokens.enter(context, "fzbyeifea"))
        assertEquals(2, Tokens.left(context))
    }

    @Test fun thePlayersOfTheOldLevelsStartOverWithOneMoreToken() {
        forgetTokens()
        assertTrue(!Tokens.mustStartOver(context))
        context.openFileOutput("save", 0).use { it.write("17".toByteArray()) }
        assertTrue(Tokens.mustStartOver(context))
        open(Intent(context, StartOver::class.java)).run { (this as StartOver).go(View(this)) }
        assertEquals(2, Tokens.left(context))
        assertTrue(!Tokens.mustStartOver(context))
        context.openFileOutput("save", 0).use { it.write("17".toByteArray()) }
        Tokens.startOver(context)
        assertEquals("only once", 2, Tokens.left(context))
    }

    @Test fun theListOfLevelsStartsAtTheFirstOne() {
        reach(LEVELS[0])
        val menu = open(Intent(context, MainActivity::class.java))
        assertTrue("nothing to choose from yet", !onScreen { menu.findViewById<View>(R.id.choose).isEnabled })
        reach(LEVELS[1])
        onScreen { menu.recreate() }
        rest(800)
        assertTrue(onScreenNow { it.findViewById<View>(R.id.choose).isEnabled })
        val list = open(Intent(context, LevelChoice::class.java))
        assertTrue("1 is in sight", onScreen { list.findViewById<ViewGroup>(R.id.levels).getChildAt(0).getGlobalVisibleRect(android.graphics.Rect()) })
        reach(LEVELS[80])
        val further = open(Intent(context, LevelChoice::class.java))
        assertTrue("81 too, once there", onScreen { further.findViewById<ViewGroup>(R.id.levels).getChildAt(80).getGlobalVisibleRect(android.graphics.Rect()) })
    }

    private fun onScreenNow(read: (Activity) -> Boolean) = shown()!!.let { onScreen { read(it) } }

    /** Painted again in the middle of the game, a level starts again and can still be won. */
    @Test fun eachCanBeMadeAgain_onceTouched() {
        for (id in listOf(39, 40, 45, 47, 48, 51, 55, 56, 57)) {
            val level = open(id)
            level.glide(-200f to 40f, 200f to 40f)
            onScreen { level.recreate() }
            rest(700)
            assertEquals(level.javaClass, shown()?.javaClass)
            assertFalse(hasWon(id))
        }
    }

    /** The window is kept while the screen is made again: another path than a first opening. */
    @Test fun eachCanBeMadeAgain_fromMarblesToPadlock() {
        for (id in listOf(59, 64, 66, 67, 68, 70, 73, 74, 75, 76)) {
            val level = open(id)
            onScreen { level.recreate() }
            rest(600)
            assertEquals("level $id is made again", level.javaClass, shown()?.javaClass)
        }
    }

    @Test fun eachCanBeMadeAgain_fromBlindSearchToTheEight() {
        for (id in listOf(77, 78, 79, 80, 82, 83, 84, 86, 87, 88)) {
            val level = open(id)
            instrumentation.runOnMainSync(level::recreate)
            rest(700)
            assertEquals(level.javaClass, shown()?.javaClass)
        }
    }

    private fun GrandFinale.waitFor(move: Move) {
        val limit = SystemClock.uptimeMillis() + 20_000
        while (onScreen { this.move } != move && SystemClock.uptimeMillis() < limit) rest(20)
        assertEquals(move, onScreen { this.move })
        live(200)
    }

    private fun Activity.hold(place: Pair<Float, Float>, milliseconds: Long) {
        val down = SystemClock.uptimeMillis()
        val finger = on(place.first, place.second)
        send(MotionEvent.ACTION_DOWN, down, finger)
        live(milliseconds)
        send(MotionEvent.ACTION_UP, down, finger)
        rest(80)
    }

    /** Every move but the last. */
    private fun GrandFinale.replay() {
        waitFor(Move.PRESS)
        repeat(3) { press(on(0f, 118f)) }
        waitFor(Move.SWIPE)
        drag(-100f to 118f, 60f to 118f)
        waitFor(Move.HOLD)
        hold(0f to 118f, 400)
        assertEquals("let go too soon", Move.HOLD, onScreen { move })
        hold(0f to 118f, 1_400)
        waitFor(Move.NUMBER)
        repeat(3) { press(at(R.id.number)) }
        waitFor(Move.STRETCH)
        val down = SystemClock.uptimeMillis()
        fun hands(apart: Float) = arrayOf(on(-apart, 118f), on(apart, 118f))
        send(MotionEvent.ACTION_DOWN, down, hands(40f)[0])
        send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *hands(40f))
        for (step in 1..10) {
            send(MotionEvent.ACTION_MOVE, down, *hands(40f + step * 8))
            rest(15)
        }
        send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, *hands(120f))
        send(MotionEvent.ACTION_UP, down, hands(120f)[0])
        waitFor(Move.VOLUME)
        repeat(3) { instrumentation.sendKeyDownUpSync(KeyEvent.KEYCODE_VOLUME_UP) }
        waitFor(Move.TILT)
        drag(0f to 118f, 90f to 60f)
        waitFor(Move.NOTHING)
        live(900)
        press(on(0f, 118f))
        live(1_500)
        assertEquals("touched, it begins again", Move.NOTHING, onScreen { move })
        waitFor(Move.LEAK)
        hold(-108f to 0f, 1_200)
        waitFor(Move.PULL)
        assertEquals(90, filled())
    }

    @Test fun grandFinale_thenTheEnd() {
        (start(100) as GrandFinale).run {
            replay()
            drag(0f to 0f, 0f to 60f)
            live(500)
            assertEquals("not far enough", 90, filled())
            drag(0f to 0f, 0f to 150f)
            // The colours of the hundred levels take their time
            live(2_700)
        }
        assertWon(100)
        val limit = SystemClock.uptimeMillis() + 10_000
        while (shown() !is TheEnd && SystemClock.uptimeMillis() < limit) rest(100)
        assertEquals(TheEnd::class.java, shown()?.javaClass)
    }

    @Test fun grandFinale_madeAgain() {
        (start(100) as GrandFinale).run {
            repeat(3) { press(on(0f, 118f)) }
            waitFor(Move.SWIPE)
            onScreen { recreate() }
        }
        rest(1_200)
        assertEquals(Move.SWIPE, (shown() as GrandFinale).let { again -> onScreen { again.move } })
    }

    @Test fun grandFinale_onlyPressing() = mistakeInItsTime(100, highest = 10) { repeat(12) { press(on(0f, 118f)) } }
}
