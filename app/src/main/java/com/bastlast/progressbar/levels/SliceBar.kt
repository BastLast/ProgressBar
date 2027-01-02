package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * The bar is not too empty but too long: slice off what it cannot fill. What is left stretches back to its length, fuller
 * each time. See [CrabCut]. In the hard version there is only
 * one cut, as near again, and what fills the bar comes and goes.
 */
class SliceBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene43, behind = true, step = ::step, draw = { crab.draw(this) }, touch = ::touch) }
    private val crab by lazy { CrabCut(scene) }
    override val fuse = 15
    private var seconds = 0f
    private var start: PointF? = null

    /** How full it is, and where it ends while it grows back, as parts of its length. */
    private var full = FILLED
    private var end = 1f

    /** Whether it stretches, after a cut in what was empty, rather than grows again. */
    private var isStretching = false
    private var rest = 0f
    private var solved = false
    private var cuts = 0

    /** What fills the bar pushes against the void in jolts; in the hard version it goes and comes back. */
    @VisibleForTesting
    internal val content get() = if (isStretching) full * end else min(end, full + if (isHard) HARD_PUSH * (1 + cos(seconds * 1.7f)) / 2 else max(0f, sin(seconds * 4)) * PUSH)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams { height = (THICKNESS_DP * resources.displayMetrics.density).toInt() }
        bar.isInvisible = true
        scene.isVisible = true
        // What was cut off falls
        scene.outlives = true
        filled = (full * FULL).toInt()
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> start = PointF(finger.x, finger.y)
            MotionEvent.ACTION_MOVE -> start?.takeIf { isReady }?.let {
                if (min(it.y, finger.y) < -HALF && max(it.y, finger.y) > HALF) cut(it.x - (finger.x - it.x) * it.y / (finger.y - it.y))
            }
            // A stroke that began or ended in the bar cuts it all the same, and so does a mere touch, for who does not slice well
            MotionEvent.ACTION_UP -> start?.let {
                if (abs(finger.y - it.y) > 20 && min(it.y, finger.y) < HALF && max(it.y, finger.y) > -HALF) {
                    cut(it.x + (finger.x - it.x) * (-it.y / (finger.y - it.y)).coerceIn(0f, 1f))
                } else if (abs(finger.y) < REACH && hypot(finger.x - it.x, finger.y - it.y) < 24) {
                    cut(finger.x)
                }
                start = null
            }
        }
    }

    /** Not while it grows back. */
    private val isReady get() = !solved && end >= 1

    private fun cut(x: Float) {
        start = null
        val place = (x / scene.reach + 1) / 2
        val content = content
        if (!isReady || place < 0.03f || place > end - 0.01f) {
            return
        }
        cuts++
        play(Sound.SLICE)
        if (place >= content - TOO_SHORT) {
            crab.drop(place, end, false)
            end = place
            solved = place - content < hard(CLOSE_ENOUGH, HARD_CLOSE)
            rest = GONE_SECONDS
            if (isHard && !solved) return fall()
            if (solved && cuts == 1) {
                earn(Achievement.STEADY_HAND)
            }
            if (!solved) {
                isStretching = true
                full = content / place
                filled = (full * FULL).toInt()
            }
        } else {
            // Cut in what is full: it falls, and grows again
            if (isHard) return fall()
            crab.drop(place, end, false)
            crab.drop(place, content, true)
            end = place
            rest = REST_S
            shake()
        }
    }

    private fun step(elapsed: Float) {
        seconds += if (solved) 0f else elapsed
        rest -= elapsed
        if (solved) {
            // Once what was cut off is out of the way, it takes the whole place
            if (rest < 0) end += elapsed * 2
        } else if (end < 1 && rest < 0) {
            end = min(1f, end + elapsed * if (isStretching) 1.6f else 1f)
            if (end == 1f) isStretching = false
        }
        crab.end = min(1f, end)
        crab.full = if (solved) crab.end else content
        crab.isDone = solved
        crab.step(elapsed)
        if (solved && end >= 1f && filled < FULL) filled = FULL
    }

    private companion object {
        const val THICKNESS_DP = 34
        const val HALF = 17f
        const val REACH = 32f
        const val FILLED = 0.61f
        const val PUSH = 0.012f
        const val CLOSE_ENOUGH = 0.06f
        const val TOO_SHORT = 0.03f
        const val REST_S = 0.6f
        const val GONE_SECONDS = 0.25f
        const val HARD_PUSH = 0.09f
        const val HARD_CLOSE = 0.05f
    }
}
