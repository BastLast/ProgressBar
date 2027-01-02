package com.bastlast.progressbar

import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.view.isVisible
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.AskForHelp
import com.bastlast.progressbar.levels.BlindSearch
import com.bastlast.progressbar.levels.BubbleWrap
import com.bastlast.progressbar.levels.FakeEnding
import com.bastlast.progressbar.levels.Kind
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.Load
import com.bastlast.progressbar.levels.OtherQueue
import com.bastlast.progressbar.levels.PondReflection
import com.bastlast.progressbar.levels.hints
import com.bastlast.progressbar.levels.id
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The levels won by pressing the right thing, the right number of times, or by leaving it alone, and their likely mistakes.
 */
@RunWith(AndroidJUnit4::class)
class PressLevelsTest : LevelPlayer() {
    @Test fun oneButton() = play(1) { repeat(5) { tap(at(R.id.button)) } }

    @Test fun twoButtons() = play(2) { repeat(4) { tap(at(R.id.left)); tap(at(R.id.right)) } }

    @Test fun slowButton() = play(3) { repeat(7) { tap(at(R.id.button)); live(1_100) } }

    @Test fun slowButton_tooFast() {
        open(3).run {
            // At once: a slow machine would leave the button the time to be lit again
            onScreen { repeat(4) { findViewById<View>(R.id.button).performClick() } }
            assertTrue(filled() <= 20)
        }
    }

    /** As who asked Android for no animation sees it: the button still tells when it can be pressed. */
    @Test fun slowButton_withoutAnimations() {
        shell("settings put global animator_duration_scale 0")
        try {
            open(3).run {
                live(500)
                onScreen { findViewById<View>(R.id.button).performClick() }
                rest(200)
                assertTrue("it is out", onScreen { findViewById<View>(R.id.button).alpha } < 0.7f)
                rest(1_000)
                assertTrue("it is lit again", onScreen { findViewById<View>(R.id.button).alpha } == 1f)
            }
        } finally {
            shell("settings put global animator_duration_scale 1")
        }
    }

    /** As slowly as what is not enough in the HARDCORE mode, see Hard0Test. */
    @Test fun fastButton_withoutHurry() = play(5) {
        val button = at(R.id.button)
        val start = SystemClock.uptimeMillis()
        for (turn in 1..40) {
            if (!isFinishing) tap(button)
            rest((start + turn * 294 - SystemClock.uptimeMillis()).coerceAtLeast(0))
        }
    }

    @Test fun fastButton() = play(5) { at(R.id.button).let { button -> repeat(60) { if (!isFinishing) tap(button) } } }

    /** The best two, then the number itself, in any order. */
    @Test fun exactSum() = play(7) { for (kind in listOf(Kind.HIPPO, Kind.GIRAFFE, Kind.NUMBER)) { call(kind); live(1_300) }; live(1_500) }

    @Test fun exactSum_theNumberFirst() = play(7) { for (kind in listOf(Kind.NUMBER, Kind.GIRAFFE, Kind.HIPPO)) { call(kind); rest(150) }; live(2_500) }

    /** One too many throws everybody out; they can be called again. */
    @Test fun exactSum_overload() = play(7) {
        for (kind in listOf(Kind.PENGUIN, Kind.HIPPO)) { call(kind); live(900) }
        assertEquals(87, filled())
        call(Kind.GIRAFFE)
        live(2_600)
        assertEquals(0, filled())
        assertFalse(hasWon(7))
        call(Kind.PENGUIN); live(900)
        assertEquals(29, filled())
        call(Kind.PENGUIN); live(900)
        assertEquals("out again", 0, filled())
        for (kind in listOf(Kind.HIPPO, Kind.GIRAFFE)) { call(kind); live(900) }
        assertEquals("the best two are not enough", 92, filled())
        assertFalse(hasWon(7))
        call(Kind.NUMBER)
        live(2_500)
    }

    /** One set only weighs 100, and the number is in it: wherever the level is, and however the weights are dealt. */
    @Test fun exactSum_oneWayOnly() {
        for (place in 1..30) {
            val weights = Load.inTheGame(place)
            assertEquals("$place", listOf(listOf(weights[Kind.HIPPO], weights[Kind.GIRAFFE], place)), Load.exact(weights.values.toList(), place))
        }
        repeat(200) { seed ->
            val weights = Load.dealt(8, kotlin.random.Random(seed)).values.toList()
            assertEquals(1, Load.exact(weights, 8).size)
            assertTrue(Load.exact(weights, 8)[0].last() == 8 && 8 !in weights)
        }
    }

    @Test fun runawayButton() = play(9) { repeat(25) { if (!isFinishing) tap(at(R.id.button)) } }

    @Test fun holdButton() = play(12) { hold(at(R.id.button)) { hasWon(12) } }

    /** Turns each digit all the way round and keeps the place where the bar was the fullest. */
    @Test fun padlock() = play(13) {
        for (digit in listOf(R.id.digit1, R.id.digit2, R.id.digit3)) {
            val button = at(digit)
            val best = (0..9).map { turned ->
                if (turned > 0) tap(button)
                if (isFinishing) return@play
                filled()
            }
            repeat(best.indexOf(best.max()) + 1) { if (!isFinishing) tap(button) }
        }
        // It whistles first
        live(1_500)
    }

    @Test fun numberButton() = play(19) { repeat(7) { tap(at(R.id.number)) } }

    @Test fun handsOff() = play(20) {
        live(2_000)
        tap(at(R.id.button))
        assertTrue(filled() < 15)
        live(12_500)
    }

    @Test fun bothButtons() = play(24) {
        val left = at(R.id.left)
        val right = at(R.id.right)
        tap(left, heldFor = 800)
        assertEquals(0, filled())
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, left)
        send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, left, right)
        waitUntil { hasWon(24) }
        send(MotionEvent.ACTION_CANCEL, down, left, right)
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

    @Test fun numberPadlock() {
        val code = (LEVELS.indexOfFirst { it.id == 52 } + 1).toString()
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
        val code = (LEVELS.indexOfFirst { it.id == 52 } + 1).toString()
        play(52) {
            tap(at(R.id.digit1))
            live(2_200)
            repeat(code[0].digitToInt() - 1) { tap(at(R.id.digit1)) }
            repeat(code[1].digitToInt()) { tap(at(R.id.digit2)) }
        }
    }

    @Test fun pondReflection() = play(62) { PondReflection.SPOTS.forEach { (x, y) -> press(on(x, y)); live(700) } }

    @Test fun pondReflection_pressingTheReflection() = mistake(62) { repeat(4) { PondReflection.SPOTS.forEach { (x, y) -> press(on(x, -y)) } } }

    /** The key of a queue, once nobody is on the way from one to the other. */
    private fun Activity.pushQueue(row: Int) {
        waitUntil { onScreen { !(this as OtherQueue).isChanging } }
        press(on(reach - 46, if (row == 0) 44f else 156f))
        rest(120)
    }

    @Test fun otherQueue() = play(40) {
        repeat(3) { pushQueue(1) }
        // It changes queue
        waitUntil { onScreen { (this as OtherQueue).row == 1 } }
        repeat(3) { pushQueue(0) }
    }

    @Test fun otherQueue_oneThenTheOther() = mistake(40) {
        repeat(12) { pushQueue(if (it % 2 == 0) 1 else 0) }
        live(500)
    }

    @Test fun otherQueue_neverChanging() = mistake(40) {
        repeat(14) { pushQueue(1) }
        live(500)
    }

    @Test fun otherQueue_pushingItsOwn() = mistake(40) {
        repeat(9) { pushQueue(0) }
        live(500)
    }

    private fun Activity.touchPiece(piece: Int) {
        press(on((piece - 2) * 2 * reach / 5, 34f))
        live(250)
    }

    @Test fun linkedPieces() = play(47) { listOf(0, 2, 3).forEach { touchPiece(it) } }

    /** The second clue makes a piece beat: read, it does not get in the way. */
    @Test fun linkedPieces_afterTheClues() = play(47) {
        repeat(2) {
            onScreen { (this as Level).help(findViewById(R.id.help)) }
            // Read before on this phone, it is shown at once, without a question
            onScreen { if (findViewById<View>(R.id.question).isShown) findViewById<View>(R.id.yes).performClick() }
        }
        waitUntil { onScreen { !findViewById<View>(R.id.question).isShown } }
        rest(1_500)
        listOf(3, 0, 2).forEach { touchPiece(it) }
    }

    @Test fun linkedPieces_touchingTheEmptyOnes() = mistake(47, highest = 99) {
        repeat(4) {
            touchPiece(0)
            touchPiece(4)
        }
    }

    @Test fun videoBar() = play(64) {
        repeat(13) { if (!hasWon(64)) press(on(250f, 60f)) }
    }

    @Test fun videoBar_pullingTheBar() = mistake(64, highest = 12) {
        repeat(3) { glide(-300f to 0f, 300f to 0f) }
        // Too slow to be a double tap: it pauses, and plays again
        repeat(2) { press(on(250f, 60f)); live(600) }
        // To the left, it goes back
        repeat(4) { press(on(-250f, 60f)) }
    }

    @Test fun videoBar_pause() {
        val level = open(64)
        level.run { press(on(0f, 0f)) }
        rest(200)
        val before = level.filled()
        level.live(2_500)
        assertEquals(before, level.filled())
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

    private fun Activity.keySaying(sign: String) = onScreen { listOf(R.id.left, R.id.right).first { findViewById<TextView>(it).text.toString() == sign } }

    @Test fun wrongOnPurpose() = play(73) { repeat(5) { tap(at(keySaying("\u2212"))) } }

    @Test fun wrongOnPurpose_plus() = mistake(73, highest = 1) { repeat(3) { tap(at(keySaying("+"))) } }

    @Test fun wrongOnPurpose_oneSideOnly() = mistake(73, highest = 80) { repeat(14) { tap(at(R.id.left)) } }

    private fun Activity.shortBar(): Pair<Float, Float> = onScreen {
        val bar = (this as FakeEnding).short
        val place = IntArray(2).also(bar::getLocationOnScreen)
        place[0] + bar.width / 2f to place[1] + bar.height / 2f
    }

    @Test fun fakeEnding() = play(75) {
        live(4_500)
        press(shortBar())
        live(900)
    }

    @Test fun fakeEnding_playingAgain() = mistake(75) {
        live(1_000)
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
        live(4_500)
        assertEquals("it is still there", this, shown())
        live(6_000)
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

    private fun Activity.spot() = onScreen { (this as BlindSearch).spot.let { it.x to it.y } }

    @Test fun blindSearch() = play(77) {
        repeat(2) { turn ->
            val (x, y) = spot()
            // As long as it takes the drawing, however slow
            hold(on(x + 10, y)) { filled() > turn * 50 }
            rest(50)
        }
    }

    @Test fun blindSearch_tappingAtRandom() = mistake(77) {
        for (x in -300..300 step 100) press(on(x.toFloat(), 105f))
        // Right on it, but not for long enough
        val (x, y) = spot()
        repeat(3) { press(on(x, y), heldFor = 300) }
        // Long enough, but elsewhere
        press(on(if (x > 0) -250f else 250f, 105f), heldFor = 1_500)
    }

    @Test fun askForHelp() = play(84) {
        repeat(5) {
            press(at(R.id.help))
            live(500)
        }
        // Until the ship is there
        waitUntil(6) { isFinishing }
    }

    /** The castaway, the palm tree, the ship, the sea, the number: a joke each, and nothing more. */
    @Test fun askForHelp_pressingElsewhere() = mistake(84) {
        val end = onScreen { findViewById<View>(R.id.bar).width } / 2 / (on(1f, 0f).first - on(0f, 0f).first)
        for ((x, y) in listOf(end - 84 to 20f, end - 18 to -30f, 44 - end to -14f, 0f to 110f, 0f to -85f)) repeat(3) {
            press(on(x, y))
            rest(200)
        }
    }

    @Test fun askForHelp_theCluesAndTheWayOutStay() = mistake(84, highest = 20) {
        val hint = findViewById<TextView>(R.id.hint)
        val hints = AskForHelp::class.java.hints(this)
        press(at(R.id.help))
        live(500)
        assertEquals(hints[0], hint.text)
        press(at(R.id.more))
        live(500)
        // A real clue: the game may ask whether it is really wanted
        if (onScreen { findViewById<View>(R.id.question).isVisible }) press(at(R.id.yes))
        live(500)
        assertEquals(hints[1], hint.text)
        assertTrue(onScreen { findViewById<View>(R.id.help).isVisible })
        press(at(R.id.skip))
        live(300)
        assertTrue(onScreen { findViewById<View>(R.id.question).isVisible })
        press(at(R.id.no))
    }

    @Test fun stuckButton() = winInItsTime(98) {
        drag(0f to 128f, 0f to 50f)
        press(on(0f, 120f))
        assertEquals(50, filled())
        press(on(0f, 128f))
        assertEquals("stuck again", 50, filled())
        drag(0f to 128f, 0f to 50f)
        press(on(0f, 120f))
    }

    @Test fun stuckButton_pressing() = mistakeInItsTime(98) {
        repeat(6) { press(on(0f, 128f)) }
        drag(0f to 128f, 0f to 112f)
    }
}
