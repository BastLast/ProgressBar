package com.bastlast.progressbar.levels

import android.view.HapticFeedbackConstants
import android.view.View
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.random.Random

/** Repeat what the squares play: three of them, then four, then five. A mistake only costs the current one. */
class Level26 : Level(R.layout.melody) {
    private val squares by lazy { listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4).map { findViewById<View>(it) } }
    private var melody = listOf<Int>()
    private var played = 0
    private var listening = false

    override fun onResume() {
        super.onResume()
        play()
    }

    private fun play() {
        listening = false
        played = 0
        melody = List(FIRST_LENGTH + filled / STEP) { Random.nextInt(squares.size) }
        squares.forEach { it.alpha = DIM }
        melody.forEachIndexed { position, square -> after(PAUSE_MS + position * NOTE_MS) { flash(square) } }
        after(PAUSE_MS + melody.size * NOTE_MS) { listening = true }
    }

    private fun flash(square: Int) {
        squares[square].alpha = 1f
        play(Sound.STEP, Scale.higher(NOTES[square]))
        after(FLASH_MS) { squares[square].alpha = DIM }
    }

    override fun press(view: View) {
        if (!listening) {
            return
        }
        val square = squares.indexOf(view)
        flash(square)
        if (square != melody[played]) {
            view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            play(Sound.FAIL)
            play()
            return
        }
        played++
        if (played == melody.size) {
            filled += STEP
            play()
        }
    }

    private companion object {
        /** Do, mi, sol, do: a note for each square, in semitones. */
        val NOTES = listOf(0, 4, 7, 12)
        const val FIRST_LENGTH = 3
        const val STEP = 34
        const val PAUSE_MS = 900L
        const val NOTE_MS = 600L
        const val FLASH_MS = 350L
        const val DIM = 0.3f
    }
}
