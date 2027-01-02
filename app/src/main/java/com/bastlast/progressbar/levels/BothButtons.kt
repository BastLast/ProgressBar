package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.random.Random

/**
 * Hold both buttons at once: each pulls one end of a cradle up, see [WindowCradle].
 *
 * In the hard version one winch is faster than the other, now this one, now that one: let go of it for a moment before
 * the cradle leans too far.
 */
class BothButtons : Level(R.layout.two_buttons) {
    private val scene: Scene by lazy { Scene(this, R.string.scene24, behind = true, step = ::step, draw = { cradle.draw(this) }) }
    private val cradle by lazy { WindowCradle(scene) }
    private val left by lazy { findViewById<View>(R.id.left) }
    private val right by lazy { findViewById<View>(R.id.right) }
    override val fuse = 25

    /** How high each end is, from 0 to 100, in the hard version. */
    private var ends = floatArrayOf(0f, 0f)
    private var faster = Random.nextInt(2)
    private var spell = Random.nextFloat() + LONG_SPELL

    /** How much higher the left end is. */
    @VisibleForTesting
    internal val leaning get() = ends[0] - ends[1]

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.isVisible = true
        scene.outlives = true
        if (!isHard) every(30) { filled += if (left.isPressed && right.isPressed) 2 else -4 }
    }

    private fun step(seconds: Float) {
        cradle.isLeft = left.isPressed
        cradle.isRight = right.isPressed
        val middle = IntArray(2).also(left::getLocationInWindow)
        cradle.keyX = -scene.toX(middle[0] + left.width / 2f)
        cradle.keyY = scene.toY(middle[1] + left.height / 2f)
        if (isHard && !isFallen) pull(seconds)
        cradle.high = filled / FULL.toFloat()
        cradle.lean = when {
            isHard -> leaning * DEGREES
            cradle.isLeft == cradle.isRight -> 0f
            else -> if (cradle.isLeft) 8f else -8f
        }
        bar.rotation += (cradle.lean - bar.rotation) * min(1f, 9 * seconds)
        cradle.step(seconds)
    }

    private fun pull(seconds: Float) {
        if (filled == FULL) return
        // Not before it is pulled: who never lets go always leans too far
        if (cradle.isLeft || cradle.isRight) spell -= seconds
        if (spell < 0) {
            spell = LONG_SPELL + Random.nextFloat()
            faster = 1 - faster
        }
        val isNone = !cradle.isLeft && !cradle.isRight
        for (end in 0..1) {
            val isHeld = if (end == 0) cradle.isLeft else cradle.isRight
            ends[end] = max(0f, ends[end] + seconds * if (isHeld) { if (end == faster) FAST else SLOW } else if (isNone) -SINKING else 0f)
        }
        filled = min(ends[0], ends[1]).toInt()
        if (abs(leaning) > TOO_FAR) fall()
    }

    private companion object {
        const val FAST = 24f
        const val SLOW = 14f
        const val SINKING = 5f

        /** How much higher an end may be, and what that is in degrees. */
        const val TOO_FAR = 17f
        const val DEGREES = 0.8f
        const val LONG_SPELL = 1.9f
    }
}
