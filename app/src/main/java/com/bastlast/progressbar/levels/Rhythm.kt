package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R

/**
 * Follow the rhythm: once on the right, twice on the left, over and over. It may be joined at any beat. A stand full of
 * people follows it: see [DrumStand].
 *
 * In the hard version a third drum wants three strokes, either way round, and nobody waits long for the next stroke.
 */
class Rhythm : Level(R.layout.rhythm) {
    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene15, behind = true, step = ::step, draw = { stand.draw(this) }) }
    private val stand by lazy { DrumStand(scene) }
    private val keys by lazy { (if (isHard) listOf(R.id.left, R.id.third, R.id.right) else listOf(R.id.left, R.id.right)).map { findViewById<Button>(it) } }
    override val fuse = 25

    /** The last presses since the last mistake, as many as the rhythm has. */
    private var played = ""

    /** Seconds since the last of them, in the hard version. */
    private var since = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isHard) {
            stand.places = listOf(-170f, 0f, 170f)
            stand.strokes = listOf(2, 3, 1)
            findViewById<View>(R.id.third).isVisible = true
        }
        scene.isVisible = true
        scene.outlives = true
        findViewById<View>(R.id.level).doOnLayout { lay() }
    }

    /** The buttons are the skins of the instruments, which show what was written on them. */
    private fun lay() {
        keys.forEach { key ->
            key.background = null
            key.textSize = 0f
            key.updateLayoutParams {
                width = (WIDE * scene.unit).toInt()
                height = (WIDE * scene.unit).toInt()
            }
        }
    }

    /** The middle of what each button is the skin of, in the drawing. */
    @VisibleForTesting
    internal val places get() = keys.mapIndexed { index, key -> Triple(key, stand.places[index], stand.axis) }

    override fun press(view: View) {
        stand.hit(keys.indexOf(view))
        val rhythm = if (isHard) HARD_RHYTHM else RHYTHM
        since = 0f
        played = (played + when (view.id) {
            R.id.right -> RIGHT
            R.id.left -> LEFT
            else -> MIDDLE
        }).takeLast(if (isHard) HARD_BEATS else BEATS)
        if (rhythm.any { played in it }) {
            filled += if (isHard) 5 else 9
        } else {
            played = ""
            stand.miss()
            fail()
        }
    }

    private fun step(seconds: Float) {
        // At each drawing, as their own layout moves them once they have their size
        places.forEach { (view, x, y) -> scene.put(view, x, y) }
        if (isHard && !isFallen && played.isNotEmpty() && filled < FULL) {
            since += seconds
            stand.doubt = ((since - 0.4f) / (LATE - 0.4f)).coerceIn(0f, 1f)
            if (since > LATE) fall()
        }
        stand.full = filled / FULL.toFloat()
        stand.step(seconds)
    }

    private companion object {
        const val RIGHT = 'R'
        const val LEFT = 'L'
        const val MIDDLE = 'M'
        const val BEATS = 3
        const val HARD_BEATS = 6
        const val WIDE = 124f
        const val LATE = 1f

        /** Long enough to hold all the beats from wherever they start. */
        val RHYTHM = listOf("RLLRL")
        val HARD_RHYTHM = listOf("RLLMMMRLLMMM", "RMMMLLRMMMLL")
    }
}
