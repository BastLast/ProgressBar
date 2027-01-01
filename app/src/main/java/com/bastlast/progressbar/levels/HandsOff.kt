package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound

/** Do nothing: after a second the bar fills by itself, slowly at first, and any touch empties it. The button is only there to be tempting. */
class HandsOff : Level(R.layout.one_button) {
    private var touched = false

    /** How long nothing was touched, and how far the bar has got since. */
    private var calm = 0f
    private var reached = 0f

    /** Silence, as nothing is to be done. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound == Sound.FAIL || sound == Sound.WIN) {
            super.play(sound, speed, share)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(STEP_MS) {
            calm += STEP_MS / 1_000f
            reached += STEP_MS / 1_000f * 12.5f * ((calm - 1) / 2).coerceIn(0f, 1f)
            filled = reached.toInt().coerceAtMost(FULL)
            if (filled == FULL && !touched) {
                earn(Achievement.COOL_HEAD)
            }
        }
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
    }
}
