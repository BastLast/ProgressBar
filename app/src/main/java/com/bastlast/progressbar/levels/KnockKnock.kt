package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.content.getSystemService
import androidx.core.graphics.withTranslation
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Someone knocks from inside the phone: knock back three times, on its back or on the table it lies on.
 * A knock comes out of the blue on a phone held still, is over at once, and pushes it through its screen, away from
 * the finger. A hand that moves does none of the three, and does not count; nor does it cost the knocks before it.
 */
class KnockKnock : Level(), SensorEventListener {
    override val isStepFelt = false

    private val sensors by lazy { getSystemService<SensorManager>() }
    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val sketch by lazy { Sketch(this, R.string.scene38, ::step) { drawLevel(it) } }

    /** When the game knocks next, and until when it is deaf: its own knocks move the phone. */
    private var nextTurn = 0L
    private var deafUntil = 0L

    private val still = FloatArray(3)
    private var lastEvent = 0L
    private var joltStart = 0L
    private var lastJolt = 0L

    /** The last time the phone was not still; and of the jolt under way, whether it was before, and how it pushes. */
    private var lastStir = 0L
    private var wasCalm = false
    private var strongest = 0.0
    private var push = 0.0
    private var lastKnock = 0L
    private var knocks = 0

    /** How much the door shakes, the handle turns, and the edges of the screen call. */
    private var jolt = 0f
    private var handle = 0f
    private var edges = 0f

    /** The knocks of the player are heard well enough, and a sound for each would hide the next one. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.STEP) {
            super.play(sound, speed, share)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Room for a door above the bar, with its number on it
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> { verticalBias = 0.82f }
        number.updateLayoutParams<ConstraintLayout.LayoutParams> { verticalBias = 0.28f }
        number.textSize = 46f
        sketch.keepScreenOn = true
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    /** Listened to as often as allowed without asking: a knock lasts a few hundredths of a second. */
    override fun onResume() {
        super.onResume()
        lastEvent = 0
        joltStart = 0
        nextTurn = SystemClock.uptimeMillis() + FIRST_TURN_MS
        sensors?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let { sensors?.registerListener(this, it, SAMPLING_US) }
    }

    override fun onPause() {
        super.onPause()
        sensors?.unregisterListener(this)
        vibrator?.cancel()
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    /** Tapping the screen moves the handle only, and the edges tell to knock from behind. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        // A thumb that rests on the glass, to hold the phone, never stops telling that it moves
        if (event.actionMasked != MotionEvent.ACTION_MOVE) {
            deafUntil = maxOf(deafUntil, SystemClock.uptimeMillis() + AFTER_TOUCH_MS)
            joltStart = 0
        }
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            handle = 1f
            edges = 1f
        }
        return super.dispatchTouchEvent(event)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.timestamp / 1_000_000
        if (lastEvent == 0L) {
            event.values.copyInto(still, endIndex = 3)
        }
        val elapsed = (now - lastEvent).coerceIn(0, 100)
        lastEvent = now
        val through = abs(event.values[2] - still[2]).toDouble()
        val away = sqrt((0..2).sumOf { val gap = (event.values[it] - still[it]).toDouble(); gap * gap })
        val loud = away > KNOCK
        val calm = now - lastStir
        if (away > STIR) lastStir = now

        // What is still follows the hand, but hardly the jolts
        val follow = min(1f, elapsed / if (loud) 600f else 60f)
        for (axis in 0..2) {
            still[axis] += (event.values[axis] - still[axis]) * follow
        }
        // The loudspeaker moves the phone too
        if (SystemClock.uptimeMillis() < deafUntil || Sounds.isEchoing) {
            joltStart = 0
            return
        }
        if (loud) {
            if (joltStart == 0L) {
                joltStart = now
                wasCalm = calm > CALM_BEFORE_MS
                strongest = 0.0
            }
            lastJolt = now
            if (away > strongest) {
                strongest = away
                push = through
            }
        } else if (joltStart != 0L && now - lastStir > CALM_MS) {
            if (wasCalm && lastJolt - joltStart <= LONGEST_KNOCK_MS && push > strongest * STRAIGHT) knocked(joltStart)
            joltStart = 0
        } else if (joltStart != 0L && now - joltStart > TREMBLING_MS) {
            // Still trembling: it was the hand
            joltStart = 0
        }
    }

    private fun knocked(time: Long) {
        knocks = if (time - lastKnock > BETWEEN_KNOCKS_MS) 1 else knocks + 1
        lastKnock = time
        jolt = 1f
        nextTurn = SystemClock.uptimeMillis() + PATIENCE_MS
        filled = if (knocks >= NEEDED) FULL else knocks * FULL / NEEDED
    }

    private fun forget() {
        knocks = 0
        filled = 0
    }

    private fun knock() {
        nextTurn = SystemClock.uptimeMillis() + EVERY_MS
        deafUntil = SystemClock.uptimeMillis() + 2 * RHYTHM_MS + KNOCK_MS + ECHO_MS
        forget()
        vibrate(longArrayOf(0, KNOCK_MS, RHYTHM_MS - KNOCK_MS, KNOCK_MS, RHYTHM_MS - KNOCK_MS, KNOCK_MS))
        repeat(NEEDED) {
            after(it * RHYTHM_MS) {
                jolt = 1f
                play(Sound.KNOCK)
            }
        }
    }

    /** As a game and not as a touch: phones often silence the vibrations of the touches. */
    private fun vibrate(timings: LongArray) {
        val vibrator = vibrator ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(VibrationEffect.createWaveform(timings, -1), VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            return
        }
        val game = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build()
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(timings, -1), game)
        } else {
            vibrator.vibrate(timings, -1, game)
        }
    }

    private fun step(elapsed: Float) {
        val now = SystemClock.uptimeMillis()
        if (now >= nextTurn) {
            knock()
        } else if (knocks > 0 && joltStart == 0L && SystemClock.elapsedRealtime() - lastKnock > 2 * BETWEEN_KNOCKS_MS) {
            forget()
        }
        jolt = (jolt - elapsed / 0.22f).coerceAtLeast(0f)
        handle = (handle - elapsed / 0.5f).coerceAtLeast(0f)
        edges = (edges - elapsed / 1.2f).coerceAtLeast(0f)
        number.translationX = shift()
    }

    private fun shift() = sin(jolt * 9) * jolt * 7 * sketch.dp

    private fun Sketch.drawLevel(canvas: Canvas) {
        val floor = bar.top - 10 * dp
        val top = 22 * dp
        val tall = floor - top
        val half = tall * 0.29f
        val x = width / 2f
        val round = 8 * dp

        // The frame stays, the door shakes in it
        canvas.drawLine(x - half - 26 * dp, floor, x + half + 26 * dp, floor, stroke(ink, 3f))
        canvas.drawRoundRect(x - half - 9 * dp, top - 9 * dp, x + half + 9 * dp, floor + round, round, round, stroke(line, 3f))
        canvas.drawRect(x - half - 12 * dp, floor + 2 * dp, x + half + 12 * dp, floor + round + 4 * dp, solid(ground))

        canvas.withTranslation(shift(), 0f) {
            canvas.drawRoundRect(x - half, top, x + half, floor - 3 * dp, round / 2, round / 2, stroke(ink, 3f))
            val inside = half - 14 * dp
            canvas.drawRoundRect(x - inside, top + tall * 0.55f, x + inside, floor - 17 * dp, round / 2, round / 2, stroke(ink, 2f))

            val y = top + tall * 0.47f
            val knob = x + half - 13 * dp
            canvas.rotate(sin(handle * 12) * handle * 28, knob, y)
            canvas.drawLine(knob, y, knob - 17 * dp, y, stroke(fill, 6f))
            canvas.drawCircle(knob, y, 5 * dp, solid(fill))
        }

        if (edges > 0) {
            drawEdges(canvas)
        }
    }

    /** Small strokes all around the screen: it comes from behind it. */
    private fun Sketch.drawEdges(canvas: Canvas) {
        val paint = stroke(ink, 4f, edges)
        val long = (10 + 8 * abs(sin(edges * 9))) * dp
        val gap = 6 * dp
        for (i in 1..9) {
            val x = width * i / 10f
            canvas.drawLine(x, gap, x, gap + long, paint)
            canvas.drawLine(x, height - gap, x, height - gap - long, paint)
        }
        for (i in 1..4) {
            val y = height * i / 5f
            canvas.drawLine(gap, y, gap + long, y, paint)
            canvas.drawLine(width - gap, y, width - gap - long, y, paint)
        }
    }

    private companion object {
        const val NEEDED = 3
        const val SAMPLING_US = 5_000

        /** How far from still a jolt is, in m/s². */
        const val KNOCK = 1.8
        const val STIR = 1.3
        const val LONGEST_KNOCK_MS = 100L
        const val CALM_MS = 50L
        const val CALM_BEFORE_MS = 60L
        const val TREMBLING_MS = 300L

        /** How much of it has to go through the screen. */
        const val STRAIGHT = 0.5

        const val BETWEEN_KNOCKS_MS = 1_500L

        const val KNOCK_MS = 35L
        const val RHYTHM_MS = 280L
        const val ECHO_MS = 400L
        const val FIRST_TURN_MS = 900L
        const val EVERY_MS = 6_000L
        const val PATIENCE_MS = 2_500L
        const val AFTER_TOUCH_MS = 300L
    }
}
