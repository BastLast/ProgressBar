package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.random.Random

/**
 * Two buttons are there, one after the other, but unseen: the phone and the bar beat faster when the finger comes
 * near. Stay on each for a second.
 */
class BlindSearch : Level() {
    override val isStepFelt = false

    private class Wave(val x: Float, val y: Float, val size: Float, val life: Float, var age: Float = 0f)

    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val scene: Scene by lazy { Scene(this, R.string.scene77, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the button hides. */
    @VisibleForTesting
    internal var spot = hide(null)
        private set
    private var finger: PointF? = null

    /** The first beat is that of the bar alone, once the level has come in. */
    private var untilBeat = 0f
    private var greeting = 0.7f
    private var beat = 0f
    private val waves = mutableListOf<Wave>()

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
        waves.forEach { it.age += seconds }
        waves.removeAll { it.age > it.life }
        leaving = (leaving - seconds / LEAVING_SECONDS).coerceAtLeast(0f)

        val finger = finger
        if (finger == null) {
            held = 0f
            return
        }
        val distance = hypot(finger.x - spot.x, finger.y - spot.y)
        beat(finger, distance, seconds)
        held = if (distance < GRIP) held + seconds else 0f
        if (held >= HOLD_SECONDS) {
            held = 0f
            leaving = 1f
            found = spot
            spot = hide(spot)
            filled += FULL / 2
        }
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
            waves += Wave(finger.x, finger.y, 44 + 76 * near, 0.65f - 0.35f * near)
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
        for (wave in waves) {
            val way = wave.age / wave.life
            drawCircle(wave.x, wave.y, 18 + (wave.size - 18) * way, scene.line(scene.ink.faded(1 - way), 6f - 3 * way))
        }
        if (held > 0) button(spot, held / HOLD_SECONDS, 1f)
        found?.let { if (leaving > 0) button(it, leaving, 0.92f) }
    }

    /** It comes out of the dark under the finger, and a ring around it tells how long to stay. */
    private fun Canvas.button(place: PointF, shown: Float, size: Float) = withTranslation(place.x, place.y) {
        scale(size, size)
        drawRoundRect(-54f, -32f, 54f, 32f, 20f, 20f, scene.solid(scene.fill.faded(shown)))
        drawText("+", 0f, 9f, scene.lettering(scene.onFill.faded(shown), 26f))
        if (held > 0) {
            drawArc(-RING, -RING, RING, RING, -90f, 360 * shown, false, scene.line(scene.ink, 6f))
        }
    }

    private companion object {
        const val GRIP = 46f
        const val REACH = 420f
        const val RING = 72f
        const val FAR_ENOUGH = 220
        const val HOLD_SECONDS = 1f
        const val SLOWEST = 0.6f
        const val FASTEST = 0.06f
        const val PULSE_MS = 25L
        const val BEAT_SECONDS = 0.16f
        const val LEAVING_SECONDS = 0.4f
    }
}
