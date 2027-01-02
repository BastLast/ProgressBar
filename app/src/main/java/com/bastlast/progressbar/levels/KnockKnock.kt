package com.bastlast.progressbar.levels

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
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * Someone knocks from inside the phone: knock back three times, on its back or on the table it lies on.
 * A knock comes out of the blue on a phone held still, is over at once, and pushes it through its screen, away from
 * the finger. A hand that moves does none of the three, and does not count; nor does it cost the knocks before it. See
 * [DoorGuest] for who it is.
 *
 * In the hard version they knock two to five times: as many are to be given back, then silence. Twice. One too many is a
 * fall; one that was not heard is not, as it may be the phone's fault, nor is the rebound of one.
 */
class KnockKnock : Level(), SensorEventListener {
    override val isStepFelt = false

    private val sensors by lazy { getSystemService<SensorManager>() }
    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val scene: Scene by lazy { Scene(this, R.string.scene38, behind = true, step = ::step, draw = { guest.draw(this) }) }
    private val guest by lazy { DoorGuest(scene) }
    override val fuse = 50

    /** How many knocks are to be given back. */
    @VisibleForTesting
    internal var asked = NEEDED
        private set
    private var answered = 0

    /** Whether they have knocked and now listen. */
    @VisibleForTesting
    internal val isListening get() = hasAsked && SystemClock.uptimeMillis() > deafUntil && !Sounds.isEchoing
    private var hasAsked = false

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
        scene.keepScreenOn = true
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
            guest.tap()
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
        if (isHard && time - lastKnock < REBOUND_MS) return
        knocks = if (time - lastKnock > BETWEEN_KNOCKS_MS) 1 else knocks + 1
        lastKnock = time
        guest.knock(false)
        nextTurn = SystemClock.uptimeMillis() + PATIENCE_MS
        if (isHard) {
            if (knocks > asked) return fall()
            filled = (answered * FULL + knocks * (FULL - 10) / asked) / ROUNDS
            return
        }
        filled = if (knocks >= NEEDED) FULL else knocks * FULL / NEEDED
        guest.isOpen = filled == FULL
    }

    /** As many as they gave, then nothing more: that is an answer. */
    private fun settle() {
        knocks = 0
        answered++
        hasAsked = false
        filled = answered * FULL / ROUNDS
        guest.isOpen = filled == FULL
        nextTurn = SystemClock.uptimeMillis() + FIRST_TURN_MS
    }

    private fun forget() {
        knocks = 0
        filled = answered * FULL / ROUNDS
    }

    private fun knock() {
        if (isHard) asked = Random.nextInt(2, 6)
        nextTurn = SystemClock.uptimeMillis() + EVERY_MS
        deafUntil = SystemClock.uptimeMillis() + (asked - 1) * RHYTHM_MS + KNOCK_MS + ECHO_MS
        forget()
        hasAsked = true
        vibrate(LongArray(asked * 2) { if (it == 0) 0 else if (it % 2 == 0) RHYTHM_MS - KNOCK_MS else KNOCK_MS })
        repeat(asked) {
            after(it * RHYTHM_MS) {
                guest.knock(true)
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
        if (isHard && knocks == asked && joltStart == 0L && SystemClock.elapsedRealtime() - lastKnock > SETTLED_MS) {
            settle()
        } else if (now >= nextTurn && filled < FULL) {
            knock()
        } else if (knocks > 0 && joltStart == 0L && SystemClock.elapsedRealtime() - lastKnock > 2 * BETWEEN_KNOCKS_MS) {
            forget()
        }
        // The top of the bar, which is the step of the door
        guest.floor = -scene.dp(8) - 1
        guest.step(elapsed)
        number.translationX = guest.shift() * scene.unit
        number.translationY = guest.plateY() * scene.unit + bar.top + bar.height / 2f - number.top - number.height / 2f
        number.alpha = if (guest.isOpen) 0f else number.alpha
    }

    private companion object {
        const val NEEDED = 3
        const val ROUNDS = 2

        /** How long nothing more has to be heard, in the hard version. */
        const val SETTLED_MS = 1_200L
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
        const val REBOUND_MS = 150L

        const val KNOCK_MS = 35L
        const val RHYTHM_MS = 280L
        const val ECHO_MS = 400L
        const val FIRST_TURN_MS = 900L
        const val EVERY_MS = 6_000L
        const val PATIENCE_MS = 2_500L
        const val AFTER_TOUCH_MS = 300L
    }
}
