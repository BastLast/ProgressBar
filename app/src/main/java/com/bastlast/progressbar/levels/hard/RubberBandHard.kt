package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withRotation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.sin

/**
 * What only the HARDCORE version of [RubberBand] has: a trapeze, which swings over the acrobat. He is to be shot as it
 * comes over him, three times, and it swings faster each time.
 */
internal class Trapezes(private val scene: Scene) {
    var caught = 0
        private set

    /** Seconds since he caught it, while he hangs from it, and where it was. */
    private var since: Float? = null
    private var from = 0f
    private var phase = 0f

    val holds get() = since != null
    val isSwinging get() = (since ?: SWING_S) < SWING_S
    private val turns get() = TURNS[caught.coerceAtMost(COUNT - 1)]

    /** How far beside him it will be in so many seconds, if he is not on it. */
    fun beside(seconds: Float = 0f) = WIDE * sin(phase + seconds * turns)

    /** Once he is on it, it takes him for a swing and back. */
    private val away: Float
        get() {
            val share = ((since ?: return beside()) / SWING_S).coerceAtMost(1f)
            return from * (1 - share) + sin(share * 2 * PI.toFloat()) * 60
        }

    /** How high its bar is on the drawing, when it hangs straight. */
    private val bar get() = -JUMP - ARMS - 7
    val lean get() = Math.toDegrees(-asin(away / (bar - scene.edges.top + HUNG)).toDouble()).toFloat()
    val feet get() = bar + ARMS

    fun step(seconds: Float) {
        val hanging = since
        if (hanging != null) since = hanging + seconds else phase += seconds * turns
    }

    fun isCaught(): Boolean {
        if (caught == COUNT || abs(beside()) > NEAR) return false
        from = beside()
        caught++
        since = 0f
        return true
    }

    fun goOn() {
        if (!holds) return
        since = null
        phase = 0f
    }

    fun Canvas.trapeze() {
        if (caught == COUNT && !holds) return
        val home = RubberBand.PERCH
        withRotation(lean, home, scene.edges.top - HUNG) {
            for (side in listOf(-1, 1)) drawLine(home + side * 26, scene.edges.top - 60, home + side * 26, bar, scene.line(scene.shade(0.5f), 3f))
            drawLine(home - 30, bar, home + 30, bar, scene.line(scene.ground, 12f))
            drawLine(home - 30, bar, home + 30, bar, scene.line(scene.fill, 6f))
        }
    }

    companion object {
        const val COUNT = 3

        /** How high he is shot, and the seconds it takes: it has gone on swinging meanwhile. */
        const val JUMP = 22f
        const val FLIGHT_S = 0.221f

        /** How far over the screen it is hung. */
        const val HUNG = 700f

        /** From his feet to his hands. */
        private const val ARMS = 95f * Acrobat.SIZE

        /** How far it swings on each side, and how far from him he still catches it. */
        private const val WIDE = 115f
        private const val NEAR = 38f
        private const val SWING_S = 0.9f
        private val TURNS = floatArrayOf(2.3f, 2.7f, 3.1f)
    }
}
