package com.bastlast.progressbar

import android.app.Activity
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import android.view.MotionEvent
import android.view.Surface
import android.view.View
import android.view.ViewGroup
import androidx.core.view.children
import com.bastlast.progressbar.levels.ExactSum
import com.bastlast.progressbar.levels.Kind
import com.bastlast.progressbar.levels.Scene
import kotlin.math.min
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue

/**
 * Plays the levels, those that are drawn above all: their places are given from the middle of the bar, in the units of
 * the drawings.
 */
abstract class LevelPlayer : Player() {
    protected val Activity.bar: View get() = findViewById(R.id.bar)
    protected val Activity.unit get() = bar.rootView.let { min(it.width / 840f, it.height / 400f) }

    /** From the middle of the bar to one of its ends, and to the bottom of the screen. */
    protected val Activity.reach get() = bar.width / 2f / unit
    protected val Activity.bottom get() = (bar.rootView.height - on(0f, 0f).second) / unit

    /** The bar moves in some levels: its first place is that of the layout. */
    protected fun Activity.on(x: Float, y: Float): Pair<Float, Float> {
        val (middleX, middleY) = at(R.id.bar)
        return middleX - onScreen { bar.translationX } + x * unit to middleY - onScreen { bar.translationY } + y * unit
    }

    /** One of those who wait for the lift of ExactSum, wherever they are. */
    internal fun Activity.rider(kind: Kind) = onScreen { (this as ExactSum).riders.first { it.kind == kind }.let { it.x to it.y - 30 } }.let { on(it.first, it.second) }

    internal fun Activity.call(kind: Kind) = press(rider(kind))

    protected class Box(val left: Float, val top: Float, val right: Float, val bottom: Float) {
        val width = right - left
        val middle = (top + bottom) / 2
        val centre = (left + right) / 2
    }

    protected fun Activity.box(id: Int) = onScreen {
        val view = findViewById<View>(id)
        Box(view.left.toFloat(), view.top.toFloat(), view.right.toFloat(), view.bottom.toFloat())
    }

    protected val Activity.dp get() = resources.displayMetrics.density

    /** Tells the level what a sensor of the phone would, along the axes of the screen; the real ones are not heard any more. */
    protected fun Activity.feel(x: Float, y: Float, z: Float, type: Int = Sensor.TYPE_ACCELEROMETER) = onScreen {
        val sensors = getSystemService(SensorManager::class.java)
        sensors.unregisterListener(this as SensorEventListener)
        val event = SensorEvent::class.java.getDeclaredConstructor(Int::class.javaPrimitiveType).apply { isAccessible = true }.newInstance(3)
        val isOnItsLeft = @Suppress("DEPRECATION") windowManager.defaultDisplay.rotation != Surface.ROTATION_270
        // What is near, or bright, is no axis: it is told as it is, whichever way the phone is held
        event.values[0] = if (isOnItsLeft || type == Sensor.TYPE_PROXIMITY || type == Sensor.TYPE_LIGHT) y else -y
        event.values[1] = if (isOnItsLeft) -x else x
        event.values[2] = z
        event.sensor = sensors.getDefaultSensor(type)
        event.timestamp = SystemClock.elapsedRealtimeNanos()
        onSensorChanged(event)
    }

    /** Without waiting for the screen to be still, as [tap] does: these levels never are. */
    protected fun press(place: Pair<Float, Float>, heldFor: Long = 0) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, place)
        rest(heldFor)
        send(MotionEvent.ACTION_UP, down, place)
        rest(50)
    }

    /** Held for exactly so long, as the events say it even where they come late. */
    protected fun pulse(place: Pair<Float, Float>, lasts: Long) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, down, place)
        rest((down + lasts - SystemClock.uptimeMillis()).coerceAtLeast(0))
        send(MotionEvent.ACTION_UP, down, down + lasts, place)
        rest(50)
    }

    /** Goes through every place without lifting the finger, which stays still for an instant before it is. */
    protected fun Activity.drag(vararg places: Pair<Float, Float>, steps: Int = 12, pace: Long = 10, settle: Long = 80) {
        val points = places.map { on(it.first, it.second) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, points.first())
        points.zipWithNext { from, to ->
            for (step in 1..steps) {
                send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / steps to from.second + (to.second - from.second) * step / steps)
                rest(pace)
            }
        }
        rest(settle)
        send(MotionEvent.ACTION_UP, down, points.last())
        rest(50)
    }

    /** The same, from each place to the next in this time however slow the phone is, and lifted on the move. */
    protected fun Activity.glide(vararg places: Pair<Float, Float>, during: Long = 200) {
        val points = places.map { on(it.first, it.second) }
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, points.first())
        points.zipWithNext { from, to ->
            val start = SystemClock.uptimeMillis()
            var way = 0f
            while (way < 1) {
                way = ((SystemClock.uptimeMillis() - start) / during.toFloat()).coerceAtMost(1f)
                send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * way to from.second + (to.second - from.second) * way)
                rest(8)
            }
        }
        send(MotionEvent.ACTION_UP, down, points.last())
        rest(50)
    }

    protected fun Activity.assertNotWonYet(id: Int) {
        rest(700)
        assertTrue("this mistake must not win level $id", !hasWon(id) && !isFinishing)
    }

    /** What must not win a level, nor fill more than this. */
    protected fun mistake(id: Int, highest: Int = 0, moves: Activity.() -> Unit) = open(id).run {
        moves()
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(id))
    }

    /** Waits for the drawing to have lived so long: on a busy machine it lives more slowly than the clock. */
    protected fun Activity.live(milliseconds: Long) {
        val screen = findViewById<ViewGroup>(R.id.level)
        // A level of plain buttons goes by the clock
        val scene = onScreen { screen.children.filterIsInstance<Scene>().firstOrNull() } ?: return rest(milliseconds)
        val end = onScreen { scene.time } + milliseconds / 1_000f
        val limit = SystemClock.uptimeMillis() + 30_000
        while (onScreen { scene.time } < end && !isFinishing && !isDestroyed && SystemClock.uptimeMillis() < limit) rest(10)
    }

    protected fun start(id: Int) = open(id).also { it.live(300) }

    /** Won in the time of the drawing, however slow. */
    protected fun winInItsTime(id: Int, moves: Activity.() -> Unit) {
        start(id).run {
            moves()
            if (!hasWon(id)) live(1_500)
        }
        assertWon(id)
    }

    protected fun mistakeInItsTime(id: Int, highest: Int = 0, moves: Activity.() -> Unit) = start(id).run {
        moves()
        live(300)
        assertTrue("filled ${filled()}", filled() <= highest)
        assertFalse(hasWon(id))
        assertFalse(isFinishing)
    }
}
