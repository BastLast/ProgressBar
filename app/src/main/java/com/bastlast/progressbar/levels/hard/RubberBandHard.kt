package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withRotation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.random.Random

/**
 * What only the HARDCORE version of [RubberBand] has: trapezes, one after the other. The acrobat goes up as high as the
 * band was pulled low, above where it was: each pole wears a ring where the next one asks for it.
 */
internal class Trapezes {
    /** How low the band has to be pulled for each, and where it hangs. */
    private val places = listOf(-1f, 1f, -1f).map { side -> side * Random.nextInt(160, 235) }
    private val depths = (0 until COUNT).map { Random.nextInt(50, 105).toFloat() }.toMutableList().also { if (abs(it[1] - it[0]) < 25) it[1] = if (it[0] > 78) it[0] - 30 else it[0] + 30 }

    var caught = 0
        private set

    /** Seconds since he caught the last one, while he hangs from it. */
    private var since: Float? = null
    private var life = 0f

    val holds get() = since != null
    val isSwinging get() = (since ?: SWING_S) < SWING_S
    private val now get() = (if (holds) caught - 1 else caught).coerceAtMost(COUNT - 1)
    val home get() = places[now]

    /** The second sways a little, and the third more. */
    val depth get() = depths[now] + (steady ?: (sin(life * 1.7f) * 8 * now))

    /** How far it was when he was let go: it waits for him. */
    private var steady: Float? = null
    val lean get() = (since?.let { sin(it / SWING_S * 2 * PI.toFloat()) * 15 } ?: 0f) + sin(life * 1.8f) * 2
    val feet get() = bar + ARMS

    /** How high its bar is, on the drawing. */
    private val bar get() = -height(depth) - ARMS - 7

    fun step(seconds: Float) {
        life += seconds
        since = since?.plus(seconds)
    }

    fun isCaught(along: Float, height: Float): Boolean {
        if (caught == COUNT || abs(along - home) > BESIDE || abs(height - height(depth)) > height(NEAR)) return false
        caught++
        since = 0f
        return true
    }

    fun waitForHim() {
        steady = depth - depths[now]
    }

    fun goOn() {
        since = null
        steady = null
    }

    fun Canvas.marks(scene: Scene, pulled: Float) {
        if (caught == COUNT) return
        val isRight = abs(pulled - depth) < NEAR
        for (side in listOf(-1, 1)) {
            val x = side * (scene.reach - 8)
            drawRoundRect(x - 19, depth - NEAR - 3, x + 19, depth + NEAR + 3, 8f, 8f, scene.solid(scene.ground))
            drawRoundRect(x - 16, depth - NEAR, x + 16, depth + NEAR, 6f, 6f, scene.solid(if (isRight) scene.ink else scene.fill))
        }
        // Where to pull, under the trapeze
        if (!holds) for (dot in 0..4) drawCircle(home, 24f + dot * 14, 2.5f, scene.solid(scene.ink.faded(0.35f)))
    }

    fun Canvas.trapeze(scene: Scene) {
        if (caught == COUNT && !holds) return
        withRotation(lean, home, scene.edges.top - HUNG) {
            for (side in listOf(-1, 1)) drawLine(home + side * 26, scene.edges.top - 20, home + side * 26, bar, scene.line(scene.shade(0.5f), 3f))
            drawLine(home - 30, bar, home + 30, bar, scene.line(scene.ground, 12f))
            drawLine(home - 30, bar, home + 30, bar, scene.line(scene.fill, 6f))
        }
    }

    companion object {
        const val COUNT = 3

        /** How far over the screen they are hung. */
        const val HUNG = 150f

        /** From his feet to his hands. */
        private const val ARMS = 95f * Acrobat.SIZE

        /** How far from the right place the band may be pulled, downwards then beside. */
        private const val NEAR = 15f
        private const val BESIDE = 42f
        private const val SWING_S = 0.9f

        fun height(pulled: Float) = pulled * 0.35f
    }
}
