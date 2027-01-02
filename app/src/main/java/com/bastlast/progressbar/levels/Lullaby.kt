package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.os.SystemClock
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sqrt

/**
 * The bar is a hammock, and its sloth cannot sleep: rock the phone from side to side, as slowly as the lantern. Shaking
 * wakes it up. In the hard version it takes longer, and whoever wakes it falls.
 */
class Lullaby : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene46, step = ::step, draw = { sloth.draw(this) }) }
    private val sloth by lazy { Sloth(scene) }
    override val fuse = 45
    private val swings get() = hard(SWINGS, HARD_SWINGS)
    private var lastEvent = 0L

    /** For how long it has been shaken, in milliseconds, in the hard version: a single jolt does not wake it. */
    private var shaken = 0L

    /** How far the phone leans to its side, in degrees, and the end of the swing going on. */
    private var lean: Float? = null
    private var end = 0f
    private var endTime = 0L
    private var lastEnd = 0f
    private var lastEndTime = 0L
    private var toTheRight = true

    private var asleep = 0f
    private var awakeUntil = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Startled once it is lost
        scene.outlives = true
        bar.isInvisible = true
    }

    override fun onResume() {
        lean = null
        super.onResume()
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (right, up) = event.onScreen(this)
        val z = event.values[2]
        val now = event.timestamp / 1_000_000
        val strength = sqrt(right * right + up * up + z * z)
        if (isHard) {
            val passed = (now - lastEvent).coerceAtMost(SHAKEN_MS)
            shaken = if (strength > HARD_MOST || strength < HARD_LEAST) shaken + passed else (shaken - passed).coerceAtLeast(0)
            if (shaken > SHAKEN_MS) return fall()
        } else if (abs(strength - GRAVITY) > SHAKEN) {
            wake()
        }
        val angle = Math.toDegrees(atan2(right, hypot(up, z)).toDouble()).toFloat()
        val before = lean
        if (before == null) {
            lean = angle
            end = angle
            lastEnd = angle
            endTime = now
            lastEndTime = now
        } else {
            val leaning = before + (angle - before) * min(1f, (now - lastEvent) / SMOOTHING_MS)
            lean = leaning
            follow(leaning, now)
        }
        lastEvent = now
    }

    /** A swing is over once the phone has clearly turned back. */
    private fun follow(angle: Float, now: Long) {
        if (if (toTheRight) angle >= end else angle <= end) {
            end = angle
            endTime = now
        } else if (abs(angle - end) > TURNED_BACK) {
            val lasted = endTime - lastEndTime
            if (abs(end - lastEnd) in SMALLEST_SWING..LARGEST_SWING && lasted in SHORTEST_SWING_MS..LONGEST_SWING_MS) {
                asleep += 1f / swings
                filled = (asleep * FULL + 0.5f).toInt()
            }
            lastEnd = end
            lastEndTime = endTime
            toTheRight = !toTheRight
            end = angle
            endTime = now
        }
    }

    private fun wake() {
        val now = SystemClock.uptimeMillis()
        if (now > awakeUntil) {
            asleep = (asleep - 1f / 3).coerceAtLeast(0f)
            if (filled > 0) {
                shake()
            }
            filled = (asleep * FULL).toInt()
        }
        awakeUntil = now + AWAKE_MS
    }

    private fun step(seconds: Float) {
        sloth.sleep = filled / FULL.toFloat()
        sloth.lean = (-(lean ?: 0f) / 30).coerceIn(-1f, 1f)
        sloth.isStartled = isFallen || shaken > 0 || SystemClock.uptimeMillis() < awakeUntil
        sloth.isDone = filled == FULL
        sloth.step(seconds)
    }

    private companion object {
        const val GRAVITY = 9.81f
        const val SHAKEN = 6f
        const val SMOOTHING_MS = 90f

        /** From one side to the other: at least five degrees each way. */
        const val SMALLEST_SWING = 10f
        const val LARGEST_SWING = 90f
        const val SHORTEST_SWING_MS = 450L
        const val LONGEST_SWING_MS = 3_500L
        const val TURNED_BACK = 3f
        const val SWINGS = 6
        const val HARD_SWINGS = 14

        /** In the hard version: the least and the most it sleeps through, and how long a jolt may last. */
        const val HARD_LEAST = 0.4f * GRAVITY
        const val HARD_MOST = 1.4f * GRAVITY
        const val SHAKEN_MS = 50L
        const val AWAKE_MS = 1_300L
    }
}
