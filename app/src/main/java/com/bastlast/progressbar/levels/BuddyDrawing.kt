package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The button that runs away in RunawayButton, and is found in the snow in HoldButton. Drawn the same on iPhone, in BuddyDrawing.swift.

/**
 * What a button needs to be somebody: two eyes over its top edge, and two legs under it, which run as it does. The button
 * itself is that of the phone. [shut] closes its eyes, [worn] makes it sweat.
 */
internal fun Crayon.buddy(x: Float, y: Float, size: Float, lookX: Float, lookY: Float, shut: Float, run: Float, air: Float, worn: Float) {
    at(x, y, wide = size, high = size) {
        for (side in floatArrayOf(-1f, 1f)) {
            val step = sin(run + side * PI.toFloat() / 2)
            val footX = side * 24 + step * 12
            val footY = 46 - max(0f, cos(run + side * PI.toFloat() / 2)) * 7 * min(1f, abs(run)) + air * 5
            line(side * 22, 28f, footX, footY, shade(0.7f), 7f)
            line(footX, footY, footX + 9, footY, shade(0.7f), 7f)
            disc(side * 19, -33f, 14f, ground)
            disc(side * 19, -33f, 12f, ink)
            if (shut > 0.6f) {
                arc(side * 19, -36f, 7f, 20f, 140f, ground, 3f)
            } else {
                disc(side * 19 + lookX * 5, -34 + lookY * 5, 5f, ground)
            }
        }
        if (worn > 0.1f) {
            each(3) { drop ->
                val way = mod(time * 1.4f + drop / 3, 1f)
                val side = either(drop == 1f, 1f, -1f)
                disc(side * (38 + way * 26), -40 - 26 * sin(way * PI.toFloat()) + drop * 4, 2 + worn * 2.5f, ink.faded(worn * (1 - way)))
            }
        }
    }
}

/** One of the ledges it runs to, which gives a little under it. */
internal fun Crayon.ledge(x: Float, y: Float, half: Float, weight: Float, called: Float) {
    val low = y + weight * 4
    box(x - half, low, x + half, low + 12, 6f, shade(0.34f))
    line(x - half + 8, low + 2.5f, x + half - 8, low + 2.5f, pick(called > 0, fill, shade(0.55f)), 3f)
    for (side in floatArrayOf(-1f, 1f)) { line(x + side * (half - 16), low + 12, x + side * (half - 30), low + 26, shade(0.24f), 6f) }
}

/** The dust of a start. */
internal fun Crayon.dust(x: Float, y: Float, age: Float) {
    if (age > 0.4f) return
    each(5) { puff -> disc(x + (puff - 2) * (14 + age * 70), y - 4 - age * 24 * mod(puff, 2f), 3 + age * 16, ink.faded(0.5f - age * 1.25f)) }
}
