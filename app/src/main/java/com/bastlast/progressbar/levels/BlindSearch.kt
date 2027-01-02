package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

/**
 * Two treasures lie under the sand, one after the other, and a metal detector follows the finger: the phone and the bar
 * beat faster when it comes near. Stay on each for a moment, and it is dug up; stay elsewhere, and only rubbish is.
 *
 * HARDCORE: there are four, and a mole carries each of them away, slowly, as long as it is looked for.
 */
class BlindSearch : Level() {
    override val isStepFelt = false

    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val scene: Scene by lazy { Scene(this, R.string.scene77, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val desert by lazy { Desert(scene, hasMoles = isHard) }
    override val fuse = 60
    private val treasures get() = hard(2, 4)

    /** In the HARDCORE mode, where the mole goes, in radians. */
    private var way = Random.nextFloat() * 6.28f

    /** How long the finger has not moved, and from where. */
    private var still = 0f
    private val stillAt = PointF()

    /** Where the button hides. */
    @VisibleForTesting
    internal var spot = hide(null)
        private set
    private var finger: PointF? = null

    /** The first beat is that of the bar alone, once the level has come in. */
    private var untilBeat = 0f
    private var greeting = 0.7f
    private var beat = 0f

    /** How long the finger has been on the button, and the button just found, which goes away. */
    private var held = 0f
    private var found: PointF? = null
    private var leaving = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onPause() {
        super.onPause()
        vibrator?.cancel()
        finger = null
    }

    /** Never close to the one before: it would be found at once. */
    private fun hide(before: PointF?): PointF = generateSequence {
        PointF(Random.nextInt(-290, 291).toFloat(), Random.nextInt(72, 141).toFloat())
    }.first { before == null || abs(it.x - before.x) > FAR_ENOUGH }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                this.finger = PointF(finger.x, finger.y)
                untilBeat = 0f
            }
            MotionEvent.ACTION_MOVE -> this.finger?.set(finger)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> this.finger = null
        }
    }

    private fun step(seconds: Float) {
        if (greeting > 0) {
            greeting -= seconds
            if (greeting <= 0) beat = 1f
        }
        beat = (beat - seconds / BEAT_SECONDS).coerceAtLeast(0f)
        bar.scaleY = 1 + beat * 1.6f
        leaving = (leaving - seconds / LEAVING_SECONDS).coerceAtLeast(0f)

        if (isHard) flee(seconds)
        desert.live(seconds, finger, beat)
        val finger = finger
        if (finger == null) {
            held = 0f
            still = 0f
            return
        }
        val distance = hypot(finger.x - spot.x, finger.y - spot.y)
        beat(finger, distance, seconds)
        // A hand that slips does not lose all of it
        held = if (distance < GRIP) held + seconds else (held - seconds * 3).coerceAtLeast(0f)
        if (held >= HOLD_SECONDS) {
            held = 0f
            leaving = 1f
            found = spot
            spot = hide(spot)
            desert.find()
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            filled += FULL / treasures
        }
        still = if (hypot(finger.x - stillAt.x, finger.y - stillAt.y) < 9) still + seconds else 0f
        if (still == 0f) stillAt.set(finger)
        // Once, for who waits at the wrong place
        if (still >= RUBBISH_SECONDS && still - seconds < RUBBISH_SECONDS && distance > GRIP + 20 && finger.y > 30) {
            desert.rubbish(finger)
            play(Sound.KNOCK, 1.3f, 0.5f)
        }
    }

    /** Slowly, and it turns back at the edges. */
    private fun flee(seconds: Float) {
        way += (Random.nextFloat() - 0.5f) * 3 * seconds
        spot.offset(cos(way) * FLEEING * seconds, sin(way) * FLEEING * seconds)
        if (spot.x !in -290f..290f) way = PI.toFloat() - way
        if (spot.y !in 72f..140f) way = -way
        spot.set(spot.x.coerceIn(-290f, 290f), spot.y.coerceIn(72f, 140f))
    }

    private fun beat(finger: PointF, distance: Float, seconds: Float) {
        val near = 1 - ((distance - GRIP) / REACH).coerceIn(0f, 1f)
        // Shortened at once when the finger comes nearer, rather than after the beat it was waiting for
        val apart = SLOWEST + (FASTEST - SLOWEST) * near
        untilBeat = (untilBeat - seconds).coerceAtMost(apart)
        if (untilBeat <= 0) {
            untilBeat = apart
            beat = 1f
            vibrate()
            desert.wave(finger, 44 + 76 * near, 0.65f - 0.35f * near)
        }
    }

    /** As a game and not as a touch: phones often silence the vibrations of the touches. */
    private fun vibrate() {
        val vibrator = vibrator ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(VibrationEffect.createOneShot(PULSE_MS, VibrationEffect.DEFAULT_AMPLITUDE), VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            return
        }
        @Suppress("DEPRECATION")
        vibrator.vibrate(PULSE_MS, AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build())
    }

    private fun Canvas.paint() {
        desert.ground(this)
        if (held > 0) desert.hole(this, spot, held / HOLD_SECONDS, leaving = 0f)
        found?.let { if (leaving > 0) desert.hole(this, it, 1f, 1 - leaving) }
        desert.detector(this)
    }

    private companion object {
        const val GRIP = 48f
        const val REACH = 420f
        const val FAR_ENOUGH = 220
        const val HOLD_SECONDS = 0.8f
        const val SLOWEST = 0.6f
        const val FASTEST = 0.06f
        const val PULSE_MS = 25L
        const val BEAT_SECONDS = 0.16f
        const val LEAVING_SECONDS = 0.6f
        const val RUBBISH_SECONDS = 1.3f
        const val FLEEING = 22f
    }
}
