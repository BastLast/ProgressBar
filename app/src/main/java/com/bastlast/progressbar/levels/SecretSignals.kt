package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound

/**
 * Send back the short and long vibrations of the phone: three of them, then four, then five. Only the hand
 * can tell them apart, until a clue is asked for: the button then blinks along. They come again after a mistake, or
 * when nothing is answered.
 */
class SecretSignals : Level(R.layout.one_button) {
    override val isStepFelt = false

    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val button: View by lazy { findViewById(R.id.button) }

    /** The signals to send back, true for the long ones. */
    @VisibleForTesting
    internal var message = newMessage()
        private set

    @VisibleForTesting
    internal var listening = false
        private set
    private var answered = 0
    private var pressedAt = 0L
    private var lastMove = 0L

    /** Nothing is heard while the hand listens. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.PRESS && sound != Sound.HINT && sound != Sound.ACHIEVEMENT) {
            super.play(sound, speed, share)
        }
    }

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        button.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> pressedAt = event.eventTime
                MotionEvent.ACTION_UP -> if (listening && pressedAt > 0) answer(event.eventTime - pressedAt > LONG_PRESS_MS)
            }
            false
        }
        every(500) {
            if (listening && !button.isPressed && SystemClock.uptimeMillis() - lastMove > SILENCE_MS) {
                send()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        send()
    }

    override fun onPause() {
        super.onPause()
        vibrator?.cancel()
    }

    /** Never all alike, so that there is something to tell apart. */
    private fun newMessage(): List<Boolean> {
        val length = FIRST_LENGTH + filled / STEP
        return generateSequence { List(length) { listOf(true, false).random() } }.first { it.distinct().size == 2 }
    }

    private fun send() {
        listening = false
        answered = 0
        pressedAt = 0
        button.alpha = DIM
        val timings = message.flatMap { long -> listOf(GAP_MS, if (long) LONG_MS else SHORT_MS) }.toLongArray()
        timings[0] = PAUSE_MS
        vibrate(timings)
        if (clues > 0) blink(timings)
        after(timings.sum() + GAP_MS) {
            listening = true
            lastMove = SystemClock.uptimeMillis()
            button.alpha = 1f
        }
    }

    /** Lit for as long as the phone vibrates: the [timings] are those of a silence, then a pulse, over and over. */
    private fun blink(timings: LongArray) {
        var at = 0L
        timings.forEachIndexed { index, lasts ->
            at += lasts
            after(at) { button.alpha = if (index % 2 == 0) 1f else DIM }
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

    private fun answer(long: Boolean) {
        lastMove = SystemClock.uptimeMillis()
        if (long != message[answered]) {
            shake()
            send()
            return
        }
        answered++
        if (answered == message.size) {
            filled += STEP
            if (filled < FULL) {
                message = newMessage()
                send()
            }
        }
    }

    private companion object {
        const val FIRST_LENGTH = 3
        const val STEP = 34
        const val SHORT_MS = 90L
        const val LONG_MS = 500L
        const val GAP_MS = 300L
        const val PAUSE_MS = 900L
        const val LONG_PRESS_MS = 280L
        const val SILENCE_MS = 7_000L
        const val DIM = 0.25f
    }
}
