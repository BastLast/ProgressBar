package com.bastlast.progressbar

import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.content.Intent
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.AirplaneMode
import com.bastlast.progressbar.levels.Falls
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.SecretSignals
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Plays the levels as a player would, with real touches. The levels played with sensors or the plug are
 * played by scripts/play-sensors.sh, which moves the simulated phone.
 */
@RunWith(AndroidJUnit4::class)
class PlayTest : Player() {
    @Test fun oneButton() = play(1) { repeat(5) { tap(at(R.id.button)) } }

    @Test fun twoButtons() = play(2) { repeat(4) { tap(at(R.id.left)); tap(at(R.id.right)) } }

    @Test fun slowButton() = play(3) { repeat(7) { tap(at(R.id.button)); rest(1_100) } }

    @Test fun slowButton_tooFast() {
        open(3).run {
            // At once: a slow machine would leave the button the time to be lit again
            onScreen { repeat(4) { findViewById<View>(R.id.button).performClick() } }
            assertTrue(filled() <= 20)
        }
    }

    @Test fun rollingBall() = play(4) { repeat(8) { if (!hasWon(4)) { swipeAcross(true); rest(200) } } }

    @Test fun fastButton() = play(5) { at(R.id.button).let { button -> repeat(60) { if (!isFinishing) tap(button) } } }

    @Test fun exactSum() = play(7) { tap(at(R.id.number42)); tap(at(R.id.number29)); tap(at(R.id.number29)) }

    @Test fun sliderStop() = play(8) {
        val area = onScreen { IntArray(2).also { findViewById<View>(R.id.slider).getLocationOnScreen(it) } }
        val bar = onScreen { findViewById<android.widget.SeekBar>(R.id.slider) }
        val start = area[0] + bar.paddingLeft
        val y = area[1] + bar.height / 2f
        val x = start + (bar.width - bar.paddingLeft - bar.paddingRight) * 0.804f
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, start + 1f to y)
        for (step in 1..10) {
            send(MotionEvent.ACTION_MOVE, down, start + (x - start) * step / 10 to y)
        }
        send(MotionEvent.ACTION_UP, down, x to y)
    }

    @Test fun runawayButton() = play(9) { repeat(25) { if (!isFinishing) tap(at(R.id.button)) } }

    /** A swipe the phone did not take for one is made again, as anyone would; few are allowed. */
    @Test fun pingPong() = play(10) {
        var toTheRight = true
        var swipes = 0
        while (!hasWon(10) && swipes < 9) {
            val before = filled()
            swipeAcross(toTheRight)
            swipes++
            if (filled() > before) toTheRight = !toTheRight
        }
        android.util.Log.i("PlayTest", "level 10 took $swipes swipes")
    }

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
    }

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

    /** What a phone feels during so many seconds, told as often as this: how long it seems to have fallen. */
    private fun fallen(seconds: Double, every: Long = 20, force: (Double) -> Double): Long {
        val falls = Falls()
        for (now in 0 until (seconds * 1_000).toLong() step every) {
            falls.feel((force(now / 1_000.0) * SensorManager.GRAVITY_EARTH).toFloat(), every)
        }
        return falls.total
    }

    /** Lowered by twenty to thirty centimetres then stopped, in the hand, and put back up slowly: a few times win. */
    @Test fun weightless_lowered() {
        for ((strength, time) in listOf(0.6 to 0.25, 0.8 to 0.2, 1.0 to 0.2, 1.2 to 0.2, 1.4 to 0.15)) {
            for (every in listOf(5L, 10L, 20L)) {
                val total = fallen(5 * 1.5, every) {
                    val now = it % 1.5
                    abs(1 - if (now < 2 * time) strength * sin(PI * now / time) else 0.0)
                }
                assertTrue("$strength g for $time s, every $every ms: $total", total >= 300)
            }
        }
    }

    @Test fun weightless_walkingAndPuttingDown() {
        for (every in listOf(5L, 10L, 20L)) {
            val hand = Random(1)
            assertEquals("a walk of five minutes, every $every ms", 0, fallen(300.0, every) {
                1 + 0.3 * sin(2 * PI * 1.9 * it) + 0.1 * sin(2 * PI * 3.8 * it + 1) + (hand.nextDouble() - 0.5) * 0.1
            })
            assertEquals("put down twenty times, every $every ms", 0, fallen(30.0, every) {
                val now = it % 1.5
                val knock = now - 0.45
                abs(1 + if (knock < 0) -0.3 * sin(PI * now / 0.25) else 1.5 * exp(-knock / 0.03) * sin(2 * PI * 35 * knock))
            })
        }
    }

    @Test fun brightness() {
        shell("settings put system screen_brightness_mode 0")
        shell("settings put system screen_brightness 60")
        rest(500)
        play(16) { shell("settings put system screen_brightness 255") }
    }

    private fun brighten(value: Int) {
        shell("settings put system screen_brightness $value")
        rest(700)
    }

    /** The slider at its end tells 100 on some phones, not 255. */
    @Test fun brightness_onAPhoneThatKeepsSomeForTheSun() {
        shell("settings put system screen_brightness_mode 0")
        brighten(100)
        open(16)
        rest(1_000)
        assertFalse("already at its highest: nothing was turned up", hasWon(16))
        brighten(20)
        assertFalse(hasWon(16))
        brighten(100)
        assertWon(16)
    }

    @Test fun brightness_atItsHighestFromTheStart() {
        shell("settings put system screen_brightness_mode 0")
        brighten(255)
        open(16)
        rest(1_000)
        assertFalse(hasWon(16))
        brighten(120)
        brighten(255)
        assertWon(16)
    }

    @Test fun volumeUp() = play(17) {
        repeat(7) { instrumentation.sendKeyDownUpSync(KeyEvent.KEYCODE_VOLUME_UP) }
    }

    @Test fun numberButton() = play(19) { repeat(7) { tap(at(R.id.number)) } }

    @Test fun handsOff() = play(20) {
        rest(2_000)
        tap(at(R.id.button))
        assertTrue(filled() < 15)
        rest(12_500)
    }

    @Test fun stretchBar() = play(22) {
        val y = resources.displayMetrics.heightPixels * 0.75f
        val middle = resources.displayMetrics.widthPixels / 2f
        val second = MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT)
        fun fingers(gap: Float) = arrayOf(middle - gap to y, middle + gap to y)
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, middle - 150 to y)
        send(second, down, *fingers(150f))
        for (step in 1..30) {
            send(MotionEvent.ACTION_MOVE, down, *fingers(150f + step * 20))
            rest(10)
        }
        send(MotionEvent.ACTION_CANCEL, down, *fingers(750f))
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

    /** A note can be missed on a slow machine: as a player would, it is then played again after a mistake. */
    @Test fun melody() = play(26) {
        val squares = listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4)
        fun lit() = onScreen { squares.indexOfFirst { findViewById<View>(it).alpha == 1f } }
        fun listen(length: Int): List<Int> {
            val heard = mutableListOf<Int>()
            while (heard.size < length && waitUntil(3) { lit() >= 0 }) {
                heard += lit()
                waitUntil(1) { lit() < 0 }
            }
            return heard
        }
        val limit = SystemClock.uptimeMillis() + 90_000
        var guess = 0
        while (!hasWon(26) && SystemClock.uptimeMillis() < limit) {
            val length = 3 + filled() / 34
            val heard = listen(length).filter { it >= 0 }
            rest(700)
            if (heard.size == length) heard.forEach { tap(at(squares[it])) } else tap(at(squares[guess++ % 4]))
            rest(400)
        }
    }

    @Test fun gameAsleep() = play(29) {
        sleep(5_500)
    }

    private fun turnAirplaneMode(on: Boolean) {
        shell("cmd connectivity airplane-mode ${if (on) "enable" else "disable"}")
        assertTrue(waitUntil { android.provider.Settings.Global.getInt(context.contentResolver, android.provider.Settings.Global.AIRPLANE_MODE_ON, 0) == if (on) 1 else 0 })
    }

    /** Opens AirplaneMode on a phone in airplane mode or not, and leaves the phone out of it. */
    private fun fly(startsOn: Boolean, moves: AirplaneMode.() -> Unit) {
        turnAirplaneMode(startsOn)
        try {
            (open(30) as AirplaneMode).moves()
        } finally {
            shell("cmd statusbar collapse")
            turnAirplaneMode(false)
        }
    }

    @Test fun airplaneMode() = fly(startsOn = false) {
        turnAirplaneMode(true)
        assertWon(30)
    }

    @Test fun airplaneMode_inTheAirAlready() = fly(startsOn = true) {
        rest(1_500)
        assertEquals("it goes round", 0, filled())
        turnAirplaneMode(false)
        assertWon(30)
    }

    @Test fun airplaneMode_pushed() = fly(startsOn = false) {
        val plane = { onScreen { planeOnScreen } }
        val (x, y) = plane()
        repeat(3) { swipe(plane(), x + resources.displayMetrics.widthPixels * 0.7f to y) }
        assertTrue("it rolls", plane().first > x + 20)
        rest(3_000)
        assertEquals("and comes back", x, plane().first, 6f)
        assertEquals(0, filled())
        assertFalse(hasWon(30))
        turnAirplaneMode(true)
        assertWon(30)
    }

    /** The mode it started with is not that of the phone any more once the screen is made again. */
    @Test fun airplaneMode_madeAgain() {
        for (startsOn in listOf(false, true)) {
            fly(startsOn) {
                onScreen { recreate() }
                rest(1_000)
                assertFalse(hasWon(30))
                val again = shown()!!
                shell("cmd statusbar expand-settings")
                assertTrue(waitUntil { onScreen { !again.hasWindowFocus() } })
                turnAirplaneMode(!startsOn)
                rest(500)
                onScreen { again.recreate() }
                rest(1_000)
                shell("cmd statusbar collapse")
                assertWon(30)
            }
        }
    }

    /** It is seen going, even if the mode was put back at once in the quick settings. */
    @Test fun airplaneMode_changedTwice() = fly(startsOn = false) {
        shell("cmd statusbar expand-settings")
        assertTrue(waitUntil { onScreen { !hasWindowFocus() } })
        turnAirplaneMode(true)
        rest(500)
        turnAirplaneMode(false)
        rest(3_000)
        assertFalse("not behind the settings", hasWon(30))
        shell("cmd statusbar collapse")
        assertWon(30)
    }

    /** Changed twice while the game was left, nothing has changed: once more is enough. */
    @Test fun airplaneMode_changedElsewhere() = fly(startsOn = false) {
        val back = Intent(context, AirplaneMode::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        fun leave() {
            shell("input keyevent KEYCODE_HOME")
            assertTrue(waitUntil { shown() == null })
        }
        leave()
        turnAirplaneMode(true)
        turnAirplaneMode(false)
        context.startActivity(back)
        rest(2_500)
        assertFalse(hasWon(30))
        leave()
        turnAirplaneMode(true)
        context.startActivity(back)
        assertWon(30)
    }

    /** The menu of the phone cannot be reached from here: its two actions are called on what a long press selects. */
    @Test fun copyPaste() = play(31) {
        tap(at(R.id.piece), heldFor = 900)
        rest(500)
        val piece = onScreen { findViewById<TextView>(R.id.piece).run { hasSelection().also { onTextContextMenuItem(android.R.id.copy) } } }
        assertTrue("a long press selects the piece", piece)
        tap(at(R.id.frame))
        repeat(20) { if (!isFinishing) { onScreen { findViewById<TextView>(R.id.frame).onTextContextMenuItem(android.R.id.paste) }; rest(150) } }
    }

    @Test fun minuteStrike() = play(32) {
        waitForSecond(20)
        tap(at(R.id.button))
        assertTrue(!hasWon(32))
        waitForSecond(0)
        tap(at(R.id.button))
    }

    private fun waitForSecond(second: Long) {
        while (System.currentTimeMillis() / 1_000 % 60 != second) {
            rest(20)
        }
    }

    @Test fun goBack() = play(33) { repeat(5) { instrumentation.uiAutomation.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK); rest(400) } }

    @Test fun lyingBar() = play(34) {
        val (middle, y) = at(R.id.bar)
        val half = onScreen { findViewById<View>(R.id.bar).width } / 2f
        swipe(middle + half to y, middle to y)
        rest(600)
        assertEquals("let go halfway, the bar fills again", 100, filled())
        swipe(middle + half to y, middle - half to y)
    }

    @Test fun secretSignals() {
        assumeTrue("this phone does not vibrate", SecretSignals::class.java.isPlayableOn(context))
        play(35) {
            this as SecretSignals
            listen()
            tap(at(R.id.button), heldFor = if (message[0]) 60 else 500)
            assertEquals("a mistake wins nothing", 0, filled())
            repeat(3) {
                listen()
                message.forEach { long -> tap(at(R.id.button), heldFor = if (long) 500 else 60); rest(100) }
            }
        }
    }

    /** Only felt at first: once the clue was read, the button blinks along, as the clue says. */
    @Test fun secretSignals_afterTheClue() {
        assumeTrue("this phone does not vibrate", SecretSignals::class.java.isPlayableOn(context))
        (open(35) as SecretSignals).run {
            fun isLit() = onScreen { !listening && findViewById<View>(R.id.button).alpha == 1f }
            assertFalse("nothing is shown", waitUntil(2) { isLit() })
            onScreen { help(findViewById(R.id.help)) }
            press(R.id.yes)
            assertTrue("the button blinks", waitUntil(25) { isLit() })
            assertFalse(hasWon(35))
        }
    }

    private fun SecretSignals.listen() {
        val limit = SystemClock.uptimeMillis() + 8_000
        rest(50)
        while (!listening && SystemClock.uptimeMillis() < limit) {
            rest(20)
        }
    }

    /** The save goes by these ids. One may be added or moved, but never given to another level. */
    @Test fun theIdsAndTheirOrderAreThoseOfTheSaves() {
        val ids = listOf(
            1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 18, 19, 37, 17, 11, 13, 12, 16, 20, 90,
            23, 15, 34, 24, 26, 28, 22, 14, 74, 45, 42, 21, 70, 53, 31, 62, 27, 57, 33, 41,
            91, 25, 56, 63, 47, 30, 44, 32, 81, 50, 29, 59, 46, 52, 39, 54, 43, 68, 38, 58,
            79, 36, 40, 35, 65, 85, 92, 49, 64, 66, 75, 55, 80, 78, 97, 69, 61, 73, 96, 60,
            72, 88, 48, 83, 67, 84, 89, 51, 94, 77, 76, 86, 98, 82, 71, 95, 93, 87, 99, 100
        )
        assertEquals(ids, LEVELS.map { it.id })
    }

    @Test fun everyLevelOpens_andTheGameEnds() {
        LEVELS.filter { it.isPlayableOn(context) }.forEach { open(it.id) }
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
                instrumentation.waitForIdleSync()
                rest(1_500)
                val settings = shown()!!
                onScreen { settings.findViewById<ViewGroup>(R.id.looks).getChildAt(look.ordinal).performClick() }
                rest(1_000)
                assertEquals(look, Look.of(context))
                val level = open(8)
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

    private fun Activity.press(id: Int) = onScreen { findViewById<View>(id).performClick() }

    private fun forgetTokens() = listOf("tokens", "patience").forEach { context.getSharedPreferences(it, 0).edit().clear().commit() }

    @Test fun aTokenIsLentUntilTheLevelIsWon() {
        forgetTokens()
        open(1).run { press(R.id.skip); rest(500); press(R.id.yes); rest(1_500) }
        assertEquals(0, Tokens.left(context))
        assertTrue(!hasWon(1))
        assertEquals(LEVELS[1], Progress.current(context))
        shown()!!.run { press(R.id.skip); rest(500); assertTrue("no token, no way out", !onScreen { findViewById<View>(R.id.yes).isShown }) }
        open(Intent(context, LEVELS[0])).run { repeat(5) { tap(at(R.id.button)) } }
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
            rest(5_000)
            assertTrue("the game asks", onScreen { findViewById<View>(R.id.question).isShown })
            val before = filled()
            tap(at(R.id.no))
            assertTrue("the answer is not a move of the level", filled() >= before)
            press(R.id.skip); rest(500); press(R.id.yes); rest(1_500)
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
        level.press(R.id.skip)
        level.press(R.id.yes)
        assertEquals(Payment.FREE, Progress.skipped(context)[14])
        assertEquals(1, Tokens.left(context))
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
}
