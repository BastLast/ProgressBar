package com.bastlast.progressbar.levels

import android.graphics.Canvas
import kotlin.random.Random

/** What only the HARDCORE version of [Hourglass] has: somebody stuck in its neck, and a glass that does not like it. */
internal class Plug {
    /** How much sand has to be gone for it to happen. */
    private val places = listOf(0.2f + Random.nextFloat() * 0.15f, 0.55f + Random.nextFloat() * 0.2f)
    private var times = 0
    private var pushed = 0f
    private var freed = 0f

    var isStuck = false
        private set
    val isBroken get() = pushed > HOLDS_S

    fun step(seconds: Float, gone: Float, isOver: Boolean, isUpright: Boolean) {
        if (!isStuck) {
            pushed = (pushed - seconds * 2).coerceAtLeast(0f)
            if (isOver && times < places.size && gone > places[times]) {
                isStuck = true
                freed = 0f
                times++
            }
            return
        }
        if (isOver) pushed += seconds
        freed = if (isUpright) freed + seconds else 0f
        if (freed > FALLS_S) isStuck = false
    }

    fun Canvas.cracks(scene: Scene) {
        val share = (pushed / HOLDS_S * CRACKS.size).toInt().coerceAtMost(CRACKS.size)
        for (crack in CRACKS.take(share)) drawPath(crack, scene.line(scene.ink, 3f))
    }

    private companion object {
        /** How long the glass bears it, and how long it takes to fall out of the neck. */
        const val HOLDS_S = 2.4f
        const val FALLS_S = 0.35f

        val CRACKS = listOf(
            told("M 6 4 L 14 14 L 12 22 L 24 30"), told("M -6 6 L -15 12 L -13 24 L -26 34"), told("M 24 30 L 22 42 L 34 48"),
            told("M -26 34 L -22 46 L -36 54 L -32 64"), told("M 34 48 L 44 46 L 52 60 L 48 74"), told("M 14 14 L 2 26 L 6 40")
        )
    }
}
