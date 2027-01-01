package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.floor

/**
 * The bar is a window box in five pieces, with a flower in each: open, its piece is full. But their roots are linked, and
 * each one touched opens or shuts its neighbours along. Three touches are enough.
 *
 * HARDCORE: seven flowers, never the same way; and each touch takes a drop of water, of which there are few.
 */
class LinkedPieces : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene47, step = ::step, draw = { paint() }, touch = ::touch) }
    private val bed by lazy { Flowerbed(scene, on.size) }
    override val fuse = 60

    /** Chosen: half of the ways to start could never be solved. */
    private val on by lazy { if (isHard) mixed() else booleanArrayOf(false, true, true, true, false) }
    private val shown by lazy { FloatArray(on.size) { if (on[it]) 1f else 0f } }

    /** The drops left, in the HARDCORE mode. */
    private var drops = DROPS

    /** The last piece touched, and for how long: its neighbours follow it a little later. */
    private var touched = -1
    private var since = 0f

    private val pitch get() = 2 * scene.reach / on.size

    /** The second clue: the flower to touch now beats. */
    private val isBeating get() = findViewById<View>(R.id.hints).isVisible && !findViewById<View>(R.id.more).isVisible

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    /** Seven flowers can be opened from anywhere, in one way only: here, in four touches. */
    private fun mixed(): BooleanArray = BooleanArray(7) { true }.also { all -> all.indices.shuffled().take(4).forEach { piece -> for (near in piece - 1..piece + 1) if (near in all.indices) all[near] = !all[near] } }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN || finger.y < -30 || on.all { it } || drops == 0) {
            return
        }
        val piece = floor((finger.x + scene.reach) / pitch).toInt()
        if (piece !in on.indices) {
            return
        }
        play(Sound.PRESS)
        // Those still waiting for the last touch do not wait any more
        touched = piece
        since = 0f
        around(piece).forEach { on[it] = !on[it] }
        if (isHard) drops--
        filled = (on.count { it } * FULL / on.size).coerceAtMost(FULL - 1)
    }

    private fun around(piece: Int) = (piece - 1..piece + 1).filter { it in on.indices }

    private fun step(seconds: Float) {
        since += seconds
        for (piece in on.indices) {
            if (piece == touched || since > LATER || abs(piece - touched) > 1) {
                shown[piece] = shown[piece].towards(if (on[piece]) 1f else 0f, 16f, seconds)
            }
        }
        if (shown.all { it > 0.97f }) filled = FULL else if (drops == 0 && since > DRY_SECONDS) fall()
        bed.live(seconds, shown)
        // Where the box is, for the win to overflow from there
        bar.translationY = Flowerbed.MIDDLE * scene.unit
    }

    /** The first touch of the shortest way to the end: the order of the touches does not matter. */
    @VisibleForTesting
    internal fun next(): Int? = (1 until (1 shl on.size)).filter { touches ->
        on.indices.all { piece -> on[piece] != (around(piece).count { touches shr it and 1 == 1 } % 2 == 1) }
    }.minByOrNull(Integer::bitCount)?.let(Integer::numberOfTrailingZeros)

    private fun Canvas.paint() {
        bed.draw(this, shown, touched, since, beating = if (isBeating) next() else null)
        if (isHard) bed.can(this, drops, DROPS, since)
    }

    private companion object {
        const val LATER = 0.11f

        /** In the HARDCORE mode: one touch too many can be undone, no more; then how long it takes to see that it is over. */
        const val DROPS = 6
        const val DRY_SECONDS = 0.7f
    }
}
