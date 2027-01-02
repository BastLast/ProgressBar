package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.Button
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.isCalm
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/**
 * Do nothing: after a second the bar fills by itself, slowly at first, and any touch empties it. The button is only there to be tempting.
 *
 * In the hard version it lasts longer, the button begs, and the bar seems to be stuck near its end.
 */
class HandsOff : Level(R.layout.one_button) {
    private var touched = false

    /** Nobody is late at doing nothing: only a touch loses it. */
    override val hasFuse = false

    /** How long nothing was touched, and how far the bar has got since. */
    private var calm = 0f
    private var reached = 0f

    /** How long the bar has been stuck, in the hard version. */
    private var stuck = 0f
    private val button by lazy { findViewById<Button>(R.id.button) }

    /** Silence, as nothing is to be done: only what is no part of it is heard. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.PRESS && sound != Sound.STEP) {
            super.play(sound, speed, share)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Nobody touches the screen, which would go out before the bar is full
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        every(STEP_MS) {
            calm += STEP_MS / 1_000f
            if (isHard) tempt()
            if (!isHard || reached < STOP || stuck > LASTS) reached += STEP_MS / 1_000f * hard(12.5f, 5f) * ((calm - 1) / 2).coerceIn(0f, 1f)
            filled = reached.toInt().coerceAtMost(FULL)
            if (filled == FULL && !touched) {
                earn(Achievement.COOL_HEAD)
            }
        }
    }

    /** It hops, asks, then swells: each time a little more. */
    private fun tempt() {
        if (reached >= STOP) stuck += STEP_MS / 1_000f
        val asks = if (filled > 50) "?" else if (filled > 30) "!" else "+"
        if (button.text.toString() != asks) button.text = asks
        if (isCalm) return
        val beat = calm % 1.4f
        button.translationY = if (filled > 12 && beat < 0.4f) -sin(beat / 0.4f * PI.toFloat()) * 14 * resources.displayMetrics.density else 0f
        val swell = if (stuck > 0 && stuck < LASTS) 1 + 0.22f * abs(sin(calm * 7)) else 1f
        button.scaleX = swell
        button.scaleY = swell
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            fail()
            // An answer to a question of the game is no touch of the level, and leaves the bar where it is
            if (filled == 0) {
                touched = true
                calm = 0f
                reached = 0f
            }
        }
        return super.dispatchTouchEvent(event)
    }

    private companion object {
        const val STEP_MS = 40L

        /** Where the bar gets stuck, and for how many seconds. */
        const val STOP = 86f
        const val LASTS = 3f
    }
}
