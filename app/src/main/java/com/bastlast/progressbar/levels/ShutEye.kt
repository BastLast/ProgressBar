package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin
import kotlin.random.Random

/**
 * Take a thief along the bar, under the only eye of the monster that guards a gem, while it is shut. Seen moving, it goes
 * back to the last third it reached; standing still, it is a plant.
 *
 * HARDCORE: the monster has ears: whoever runs is caught as well.
 */
class ShutEye : Level() {
    internal enum class Eye { OPEN, SHUT, WAKING, ANGRY }

    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene72, step = ::step, draw = { shutEyeScene(this@ShutEye) }, touch = ::touch) }

    @VisibleForTesting
    internal var eye = Eye.OPEN
        private set
    private var remaining = 1.3f
    internal var lid = 1f
        private set

    internal val start get() = -scene.reach + 16
    internal val length get() = 2 * (scene.reach - 16)

    /** Where the ball is, from 0 to 1, and the last third it is sure of. */
    @VisibleForTesting
    internal var way = 0f
        private set
    private var kept = 0f

    /** Where the finger wants the ball, and where it wanted it when the eye opened. */
    private var asked = 0f
    private var seenAt = 0f
    internal var drawn = 0f
        private set
    private var grip: Float? = null
    private var misses = 0

    /** How much noise it makes, from 0 to 1, in the hard version; and how far it has walked. */
    internal var noise = 0f
        private set
    private var before = 0f
    private var haste = 0f
    private var heardAt = 0L
    internal var walked = 0f
        private set

    /** From 0 to 1, how far it is hidden behind its plant; seconds since it has the gem. */
    internal var hidden = 1f
        private set
    internal var taken = 0f
        private set

    override val fuse = 40

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        scene.takeNumber()
        bar.isInvisible = true
    }

    /** The monster wears it. */
    internal val worn get() = number.text.toString()

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val x = start + way * length
                grip = if (hypot(finger.x - x, finger.y) < GRIP) finger.x - x else null
                asked = way
                seenAt = way
            }
            MotionEvent.ACTION_MOVE -> grip?.let { push((finger.x - it - start) / length) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun push(to: Float) {
        asked = to
        when (eye) {
            Eye.SHUT, Eye.WAKING -> way = to.coerceIn(kept, 1f)
            // Until it really sees, it is not too late to stop
            Eye.OPEN -> if (lid < SEES) seenAt = to else if (abs(to - seenAt) * length > SLACK * if (misses > 1) 2 else 1) caught()
            Eye.ANGRY -> Unit
        }
        if (way > 2 / 3f) kept = 2 / 3f else if (way > 1 / 3f) kept = max(kept, 1 / 3f)
        // On the gem is at the end
        if (way > 0.99f) way = 1f
        filled = (way * FULL).toInt()
    }

    private fun caught() {
        misses++
        eye = Eye.ANGRY
        remaining = 0.9f
        way = kept
        grip = null
        shake()
        fall()
    }

    private fun step(seconds: Float) {
        remaining -= seconds
        if (remaining <= 0) {
            when (eye) {
                Eye.OPEN -> next(Eye.SHUT, 1 + Random.nextFloat())
                Eye.SHUT -> next(Eye.WAKING, 0.4f)
                Eye.WAKING, Eye.ANGRY -> {
                    next(Eye.OPEN, 0.9f + Random.nextFloat() * 0.7f)
                    seenAt = asked
                }
            }
        }
        val goal = when (eye) {
            Eye.OPEN -> 1f
            Eye.SHUT -> 0f
            Eye.WAKING -> 0.2f + sin(scene.time * 34) * 0.12f
            Eye.ANGRY -> 0.62f
        }
        lid = lid.towards(goal, 16f, seconds)
        drawn = drawn.towards(way, 24f, seconds)
        val pace = abs(drawn - before) * length / seconds.coerceAtLeast(0.001f)
        walked += (drawn - before) * length
        before = drawn
        hidden = hidden.towards(if (pace > 12 || eye == Eye.ANGRY || filled == FULL) 0f else 1f, 14f, seconds)
        if (filled == FULL) taken += seconds
        // By the clock: a slow phone draws less often, and a step there is no faster for that
        val now = SystemClock.uptimeMillis()
        val real = (now - heardAt).coerceIn(1, 500) / 1_000f
        heardAt = now
        if (isHard) listen(pace * seconds / real, real)
    }

    /** It hears who runs for long: the noise is seen to grow before that. */
    private fun listen(pace: Float, seconds: Float) {
        haste = haste.towards(pace, 5f, seconds)
        noise = (noise + (haste - QUIET) / QUIET * 3.4f * seconds).coerceIn(0f, 1f)
        if (noise == 1f && eye != Eye.ANGRY) caught()
    }

    private fun next(state: Eye, seconds: Float) {
        eye = state
        remaining = seconds
    }

    internal companion object {
        const val GRIP = 72f
        const val SLACK = 10f

        /** How open the eye is when it sees. */
        const val SEES = 0.8f

        /** Units in a second that nobody hears. */
        const val QUIET = 230f
    }
}
