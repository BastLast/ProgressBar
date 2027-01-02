package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * Shake the phone, as the trembling number suggests: the bar is a fizzy drink, and its cork will not hold for long.
 *
 * In the hard version it trembles for a while, calms down, and starts again: the phone must do as it does.
 */
class ShakePhone : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene18, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    private var lastShake = 0L

    /** In the hard version: whether it trembles, how long still, and for how long it has not, in seconds. */
    @VisibleForTesting
    internal var isTrembling = true
        private set
    private var turn = 2.2f
    private var stillFor = 0f

    private var full = 0f

    /** How much the drink is stirred, how far its bubbles have gone, and what is left of the last jolt. */
    private var fizz = 0.1f
    private var clock = 0f
    private var jolt = 0f
    private var fear = 0f
    private var joy = 0f
    private val hops = floatArrayOf(0f, 0f, 0f)

    /** Seconds since the cork has gone. */
    private var popped = -1f
    private val isOut get() = popped >= 0
    override val hasFuse get() = !isOut

    /** Where the cork ends, clear of a camera in the screen. */
    private val end get() = min(scene.reach, scene.edges.right - max(8f, scene.camera) - 4)
    private val lip get() = end - 28

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        var side = 1
        every(60) {
            side = -side
            if (isHard && !isOut) change(0.06f)
            number.translationX = side * TREMBLING * if (!isHard) 1f else if (isTrembling) (turn / CALMING).coerceIn(0f, 1f) else 0f
        }
        every(200) { if (!isOut) filled -= 1 }
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) return
        if (finger.y > 50) hops[if (finger.x < -102) 0 else if (finger.x < 102) 1 else 2] = 1f else if (abs(finger.y) < 50) jolt = max(jolt, 0.5f)
    }

    private fun change(seconds: Float) {
        turn -= seconds
        stillFor = if (isTrembling) 0f else stillFor + seconds
        if (turn < 0) {
            isTrembling = !isTrembling
            // Felt and heard as well: nobody reads a phone that is being shaken
            if (!isTrembling) {
                number.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                play(Sound.PRESS)
            }
            turn = if (isTrembling) 1.5f + Random.nextFloat() * 1.1f else 1.1f + Random.nextFloat() * 0.9f
        }
        // It is paler too
        number.alpha = number.alpha.towards(if (isTrembling) 1f else 0.4f, 14f, seconds)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        val now = SystemClock.elapsedRealtime()
        if (!isOut && sqrt(x * x + y * y + z * z) > hard(SHAKEN, HARD_SHAKEN) && now - lastShake > BETWEEN_SHAKES_MS) {
            lastShake = now
            jolt = 1f
            if (isTrembling) stir(hard(8, 4)) else if (stillFor > LATE) fall()
        }
    }

    private fun stir(more: Int) {
        fizz = min(1f, fizz + 0.3f)
        if (filled + more < FULL) {
            filled += more
            return
        }
        popped = 0f
        play(Sound.POP)
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
    }

    private fun step(seconds: Float) {
        if (isOut) {
            popped += seconds
            if (popped > 0.7f) filled = FULL
        }
        full = full.towards(if (isOut) 1f else filled / 100f, 11f, seconds)
        // In the hard version, its bubbles tell as well when to stop
        val rest = hard(0.1f, if (isTrembling) 0.45f else -0.16f)
        fizz = fizz.towards(rest, if (isTrembling && fizz > rest) 0.9f else 7f, seconds)
        clock += seconds * (0.35f + 1.6f * max(0f, fizz))
        jolt = max(0f, jolt - seconds * 4)
        fear = fear.towards(if (isOut) 0f else (full * 1.8f - 0.5f).coerceIn(0f, 1f), 8f, seconds)
        joy = joy.towards(if (isOut) 1f else 0f, 12f, seconds)
        for (one in hops.indices) hops[one] = max(0f, hops[one] - seconds * 2.4f)
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val front = lip - (lip + end) * (1 - full)
        val edge = scene.edges.right - 16
        table(scene.edges.right)
        guests(scene.edges.bottom, if (isOut) lip else front, fear, joy, hops)
        at(0f, -2 * jolt * abs(sin(time * 31)), turn = jolt * sin(time * 47) * 0.9f) {
            // It holds less and less
            val loose = full * full
            if (!isOut) cork(lip + loose * 5 + sin(time * 53) * loose * 1.5f, 0f, sin(time * 61) * loose * 7)
            bottle(-end, lip, full, fizz, clock)
        }
        if (isOut) {
            spray(lip, edge, popped)
            // Against the edge of the screen, then over the table
            val back = max(0f, popped - 0.06f)
            cork(if (back == 0f) lip + popped * 800 else edge - 30 - back * 700, 420 * back * back - 230 * back, popped * 1300)
        }
    }

    private companion object {
        const val TREMBLING = 6f
        const val SHAKEN = 1.8f * SensorManager.GRAVITY_EARTH
        const val HARD_SHAKEN = 1.5f * SensorManager.GRAVITY_EARTH

        /** How long a hand may take to stop, and how long the number takes to calm down. */
        const val LATE = 0.7f
        const val CALMING = 0.5f
        const val BETWEEN_SHAKES_MS = 120L
    }
}
