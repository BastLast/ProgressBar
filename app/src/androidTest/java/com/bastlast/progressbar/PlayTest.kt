package com.bastlast.progressbar

import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.content.Intent
import android.graphics.Rect
import android.os.SystemClock
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.ProgressBar
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.runner.lifecycle.ActivityLifecycleMonitorRegistry
import androidx.test.runner.lifecycle.Stage
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level17
import com.bastlast.progressbar.levels.Level35
import com.bastlast.progressbar.levels.isPlayableOn
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Plays the levels as a player would, with real touches. The levels played with sensors or the plug are
 * played by scripts/play-sensors.sh, which moves the simulated phone.
 */
@RunWith(AndroidJUnit4::class)
class PlayTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext

    private fun open(level: Int): Activity {
        context.openFileOutput("save", 0).use { it.write(level.toString().toByteArray()) }
        val intent = Progress.screenOf(context, level).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        context.startActivity(intent)
        val limit = SystemClock.uptimeMillis() + 10_000
        while (SystemClock.uptimeMillis() < limit) {
            rest(100)
            shown()?.takeIf { it.componentName == intent.component }?.let { return it.also { rest(500) } }
        }
        throw AssertionError("level $level did not open")
    }

    private fun shown(): Activity? = onScreen {
        ActivityLifecycleMonitorRegistry.getInstance().getActivitiesInStage(Stage.RESUMED).firstOrNull()
    }

    private fun rest(milliseconds: Long) = SystemClock.sleep(milliseconds)

    private fun shell(command: String) {
        instrumentation.uiAutomation.executeShellCommand(command).close()
    }

    private fun <T> onScreen(read: () -> T): T {
        var value: T? = null
        instrumentation.runOnMainSync { value = read() }
        @Suppress("UNCHECKED_CAST")
        return value as T
    }

    private fun Activity.filled() = onScreen { findViewById<ProgressBar>(R.id.bar).progress }

    private fun Activity.at(id: Int): Pair<Float, Float> = onScreen {
        val area = Rect()
        val place = IntArray(2)
        findViewById<View>(id).let {
            it.getLocationOnScreen(place)
            area.set(place[0], place[1], place[0] + it.width, place[1] + it.height)
        }
        area.exactCenterX() to area.exactCenterY()
    }

    private fun send(action: Int, down: Long, vararg fingers: Pair<Float, Float>) {
        val properties = Array(fingers.size) { MotionEvent.PointerProperties().apply { id = it; toolType = MotionEvent.TOOL_TYPE_FINGER } }
        val places = Array(fingers.size) { MotionEvent.PointerCoords().apply { x = fingers[it].first; y = fingers[it].second; pressure = 1f; size = 1f } }
        val event = MotionEvent.obtain(down, SystemClock.uptimeMillis(), action, fingers.size, properties, places, 0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0)
        instrumentation.uiAutomation.injectInputEvent(event, true)
        event.recycle()
    }

    private fun tap(place: Pair<Float, Float>, heldFor: Long = 0) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        rest(heldFor)
        send(MotionEvent.ACTION_UP, down, place)
        instrumentation.waitForIdleSync()
    }

    private fun swipe(from: Pair<Float, Float>, to: Pair<Float, Float>) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, from)
        for (step in 1..8) {
            send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / 8 to from.second + (to.second - from.second) * step / 8)
            rest(8)
        }
        send(MotionEvent.ACTION_UP, down, to)
        rest(120)
    }

    private fun Activity.swipeAcross(toTheRight: Boolean) {
        val y = resources.displayMetrics.heightPixels * 0.8f
        val left = resources.displayMetrics.widthPixels * 0.3f to y
        val right = resources.displayMetrics.widthPixels * 0.7f to y
        if (toTheRight) swipe(left, right) else swipe(right, left)
    }

    private fun assertWon(level: Int) {
        val limit = SystemClock.uptimeMillis() + 4_000
        while (Progress.reached(context) != level + 1 && SystemClock.uptimeMillis() < limit) {
            rest(50)
        }
        assertEquals("level $level", level + 1, Progress.reached(context))
    }

    private fun play(level: Int, moves: Activity.() -> Unit) {
        open(level).moves()
        assertWon(level)
    }

    @Test fun level01() = play(1) { repeat(5) { tap(at(R.id.button)) } }

    @Test fun level02() = play(2) { repeat(4) { tap(at(R.id.left)); tap(at(R.id.right)) } }

    @Test fun level03() = play(3) { repeat(7) { tap(at(R.id.button)); rest(1_100) } }

    @Test fun level03_tooFast() {
        open(3).run {
            repeat(4) { tap(at(R.id.button)) }
            assertTrue(filled() <= 20)
        }
    }

    @Test fun level04() = play(4) { repeat(5) { swipeAcross(true); rest(200) } }

    @Test fun level05() = play(5) { at(R.id.button).let { button -> repeat(60) { if (!isFinishing) tap(button) } } }

    @Test fun level07() = play(7) { tap(at(R.id.number42)); tap(at(R.id.number29)); tap(at(R.id.number29)) }

    @Test fun level08() = play(8) {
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

    @Test fun level09() = play(9) { repeat(25) { if (!isFinishing) tap(at(R.id.button)) } }

    @Test fun level10() = play(10) { repeat(6) { swipeAcross(it % 2 == 0) } }

    @Test fun level12() = play(12) { tap(at(R.id.button), heldFor = 3_600) }

    /** Turns each digit all the way round and keeps the place where the bar was the fullest. */
    @Test fun level13() = play(13) {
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

    @Test fun level15() = play(15) { repeat(5) { if (!isFinishing) { tap(at(R.id.right)); repeat(2) { if (!isFinishing) tap(at(R.id.left)) } } } }

    @Test fun level16() {
        shell("settings put system screen_brightness_mode 0")
        shell("settings put system screen_brightness 60")
        rest(500)
        play(16) { shell("settings put system screen_brightness 255") }
    }

    @Test fun level17() = play(17) {
        repeat(7) { instrumentation.sendKeyDownUpSync(KeyEvent.KEYCODE_VOLUME_UP) }
    }

    @Test fun level19() = play(19) { repeat(7) { tap(at(R.id.number)) } }

    @Test fun level20() = play(20) {
        rest(2_000)
        tap(at(R.id.button))
        assertTrue(filled() < 15)
        rest(12_500)
    }

    @Test fun level22() = play(22) {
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

    @Test fun level24() = play(24) {
        val left = at(R.id.left)
        val right = at(R.id.right)
        tap(left, heldFor = 800)
        assertEquals(0, filled())
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, left)
        send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), down, left, right)
        rest(2_500)
        send(MotionEvent.ACTION_CANCEL, down, left, right)
    }

    @Test fun level26() = play(26) {
        val squares = listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4)
        for (length in 3..5) {
            val heard = mutableListOf<Int>()
            var lit = -1
            val limit = SystemClock.uptimeMillis() + 8_000
            while (heard.size < length && SystemClock.uptimeMillis() < limit) {
                val now = onScreen { squares.indexOfFirst { findViewById<View>(it).alpha == 1f } }
                if (now >= 0 && lit < 0) heard += now
                lit = now
                rest(15)
            }
            rest(700)
            heard.forEach { tap(at(squares[it])) }
            rest(if (length < 5) 450 else 0)
        }
    }

    @Test fun level29() = play(29) {
        shell("input keyevent KEYCODE_SLEEP")
        rest(6_500)
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
    }

    @Test fun level30() {
        shell("cmd connectivity airplane-mode disable")
        rest(1_000)
        try {
            play(30) { shell("cmd connectivity airplane-mode enable") }
            rest(800)
        } finally {
            shell("cmd connectivity airplane-mode disable")
        }
    }

    /** The menu of the phone cannot be reached from here: its two actions are called on what a long press selects. */
    @Test fun level31() = play(31) {
        tap(at(R.id.piece), heldFor = 900)
        rest(500)
        val piece = onScreen { findViewById<TextView>(R.id.piece).run { hasSelection().also { onTextContextMenuItem(android.R.id.copy) } } }
        assertTrue("a long press selects the piece", piece)
        tap(at(R.id.frame))
        repeat(20) { if (!isFinishing) { onScreen { findViewById<TextView>(R.id.frame).onTextContextMenuItem(android.R.id.paste) }; rest(150) } }
    }

    @Test fun level32() = play(32) {
        waitForSecond(20)
        tap(at(R.id.button))
        assertEquals(32, Progress.reached(context))
        waitForSecond(0)
        tap(at(R.id.button))
    }

    private fun waitForSecond(second: Long) {
        while (System.currentTimeMillis() / 1_000 % 60 != second) {
            rest(20)
        }
    }

    @Test fun level33() = play(33) { repeat(5) { instrumentation.uiAutomation.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK); rest(400) } }

    @Test fun level33_canBeLeft() {
        open(33).run {
            tap(at(R.id.way_out))
            rest(500)
            assertTrue(isFinishing)
        }
        assertEquals(33, Progress.reached(context))
    }

    @Test fun level34() = play(34) {
        val (middle, y) = at(R.id.bar)
        val half = onScreen { findViewById<View>(R.id.bar).width } / 2f
        swipe(middle + half to y, middle to y)
        rest(600)
        assertEquals("let go halfway, the bar fills again", 100, filled())
        swipe(middle + half to y, middle - half to y)
    }

    @Test fun level35() {
        assumeTrue("this phone does not vibrate", Level35::class.java.isPlayableOn(context))
        play(35) {
            this as Level35
            listen()
            tap(at(R.id.button), heldFor = if (message[0]) 60 else 500)
            assertEquals("a mistake wins nothing", 0, filled())
            repeat(3) {
                listen()
                message.forEach { long -> tap(at(R.id.button), heldFor = if (long) 500 else 60); rest(100) }
            }
        }
    }

    private fun Level35.listen() {
        val limit = SystemClock.uptimeMillis() + 8_000
        rest(50)
        while (!listening && SystemClock.uptimeMillis() < limit) {
            rest(20)
        }
    }

    @Test fun everyLevelOpens_andTheGameEnds() {
        for (level in 1..LEVELS.size + 1) {
            val opened = open(level).javaClass
            assertEquals(Progress.screenOf(context, level).component?.className, opened.name)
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

    @Test fun playingAnOldLevelAgainKeepsTheLaterOnes() {
        Progress.unlock(context, 1)
        open(12)
        Progress.unlock(context, 3)
        assertEquals(12, Progress.reached(context))
    }

    @Test fun aLevelCanBeSkipped() = play(6) { onScreen { findViewById<View>(R.id.help).performClick(); (this as com.bastlast.progressbar.levels.Level).skip(findViewById(R.id.hint)) } }

    @Test fun aSaveOfTheOldVersionGoesOnWithTheNewLevels() {
        context.openFileOutput("save", 0).use { it.write("17".toByteArray()) }
        assertEquals(Level17::class.java.name, Progress.screenOf(context, Progress.reached(context)).component?.className)
    }
}
