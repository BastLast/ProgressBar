package com.bastlast.progressbar

import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorManager
import android.hardware.camera2.CameraManager
import android.os.SystemClock
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.TextView
import androidx.core.content.edit
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.children
import androidx.core.view.isVisible
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bastlast.progressbar.levels.AirplaneMode
import com.bastlast.progressbar.levels.Falls
import com.bastlast.progressbar.levels.Flashlight
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.LostPercent
import com.bastlast.progressbar.levels.NinetyNine
import com.bastlast.progressbar.levels.OneButton
import com.bastlast.progressbar.levels.SafeCracking
import com.bastlast.progressbar.levels.SafeLock
import com.bastlast.progressbar.levels.Scene
import com.bastlast.progressbar.levels.SecretSignals
import com.bastlast.progressbar.levels.WavingHand
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The levels won with the phone itself, its settings, its buttons, its keyboard or its home screen. Those that need it to be
 * moved, plugged in or put in the dark are played by scripts/play-sensors*.sh.
 */
@RunWith(AndroidJUnit4::class)
class PhoneLevelsTest : LevelPlayer() {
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

    /** The brighter the screen can get in the sun, the less the end of the slider tells: it may stay under 80. */
    @Test fun brightness_onAPhoneThatKeepsMostForTheSun() {
        shell("settings put system screen_brightness_mode 0")
        for (highest in listOf(64, 40)) {
            for (start in listOf(2, highest / 3, highest)) {
                brighten(start)
                open(16)
                rest(1_000)
                assertFalse("from $start to $highest: nothing was turned up", hasWon(16))
                if (start == highest) brighten(highest / 2)
                assertFalse("from $start to $highest: turned down", hasWon(16))
                brighten(highest)
                assertWon(16)
            }
        }
    }

    /** As on the Pixel 11 Pro of a player, then on a phone that would tell even less: to one end, then to the other. */
    @Test fun brightness_fromOneEndToTheOther() {
        shell("settings put system screen_brightness_mode 0")
        for (highest in listOf(64, 15)) {
            brighten(highest)
            open(16)
            rest(1_000)
            assertFalse("$highest: nothing was turned up", hasWon(16))
            brighten(1)
            assertFalse("$highest: turned down", hasWon(16))
            brighten(highest)
            assertWon(16)
        }
    }

    @Test fun brightness_darkAndLeftAlone() {
        shell("settings put system screen_brightness_mode 0")
        for (dark in listOf(1, 5)) {
            brighten(dark)
            open(16)
            rest(2_000)
            assertFalse("$dark: nothing was turned up", hasWon(16))
        }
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

    @Test fun goBack() = play(33) { repeat(3) { instrumentation.uiAutomation.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK); rest(400) } }

    @Test fun secretSignals() {
        assumeTrue("this phone does not vibrate", SecretSignals::class.java.isPlayableOn(context))
        play(35) {
            this as SecretSignals
            listen()
            pulse(at(R.id.button), lasts = if (message[0]) 60 else 500)
            assertEquals("a mistake wins nothing", 0, filled())
            repeat(3) {
                listen()
                message.forEach { long -> pulse(at(R.id.button), lasts = if (long) 500 else 60); rest(100) }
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
            click(R.id.yes)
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

    /** Android shows its own bars when it pleases: nobody pulled anything. */
    @Test fun hiddenBar_thoseOfAndroidAreNot() = mistake(42, highest = 100) {
        for (wait in listOf(200L, 900L, 1_500L)) {
            rest(wait)
            onScreen { WindowCompat.getInsetsController(window, window.decorView).show(WindowInsetsCompat.Type.statusBars()) }
            rest(600)
            onScreen { WindowCompat.getInsetsController(window, window.decorView).hide(WindowInsetsCompat.Type.statusBars()) }
        }
    }

    /** Home shows the bars of the system too, but does not find them. */
    @Test fun hiddenBar_leavingIsNoAnswer() {
        open(42).run {
            shell("input keyevent KEYCODE_HOME")
            rest(1_500)
        }
        assertTrue(!hasWon(42))
    }

    /** Whichever way it was, and it is switched off again by the level. */
    @Test fun flashlight() = play(69) {
        rest(800)
        onScreen { (this as Flashlight).lamps.run { onTorchModeChanged("0", false); onTorchModeChanged("0", true) } }
    }

    /** Laid on each of its faces. */
    @Test fun sixFaces() = play(66) {
        for ((x, y, z) in listOf(Triple(0f, 0f, 1f), Triple(1f, 0f, 0f), Triple(0f, 1f, 0f), Triple(-1f, 0f, 0f), Triple(0f, -1f, 0f), Triple(0f, 0f, -1f))) {
            lay(1_500, x * 9.8f, y * 9.8f, z * 9.8f)
        }
    }

    /** The phone itself may have stood on a face while the level opened: that one is not for who lays it flat. */
    @Test fun sixFaces_flatOnly() = open(66).run {
        lay(200, 0f, 0f, 9.8f)
        val before = filled()
        lay(4_000, 0f, 0f, 9.8f)
        assertTrue("$before, then ${filled()}", before <= 33 && filled() <= before + 17)
        assertFalse(hasWon(66))
    }

    /** Lifted to the ear, held there, then taken away. Not as the emulator stands by itself: it would not have turned. */
    @Test fun phoneCall() = play(61) {
        lay(1_000, 0f, 5f, 8f)
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        lay(9_000, 1f, 9.6f, -1f)
        feel(0f, 8f, 0f, Sensor.TYPE_PROXIMITY)
    }

    /** Where the sensor feels nothing, the way it is held is enough; where it always feels something, so is bringing it back. */
    @Test fun phoneCall_withoutTheSensor() = play(61) {
        lay(1_000, 0f, 5f, 8f)
        // On its end, as at the ear, and not on its side as one plays
        lay(9_000, 9.6f, 1f, -1f)
        lay(1_500, 0f, 5f, 8f)
    }

    @Test fun phoneCall_sensorStuck() = play(61) {
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        repeat(210) { feel(0f, 5f, 8f) }
        lay(9_000, 1f, 9.6f, -1f)
        lay(1_500, 0f, 5f, 8f)
    }

    /** A hand on that of each passenger, for a moment. */
    @Test fun wavingHand() = play(21) {
        val train = this as WavingHand
        repeat(5) { window ->
            waitUntil { onScreen { train.isAwaited } }
            press(onScreen { train.pane(window) }.let { on(it.x, it.y) }, heldFor = 1_100)
        }
    }

    /** One wave is for all of them; the sensor has to have seen nothing before. */
    @Test fun wavingHand_over() = play(21) {
        feel(0f, 8f, 0f, Sensor.TYPE_PROXIMITY)
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
    }

    /** And a sensor that has always seen something is no wave. */
    @Test fun wavingHand_tapping() = mistake(21) {
        // As if the one of this phone had not told anything yet
        feel(0f, 8f, 0f, Sensor.TYPE_PROXIMITY)
        onScreen { (this as WavingHand).covered = null }
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        waitUntil { onScreen { (this as WavingHand).isAwaited } }
        repeat(4) { press(onScreen { (this as WavingHand).pane(0) }.let { on(it.x, it.y) }) }
    }

    /** A hand over the screen of a phone that lies there is no ear. */
    @Test fun phoneCall_coveredOnly() = mistake(61) {
        lay(1_000, 0f, 0f, 9.8f)
        feel(0f, 0f, 0f, Sensor.TYPE_PROXIMITY)
        lay(5_000, 0f, 0f, 9.8f)
    }

    /** For so long in the time of the drawing, which goes more slowly on a busy machine. */
    private fun Activity.lay(milliseconds: Long, x: Float, y: Float, z: Float) {
        val scene = onScreen { findViewById<ViewGroup>(R.id.level).children.filterIsInstance<Scene>().first() }
        val end = onScreen { scene.time } + milliseconds / 1_000f
        val limit = SystemClock.uptimeMillis() + 60_000
        while (onScreen { scene.time } < end && SystemClock.uptimeMillis() < limit && !isFinishing) {
            feel(x, y, z)
            rest(15)
        }
    }

    /** Another app holds the camera, or the battery is low: the level gives way, without costing anything. */
    @Test fun flashlight_withoutLamp() {
        val level = open(69) as Flashlight
        onScreen { context.getSystemService(CameraManager::class.java).cameraIdList.forEach(level.lamps::onTorchModeUnavailable) }
        rest(2_000)
        assertFalse(level.isFinishing)
        val limit = SystemClock.uptimeMillis() + 40_000
        while (!level.isFinishing && SystemClock.uptimeMillis() < limit) rest(100)
        assertEquals(Payment.FREE, Progress.skipped(context)[69])
        assertFalse(hasWon(69))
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

    /** However slow the phone is. */
    private fun await(isDone: () -> Boolean) {
        val limit = SystemClock.uptimeMillis() + 8_000
        while (!isDone() && SystemClock.uptimeMillis() < limit) rest(50)
        assertTrue(isDone())
    }

    private fun shortcuts() = ShortcutManagerCompat.getDynamicShortcuts(context)

    /** As the home screen does with what the level gave it. */
    @Test fun appShortcut() {
        open(83)
        context.startActivities(shortcuts().single().intents.onEach { it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
        assertWon(83)
        // Nothing is left on the icon
        await { shortcuts().isEmpty() }
    }

    /** Up to 2.4.0 the class had another name, which the shortcuts already on a phone still ask for. */
    @Test fun appShortcut_fromAnOldShortcut() {
        open(83)
        context.startActivity(Intent("com.bastlast.progressbar.PRESSED").setClassName(context, "com.bastlast.progressbar.levels.Level83").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        assertWon(83)
    }

    @Test fun appShortcut_pressingTheDrawing() = mistake(83) {
        press(on(0f, 96f), heldFor = 800)
        rest(1_300)
        press(on(0f, 96f))
        instrumentation.runOnMainSync { recreate() }
        rest(1_000)
        assertEquals(1, shortcuts().size)
    }

    @Test fun appShortcut_passedOver() {
        context.getSharedPreferences("tokens", 0).edit().clear().commit()
        open(83).run {
            onScreen { (this as Level).skip(findViewById(R.id.skip)) }
            await { onScreen { findViewById<View>(R.id.question).isVisible } }
            rest(1_000)
            press(at(R.id.yes))
        }
        await { 83 in Progress.skipped(context) }
        await { shortcuts().isEmpty() }
    }

    @Before fun forgetNinetyNine() = context.getSharedPreferences("level99", Context.MODE_PRIVATE).edit(commit = true) { clear() }

    /**
     * A hand that knows nothing: it turns from side to side, trembling, stops where it feels the notch, and comes back
     * more slowly when it went past it. [turn] turns the phone, and tells how many bolts are drawn and whether it is on
     * a notch.
     */
    private fun crack(speed: Float, trembling: Float, start: Float, seconds: Int, random: Random, turn: (angle: Float) -> Pair<Int, Boolean>): Boolean {
        var x = start
        var way = 1
        var pace = speed
        var bolts = 0
        var stopped = 0f
        repeat(seconds * 60) { frame ->
            val time = frame / 60f
            val (drawn, isOn) = turn(x + (sin(time * 38) * 0.4f + sin(time * 4) * 0.6f) * trembling + random.nextFloat() * 0.6f - 0.3f)
            if (drawn == 3) return true
            if (drawn > bolts) {
                bolts = drawn
                pace = speed
                way = -way
            }
            if (isOn) {
                stopped = 0.35f
            } else if (stopped > 0) {
                stopped -= 1 / 60f
                if (stopped <= 0) {
                    way = -way
                    pace = maxOf(4f, pace * 0.6f)
                }
            } else {
                x += way * pace / 60
                if ((x - start) * way > 24) way = -way
            }
        }
        return false
    }

    /** By the clock of the lock alone: many hands in an instant. */
    @Test fun safeCracking_anyHand() {
        for ((speed, trembling, start) in listOf(Triple(8f, 0f, 0f), Triple(20f, 1f, 0f), Triple(60f, 1f, 0f), Triple(20f, 2.5f, 0f), Triple(20f, 1f, 90f), Triple(20f, 1f, -180f))) {
            for (seed in 1..40) {
                val lock = SafeLock(Random(seed))
                val isOpen = crack(speed, trembling, start, 90, Random(seed)) {
                    lock.turn(it, 1 / 60f)
                    lock.drawn to lock.isOn
                }
                assertTrue("$speed degrees a second, trembling $trembling, from $start, seed $seed", isOpen)
            }
        }
    }

    @Test fun safeCracking_neverStopping() {
        val hands = mapOf<String, (Float) -> Float>(
            "held still" to { sin(it * 30) * 0.6f + sin(it * 2) * 0.6f },
            "from side to side" to { asin(sin(it)) * 2 / PI.toFloat() * 25 },
            "from side to side, fast" to { sin(it * 6) * 25 },
            "round and round" to { it * 40 }
        )
        for ((name, hand) in hands) {
            for (seed in 1..40) {
                val lock = SafeLock(Random(seed))
                repeat(30 * 60) { lock.turn(hand(it / 60f), 1 / 60f) }
                assertFalse("$name, seed $seed", lock.isOpen)
            }
        }
    }

    @Test fun safeCracking_pastTheNotch() {
        val lock = SafeLock(Random(1))
        fun hold(angle: Float, frames: Int) = repeat(frames) { lock.turn(angle, 1 / 60f) }
        val notch = lock.notches[0]
        hold(0f, 60)
        hold(notch * 2.2f, 90)
        assertEquals(0, lock.drawn)
        hold(notch, 72)
        assertEquals(1, lock.drawn)
        assertTrue("on the other side", lock.notches[0] * lock.notches[1] < 0 && lock.notches[1] * lock.notches[2] < 0)
        // Settled elsewhere, the rest is at hand there
        hold(100f, 240)
        assertEquals(100f, lock.middle, 1f)
        hold(100 + lock.notches[1], 72)
        assertEquals(2, lock.drawn)
    }

    /** Without the real sensors, which would say otherwise. */
    private fun SafeCracking.letGo() = onScreen { getSystemService(SensorManager::class.java).unregisterListener(this) }

    @Test fun safeCracking() = winInItsTime(89) {
        this as SafeCracking
        letGo()
        val opened = crack(20f, 1f, 0f, 60, Random(1)) {
            rest(12)
            onScreen {
                angle = it
                lock.drawn to lock.isOn
            }
        }
        assertTrue(opened)
    }

    @Test fun safeCracking_withAFinger() = mistakeInItsTime(89) {
        (this as SafeCracking).letGo()
        repeat(3) { drag(0f to 70f, 52f to 122f, 0f to 174f, -52f to 122f) }
        live(2_000)
    }

    /** The bar fills, then its last percent runs away. */
    private fun fled(): NinetyNine = (start(99) as NinetyNine).also { level ->
        assertTrue(waitUntil(40) { onScreen { level.phase } == NinetyNine.Phase.GONE })
        assertEquals(99, level.filled())
        assertEquals(LostPercent.FLED, LostPercent.of(context))
    }

    private fun levelOne() = open(Intent(context, OneButton::class.java)) as OneButton

    /** Not right on it: it is small. */
    private fun OneButton.touchTheGuest() = press(on(reach - 58, -50f))

    /** By the list of levels, as anyone goes there. */
    @Test fun ninetyNine_throughLevelOne() {
        // Another test may have left this level without winning it
        context.getSharedPreferences("achievements", Context.MODE_PRIVATE).edit(commit = true) { clear() }
        fled().run { onScreen { finish() } }
        open(Intent(context, LevelChoice::class.java)).let { list -> onScreen { list.findViewById<ViewGroup>(R.id.levels).getChildAt(0).performClick() } }
        assertTrue(waitUntil { shown() is OneButton })
        rest(1_000)
        (shown() as OneButton).run {
            assertNotNull(onScreen { guest })
            touchTheGuest()
        }
        assertWon(99)
        assertEquals(LostPercent.HOME, LostPercent.of(context))
        assertEquals("fetching it is no defeat", 0, Achievements.steps(context, Achievement.REMATCH))
        // All is as new
        assertNull(levelOne().let { onScreen { it.guest } })
    }

    /** What is written down is all that a killed game keeps. */
    @Test fun ninetyNine_outlivesTheGame() {
        fled()
        val again = open(Intent(context, NinetyNine::class.java)) as NinetyNine
        assertEquals("not the whole story again", NinetyNine.Phase.GONE, onScreen { again.phase })
        assertEquals(99, again.filled())
        again.live(2_000)
        assertFalse("coming back is not enough", hasWon(99))
        // Killed as it was caught: it is on its way
        LostPercent.write(context, LostPercent.CAUGHT)
        assertNull(levelOne().let { onScreen { it.guest } })
        open(Intent(context, NinetyNine::class.java))
        assertWon(99)
        assertEquals(LostPercent.HOME, LostPercent.of(context))
    }

    @Test fun ninetyNine_theDoorIsLocked() {
        val level = fled()
        assertFalse(onScreen { level.isAjar })
        repeat(5) {
            press(onScreen { level.doorAt }.let { level.on(it.first, it.second) })
            press(onScreen { level.holeAt }.let { level.on(it.first, it.second) })
        }
        // Neither a screen made again nor another look is a way in
        onScreen { level.recreate() }
        rest(2_000)
        Look.choose(context, Look.FULL)
        shown()!!.let { again -> onScreen { again.recreate() } }
        rest(2_500)
        Look.choose(context, Look.COLOUR)
        assertEquals(NinetyNine.Phase.GONE, (shown() as NinetyNine).let { level -> onScreen { level.phase } })
        assertEquals(99, shown()!!.filled())
        assertFalse(hasWon(99))
    }

    @Test fun ninetyNine_levelOneIsNotFullWithIt() {
        LostPercent.write(context, LostPercent.FLED)
        open(1).run {
            assertNotNull(onScreen { (this as OneButton).guest })
            repeat(8) { press(at(R.id.button)); rest(250) }
            assertTrue("${filled()}", filled() in 85..97)
        }
        assertFalse(hasWon(1))
        assertEquals("it is still there", LostPercent.FLED, LostPercent.of(context))
        assertNull("not in the HARDCORE mode", (open(Mode.PRACTICE.open(context, OneButton::class.java)) as OneButton).let { onScreen { it.guest } })
    }

    /** The finger that goes for it must not find "Skip this level" there. */
    @Test fun ninetyNine_theCluesLeaveRoomForIt() {
        LostPercent.write(context, LostPercent.FLED)
        open(1).run {
            repeat(2) { onScreen { (this as OneButton).help(findViewById(R.id.help)); findViewById<android.view.View>(R.id.yes).performClick() } }
            rest(700)
            val (clues, its) = onScreen { listOf<android.view.View>(findViewById(R.id.hints), (this as OneButton).guest!!).map { view -> android.graphics.Rect().also(view::getGlobalVisibleRect) } }
            assertTrue("$clues and $its", clues.right <= its.centerX() - its.width() / 3)
            (this as OneButton).touchTheGuest()
        }
        assertTrue("it is caught, and no level passed over", waitUntil { LostPercent.of(context) != LostPercent.FLED })
        assertWon(99)
    }
}
