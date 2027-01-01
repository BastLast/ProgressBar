package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withTranslation
import kotlin.math.hypot
import kotlin.math.max

/**
 * What only the HARDCORE version of the level has: long magnets across the way, from below and from above in turn. Two
 * on each side, and the middle left free, for the halves to meet there.
 */
internal class Magnets(private val scene: Scene, end: Float) {
    private val places = PLACES.mapIndexed { index, share -> share * end to if (index % 2 == 0) 1 else -1 }

    /** Whether ink laid there would touch one. They are as round as the ink at their tip. */
    fun stops(x: Float, y: Float) = places.any { (at, side) ->
        // How far from its tip, along it: it goes on and on that way
        hypot(x - at, max(0f, WIDE - TIP - y * side)) < WIDE + INK
    }

    fun draw(canvas: Canvas) = places.forEach { (x, side) ->
        canvas.withTranslation(x, 0f) {
            val far = if (side > 0) TRAY else -scene.edges.top - 10
            scale(1f, side.toFloat())
            drawLine(0f, WIDE - TIP, 0f, far - WIDE, scene.line(scene.ground, WIDE * 2 + 7))
            drawLine(0f, WIDE - TIP, 0f, far - WIDE, scene.line(scene.shade(0.45f), WIDE * 2))
            drawLine(0f, WIDE - TIP, 0f, WIDE - TIP + 16, scene.line(scene.ink, WIDE * 2))
            drawLine(-WIDE + 1, WIDE - TIP + 27, WIDE - 1, WIDE - TIP + 27, scene.line(scene.ground, 3f))
            drawLine(-3f, WIDE - TIP + 42, -3f, far - 22, scene.line(scene.shade(0.6f), 2.5f))
        }
    }

    private companion object {
        val PLACES = listOf(-0.66f, -0.33f, 0.33f, 0.66f)

        /** Half of how wide they are, and of the ink; how far they go beyond the middle of the way. */
        const val WIDE = 9f
        const val INK = 8f
        const val TIP = 10f
    }
}
