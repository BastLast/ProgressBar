package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The phone rings: answer it. A hand over the sensor is not an ear, so the phone also has to have turned since
 * the level opened, and not to lie flat. The next level waits for the phone to come back in front of the eyes.
 *
 * HARDCORE: nobody is there between two calls; and once they have said all they had to, hang up at once.
 */
class PhoneCall : SensorLevel(Sensor.TYPE_PROXIMITY, Sensor.TYPE_ACCELEROMETER) {
    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val scene: Scene by lazy { Scene(this, R.string.scene61, step = ::step, draw = { paint() }, touch = ::touch) }

    private var covered = false
    private var atTheEar = false
    private var answered = false
    private var listened = 0f

    private val gravity = FloatArray(3)
    private var readings = 0
    private var atFirst: FloatArray? = null

    private var ring = 0f

    /** How loud it rings, from 0 to 1, for who has to live beside it. */
    private var noise = 0f

    /** In the hard version: whether the call was taken, and seconds away from the ear, or too long at it. */
    private var isTaken = false
    private var away = 0f

    /** Whether somebody is calling, or has only just given up. */
    @VisibleForTesting
    internal val isCalling get() = !isHard || scene.time % (CALL + SILENCE) in 0.3f..CALL

    /** Whether the other one has hung up. */
    @VisibleForTesting
    internal val isOver get() = answered

    override val fuse = 40
    private var lifted = 0f

    /** Barely a murmur for the win: the phone has only just left the ear. */
    override fun play(sound: Sound, speed: Float, share: Float) = when (sound) {
        Sound.STEP -> Unit
        Sound.WIN -> super.play(sound, speed, share / 4)
        else -> super.play(sound, speed, share)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        scene.doOnLayout { bar.translationY = TABLE * scene.unit }
    }

    override fun onPause() {
        super.onPause()
        vibrator?.cancel()
        covered = false
        atTheEar = false
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_PROXIMITY) {
            covered = event.values[0] < minOf(event.sensor.maximumRange, NEAR_CM)
            if (covered) {
                Sounds.stop(Sound.RING)
            }
        } else {
            val kept = if (readings++ == 0) 0f else SMOOTHING
            gravity.indices.forEach { gravity[it] = gravity[it] * kept + event.values[it] * (1 - kept) }
            if (readings == SETTLED) {
                atFirst = gravity.clone()
            }
        }
        atTheEar = covered && hasTurned() && abs(gravity[2]) < FLAT * length(gravity)
    }

    private fun hasTurned(): Boolean {
        val before = atFirst ?: return false
        val both = (length(before) * length(gravity)).coerceAtLeast(0.01f)
        val cosine = gravity.indices.sumOf { (before[it] * gravity[it]).toDouble() } / both
        return acos(cosine.coerceIn(-1.0, 1.0)) * 180 / PI > TURNED_DEGREES
    }

    private fun length(vector: FloatArray) = sqrt(vector.fold(0f) { sum, side -> sum + side * side })

    /** The cheek touches the screen: nothing it presses counts. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean =
        covered && event.actionMasked != MotionEvent.ACTION_CANCEL || super.dispatchTouchEvent(event)

    /** Picked up with a finger, the handset falls back and rings again. */
    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && lifted == 0f && abs(finger.x) < 110 && finger.y > 30) {
            lifted = 1f
            Sounds.stop(Sound.RING)
            vibrator?.cancel()
        }
    }

    private fun step(seconds: Float) {
        noise = noise.towards(if (ringing) 1f else 0f, 14f, seconds)
        if (isHard && !mind(seconds)) return
        if (answered) {
            if (!covered) {
                filled = FULL
            }
            return
        }
        if (atTheEar) {
            if (listened == 0f) {
                vibrator?.cancel()
            }
            listened += seconds
            if (listened >= LISTEN_SECONDS) {
                answered = true
                vibrate(longArrayOf(0, 60, 90, 260))
            }
        } else {
            listened = (listened - seconds * 2).coerceAtLeast(0f)
        }
        filled = (listened / LISTEN_SECONDS * (FULL - 1)).toInt().coerceAtMost(FULL - 1)
        ringOn(seconds)
    }

    /** Picked up while it rings, listened to until the end, then put down: whether all goes well so far. */
    private fun mind(seconds: Float): Boolean {
        if (!isTaken && atTheEar) {
            if (isCalling || scene.time % (CALL + SILENCE) < CALL + LATE) isTaken = true else return false.also { fall() }
        } else if (isTaken) {
            away = if (answered == atTheEar) away + seconds else 0f
            if (away > if (answered) HANG_UP else LOST) return false.also { fall() }
        }
        return true
    }

    private fun ringOn(seconds: Float) {
        if (atTheEar) {
            return
        }
        if (lifted > 0f) {
            lifted = (lifted - seconds / FALL_SECONDS).coerceAtLeast(0f)
            ring = RING_EVERY
            return
        }
        ring += seconds
        if (ring >= hard(RING_EVERY, RING_OFTEN) && isCalling) {
            ring = 0f
            vibrate(longArrayOf(0, 380, 160, 380))
            ringOut()
            after(SECOND_RING_MS) { ringOut() }
        }
    }

    /** Never against an ear. */
    private fun ringOut() {
        if (ringing && !covered) {
            play(Sound.RING)
        }
    }

    private val ringing get() = !atTheEar && !answered && lifted == 0f && ring < RINGING

    /** As a game and not as a touch: phones often silence the vibrations of the touches. */
    private fun vibrate(timings: LongArray) {
        val vibrator = vibrator ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(VibrationEffect.createWaveform(timings, -1), VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            return
        }
        val game = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build()
        @Suppress("DEPRECATION")
        vibrator.vibrate(timings, -1, game)
    }

    private fun Canvas.paint(): Unit = withTranslation(0f, TABLE - 8) {
        company(scene, noise, lifted)
        telephone()
        val up = sin(lifted * PI.toFloat())
        withTranslation(up * 14, -78 - up * 34 - if (ringing) abs(sin(scene.time * 40)) * 4 else 0f) {
            withRotation(if (ringing) sin(scene.time * 47) * 5 else up * -14) { handset() }
        }
        if (ringing) {
            for (side in listOf(-1f, 1f)) {
                for (wave in 0..1) {
                    val away = 104f + wave * 20 + (scene.time * 60 % 20)
                    val fading = 1 - (away - 104) / 40
                    val start = if (side > 0) -26f else 154f
                    drawArc(-away, -58 - away, away, -58 + away, start, 52f, false, scene.line(scene.ink.faded(fading), 5f))
                }
            }
        }
    }

    private fun Canvas.telephone() {
        val body = Path().apply {
            moveTo(-34f, -66f)
            lineTo(34f, -66f)
            cubicTo(48f, -66f, 50f, -46f, 72f, -16f)
            cubicTo(80f, -4f, 74f, 0f, 62f, 0f)
            lineTo(-62f, 0f)
            cubicTo(-74f, 0f, -80f, -4f, -72f, -16f)
            cubicTo(-50f, -46f, -48f, -66f, -34f, -66f)
            close()
        }
        for (side in listOf(-1f, 1f)) {
            drawLine(side * 26, -66f, side * 32, -76f, scene.line(scene.ink, 9f))
        }
        drawPath(body, scene.solid(scene.ink))
        drawCircle(0f, -31f, 25f, scene.solid(scene.ground))
        drawCircle(0f, -31f, 8f, scene.solid(scene.ink))
        for (hole in 0..8) {
            val angle = (hole * 34f + 40) * PI.toFloat() / 180
            drawCircle(cos(angle) * 17, -31 + sin(angle) * 17, 3.4f, scene.solid(scene.ink))
        }
    }

    /** Its origin is the middle of its handle. */
    private fun Canvas.handset() {
        val shape = Path().apply {
            moveTo(-88f, 14f)
            cubicTo(-94f, -34f, -46f, -36f, 0f, -36f)
            cubicTo(46f, -36f, 94f, -34f, 88f, 14f)
            quadTo(87f, 21f, 80f, 21f)
            lineTo(54f, 21f)
            quadTo(47f, 21f, 46f, 14f)
            cubicTo(44f, -6f, 30f, -8f, 0f, -8f)
            cubicTo(-30f, -8f, -44f, -6f, -46f, 14f)
            quadTo(-47f, 21f, -54f, 21f)
            lineTo(-80f, 21f)
            quadTo(-87f, 21f, -88f, 14f)
            close()
        }
        drawPath(shape, scene.line(scene.ground, 10f))
        drawPath(shape, scene.solid(scene.fill))
    }

    private companion object {
        const val NEAR_CM = 5f
        const val SMOOTHING = 0.8f
        const val SETTLED = 10
        const val TURNED_DEGREES = 35

        /** Beyond this part of its weight on its face or its back, the phone lies on a table. */
        const val FLAT = 0.9f
        const val LISTEN_SECONDS = 1.5f
        const val RING_EVERY = 2.6f
        const val SECOND_RING_MS = 540L
        const val RINGING = 0.95f
        const val FALL_SECONDS = 0.7f

        /** From the place of a bar, down to the one that is the table. */
        const val TABLE = 168f

        /** In the hard version, in seconds: how long it rings and is silent, how often; how late one may be, how long off the ear, and how long until one hangs up. */
        const val CALL = 4.6f
        const val SILENCE = 2.8f
        const val RING_OFTEN = 1.5f
        const val LATE = 0.8f
        const val LOST = 0.4f
        const val HANG_UP = 2.5f
    }
}
