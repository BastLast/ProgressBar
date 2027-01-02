package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.Sound
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * Shake the phone, as the trembling number suggests.
 *
 * In the hard version it trembles for a while, calms down, and starts again: the phone must do as it does.
 */
class ShakePhone : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private var lastShake = 0L

    /** In the hard version: whether it trembles, how long still, and for how long it has not, in seconds. */
    @VisibleForTesting
    internal var isTrembling = true
        private set
    private var turn = 2.2f
    private var stillFor = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        var side = 1
        every(60) {
            side = -side
            if (isHard) change(0.06f)
            number.translationX = side * TREMBLING * if (!isHard) 1f else if (isTrembling) (turn / CALMING).coerceIn(0f, 1f) else 0f
        }
        every(200) { filled -= 1 }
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
        if (sqrt(x * x + y * y + z * z) > hard(SHAKEN, HARD_SHAKEN) && now - lastShake > BETWEEN_SHAKES_MS) {
            lastShake = now
            when {
                !isHard -> filled += 8
                isTrembling -> filled += 4
                stillFor > LATE -> fall()
            }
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
