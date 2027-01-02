package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.graphics.Rect
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.View
import android.widget.ProgressBar
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.runner.lifecycle.ActivityLifecycleMonitorRegistry
import androidx.test.runner.lifecycle.Stage
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.id
import org.junit.Assert.assertTrue

/** What a player does, with real touches. */
abstract class Player {
    protected val instrumentation = InstrumentationRegistry.getInstrumentation()
    protected val context = instrumentation.targetContext

    /** The first time a game takes the whole screen, Android says so over it, and takes the touches. */
    init {
        shell("settings put secure immersive_mode_confirmations confirmed")
    }

    /** Opens a level by its id, which is not the number it shows, as a player who has won all those before it. */
    protected fun open(id: Int): Activity {
        val level = LEVELS.first { it.id == id }
        reach(level)
        return open(Intent(context, level))
    }

    protected fun reach(level: Class<out Level>?) {
        listOf("save", "skipped").forEach(context::deleteFile)
        val won = LEVELS.takeWhile { it != level }.joinToString(",") { it.id.toString() }
        // Nothing covers the game: the offer to keep the achievements is behind
        context.getSharedPreferences("achievements", 0).edit().putBoolean("offered", true).commit()
        context.openFileOutput("done", 0).use { it.write(won.toByteArray()) }
    }

    protected fun open(intent: Intent): Activity {
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
        val limit = SystemClock.uptimeMillis() + 30_000
        var patience = SystemClock.uptimeMillis() + 5_000
        while (SystemClock.uptimeMillis() < limit) {
            rest(100)
            // The notifications, which an earlier test pulled down, would cover all those that follow
            if (SystemClock.uptimeMillis() > patience) {
                shell("cmd statusbar collapse")
                // A level won a moment ago may have opened the next one over this one
                if (shown().let { it != null && it.componentName != intent.component }) context.startActivity(intent)
                patience += 5_000
            }
            // Until its window has the focus, touches go to the one before
            // Every screen of the game lies on its side: one still upright is about to be made again
            val screen = shown()?.takeIf { it.componentName == intent.component && onScreen { it.hasWindowFocus() && it.window.decorView.run { width > height } } } ?: continue
            screen.comeIn()
            // A phone that turns to its side meanwhile makes the screen again: the first one is no more
            if (shown() === screen && !screen.isDestroyed) return screen
            // A simulated phone may stand as a level asks: won by itself, it has opened all the same
            if (screen is Level && screen.javaClass.id in Progress.won(context) && shown() !== screen && !screen.isChangingConfigurations) return screen
        }
        throw AssertionError("${intent.component?.shortClassName} did not open")
    }

    /** The bar grows as a level comes in: until it has, nothing is measured on it where it will be. */
    private fun Activity.comeIn() {
        rest(500)
        waitUntil(5) { onScreen { findViewById<View>(R.id.bar)?.let { it.isLaidOut && it.scaleX == 1f } ?: true } }
    }

    protected fun shown(): Activity? = onScreen {
        ActivityLifecycleMonitorRegistry.getInstance().getActivitiesInStage(Stage.RESUMED).firstOrNull()
    }

    protected fun rest(milliseconds: Long) = SystemClock.sleep(milliseconds)

    /** Waits for something to be, however slow the machine, and tells whether it came. */
    protected fun waitUntil(seconds: Int = 20, isTrue: () -> Boolean): Boolean {
        val limit = SystemClock.uptimeMillis() + seconds * 1_000
        while (!isTrue()) {
            if (SystemClock.uptimeMillis() > limit) return false
            rest(50)
        }
        return true
    }

    /** Puts the phone to sleep, for as long as asked once the game has really stopped, then wakes it up. */
    protected fun Activity.sleep(milliseconds: Long) {
        shell("input keyevent KEYCODE_SLEEP")
        assertTrue("asleep", waitUntil { onScreen { ActivityLifecycleMonitorRegistry.getInstance().getLifecycleStageOf(this) } == Stage.STOPPED })
        rest(milliseconds)
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
    }

    /** What a press does, without a touch. */
    protected fun Activity.click(id: Int) = onScreen { findViewById<View>(id).performClick() }

    protected fun shell(command: String) {
        instrumentation.uiAutomation.executeShellCommand(command).close()
    }

    protected fun <T> onScreen(read: () -> T): T {
        var value: T? = null
        instrumentation.runOnMainSync { value = read() }
        @Suppress("UNCHECKED_CAST")
        return value as T
    }

    protected fun Activity.filled() = onScreen { findViewById<ProgressBar>(R.id.bar).progress }

    protected fun Activity.at(id: Int): Pair<Float, Float> = onScreen {
        val area = Rect()
        val place = IntArray(2)
        findViewById<View>(id).let {
            it.getLocationOnScreen(place)
            area.set(place[0], place[1], place[0] + it.width, place[1] + it.height)
        }
        area.exactCenterX() to area.exactCenterY()
    }

    protected fun send(action: Int, down: Long, vararg fingers: Pair<Float, Float>) = send(action, down, SystemClock.uptimeMillis(), *fingers)

    /** A touch of that very instant, even if it is only told now. */
    protected fun send(action: Int, down: Long, at: Long, vararg fingers: Pair<Float, Float>) {
        val properties = Array(fingers.size) { MotionEvent.PointerProperties().apply { id = it; toolType = MotionEvent.TOOL_TYPE_FINGER } }
        val places = Array(fingers.size) { MotionEvent.PointerCoords().apply { x = fingers[it].first; y = fingers[it].second; pressure = 1f; size = 1f } }
        val event = MotionEvent.obtain(down, at, action, fingers.size, properties, places, 0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0)
        val isHeard = instrumentation.uiAutomation.injectInputEvent(event, true)
        // Android refuses every new touch after a test that was stopped with its fingers on the screen
        if (!isHeard && action == MotionEvent.ACTION_DOWN) {
            liftAll()
            instrumentation.uiAutomation.injectInputEvent(event, true)
        }
        event.recycle()
    }

    /** Takes away the one or two fingers that Android may still believe down. */
    private fun liftAll() {
        for (count in 1..2) {
            val now = SystemClock.uptimeMillis()
            val properties = Array(count) { MotionEvent.PointerProperties().apply { id = it; toolType = MotionEvent.TOOL_TYPE_FINGER } }
            val places = Array(count) { MotionEvent.PointerCoords().apply { x = 1f; y = 1f; pressure = 1f; size = 1f } }
            val event = MotionEvent.obtain(now, now, MotionEvent.ACTION_CANCEL, count, properties, places, 0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0)
            instrumentation.uiAutomation.injectInputEvent(event, true)
            event.recycle()
        }
    }

    protected fun tap(place: Pair<Float, Float>, heldFor: Long = 0) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        rest(heldFor)
        send(MotionEvent.ACTION_UP, down, place)
        letItAnswer()
    }

    /** Until the click that follows a touch has been done: not until the screen is still, which a drawing that lives never is. */
    protected fun letItAnswer() {
        rest(30)
        onScreen { }
    }

    /** Holds until something happens, however slow the machine. */
    protected fun hold(place: Pair<Float, Float>, seconds: Int = 20, until: () -> Boolean) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        waitUntil(seconds, until)
        send(MotionEvent.ACTION_UP, down, place)
    }

    protected fun swipe(from: Pair<Float, Float>, to: Pair<Float, Float>) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, from)
        for (step in 1..8) {
            send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / 8 to from.second + (to.second - from.second) * step / 8)
            rest(8)
        }
        send(MotionEvent.ACTION_UP, down, to)
        rest(120)
    }

    protected fun Activity.swipeAcross(toTheRight: Boolean) {
        val y = resources.displayMetrics.heightPixels * 0.8f
        val left = resources.displayMetrics.widthPixels * 0.3f to y
        val right = resources.displayMetrics.widthPixels * 0.7f to y
        if (toTheRight) swipe(left, right) else swipe(right, left)
    }

    protected fun hasWon(id: Int) = id in Progress.won(context)

    protected fun assertWon(id: Int) {
        assertTrue("level $id is won", waitUntil { hasWon(id) })
    }

    protected fun play(level: Int, moves: Activity.() -> Unit) {
        open(level).moves()
        assertWon(level)
    }
}
