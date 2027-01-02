package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.random.Random

/**
 * Repeat what the squares play: three of them, then four, then five. A mistake only costs the current one. They are four
 * singers: see [FourVoices].
 *
 * In the hard version they sing five notes, then six, then seven, and faster, and forgive nothing.
 */
class Melody : Level(R.layout.melody) {
    private val squares by lazy { listOf(R.id.square1, R.id.square2, R.id.square3, R.id.square4).map { findViewById<View>(it) } }
    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene26, behind = true, step = ::step, draw = { choir.draw(this) }) }
    private val choir by lazy { FourVoices(scene) }
    override val fuse = 60

    @VisibleForTesting
    internal var melody = listOf<Int>()
        private set
    private var played = 0

    @VisibleForTesting
    internal var listening = false
        private set
    /** The squares are the notes here. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.PRESS) super.play(sound, speed, share)
    }

    private val noteLasts get() = hard(NOTE_MS, HARD_NOTE_MS)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.isVisible = true
        scene.outlives = true
        findViewById<View>(R.id.level).doOnLayout { lay() }
    }

    /** Each square is a whole singer, who shows what it was showing. */
    private fun lay() {
        choir.stage = scene.edges.bottom - STAGE
        squares.forEachIndexed { index, square ->
            val high = choir.height(index) + 16
            square.background = null
            square.updateLayoutParams {
                width = (choir.apart * scene.unit).toInt()
                height = (high * scene.unit).toInt()
            }
        }
    }

    /** The middle of what each square is the skin of, in the drawing. */
    @VisibleForTesting
    internal val places get() = squares.mapIndexed { index, square -> Triple(square, choir.place(index), choir.stage - (choir.height(index) + 16) / 2) }

    private fun step(seconds: Float) {
        // At each drawing, as their own layout moves them once they have their size
        places.forEach { (view, x, y) -> scene.put(view, x, y) }
        choir.isListening = listening
        choir.isDone = filled == FULL
        choir.step(seconds)
    }

    override fun onResume() {
        super.onResume()
        play()
    }

    private fun play() {
        listening = false
        played = 0
        melody = List(hard(FIRST_LENGTH, HARD_LENGTH) + filled / STEP) { Random.nextInt(squares.size) }
        squares.forEach { it.alpha = DIM }
        melody.forEachIndexed { position, square -> after(PAUSE_MS + position * noteLasts) { flash(square) } }
        after(PAUSE_MS + melody.size * noteLasts) { listening = true }
    }

    private fun flash(square: Int) {
        squares[square].alpha = 1f
        choir.sing(square)
        play(Sound.STEP, Scale.higher(NOTES[square]))
        after(hard(FLASH_MS, HARD_FLASH_MS)) { squares[square].alpha = DIM }
    }

    override fun press(view: View) {
        if (!listening) {
            return
        }
        val square = squares.indexOf(view)
        if (square != melody[played]) {
            choir.suffer()
            if (isHard) return fall()
            shake()
            play()
            return
        }
        flash(square)
        played++
        if (played == melody.size) {
            filled += STEP
            if (filled < FULL) play()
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
        const val HARD_LENGTH = 5
        const val HARD_NOTE_MS = 430L
        const val HARD_FLASH_MS = 260L

        /** How high the stage is. */
        const val STAGE = 34f
    }
}
