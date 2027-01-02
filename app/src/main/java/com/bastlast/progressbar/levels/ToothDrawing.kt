package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.sin

// The tooth that waits for its Toothpaste, and its bathroom. Drawn the same on iPhone, in ToothDrawing.swift.

/** The bar is a shelf over the basin: what stands on it, and what holds it. */
internal fun Crayon.bathroom(reach: Float) {
    for (side in floatArrayOf(-1f, 1f)) {
        box(side * (reach - 46) - 5, 8f, side * (reach - 46) + 5, 26f, 3f, shade(0.34f))
        disc(side * (reach - 46), 27f, 5f, shade(0.34f))
    }
    // A glass with two brushes, a soap on its dish, a bottle
    line(-reach + 62, -34f, -reach + 46, -86f, shade(0.5f), 5f)
    line(-reach + 66, -34f, -reach + 82, -80f, fill, 5f)
    line(-reach + 46, -86f, -reach + 50, -72f, shade(0.8f), 11f)
    line(-reach + 82, -80f, -reach + 78, -67f, shade(0.8f), 11f)
    box(-reach + 44, -50f, -reach + 86, -9f, 5f, shade(0.3f))
    box(reach - 176, -16f, reach - 112, -9f, 4f, shade(0.34f))
    box(reach - 168, -32f, reach - 120, -16f, 9f, shade(0.6f))
    box(reach - 86, -56f, reach - 50, -9f, 7f, shade(0.3f))
    box(reach - 76, -70f, reach - 60, -54f, 3f, shade(0.5f))
    line(reach - 68, -70f, reach - 88, -74f, shade(0.5f), 6f)
}

/** The brush held out under the neck, its hairs up. */
internal fun Crayon.brush(left: Float, right: Float, y: Float) {
    each(11) { tuft ->
        val x = left + 8 + tuft * 9
        if (x < right - 20) line(x, y + 4, x, y + 17, shade(0.85f), 6f)
    }
    line(left + 4, y + 23, right + 60, y + 23, shade(0.45f), 11f)
}

/**
 * The tooth, which holds the handle: it opens its mouth wider and wider as the paste comes, sulks when it is taken back, and
 * shines at the end.
 */
internal fun Crayon.tooth(x: Float, y: Float, come: Float, sulk: Float, glad: Float) {
    val hop = glad * abs(sin(time * 12)) * 8 + come * abs(sin(time * 7)) * 2
    // An arm on the handle, and the other one in the air when all is well
    line(x - 20, y - hop, x - 36, y + 42 - hop * 0.5f, ink, 6f)
    line(x - 36, y + 42 - hop * 0.5f, x - 24, y + 78, ink, 6f)
    disc(x - 24, y + 78, 6f, ink)
    line(x + 20, y - hop, x + 36, y + 16 - hop - 34 * glad, ink, 6f)
    at(x, y - hop, turn = 3 * sin(time * 2)) {
        fill(from(-27f, -24f) {
            curve(-27f, -44f, -8f, -40f, 0f, -34f)
            curve(8f, -40f, 27f, -44f, 27f, -24f)
            curve(28f, -4f, 20f, 4f, 18f, 30f)
            curve(14f, 40f, 6f, 30f, 5f, 16f)
            curve(3f, 10f, -3f, 10f, -5f, 16f)
            curve(-6f, 30f, -14f, 40f, -18f, 30f)
            curve(-20f, 4f, -28f, -4f, -27f, -24f)
            close()
        }, ink)
        for (side in floatArrayOf(-1f, 1f)) {
            if (glad > 0.5f) {
                arc(side * 10, -18f, 5f, 200f, 140f, ground, 3f)
            } else {
                // It looks at the tube
                disc(side * 10 - 2, -19f, 4f, ground)
            }
            if (sulk > 0.3f) line(side * 15, -29f, side * 5, -25f, ground, 3f)
        }
        val open = 2 + 5 * come
        if (sulk > 0.3f) {
            arc(0f, 2f, 6f, 200f, 140f, ground, 3f)
        } else {
            oval(-6f, -7f, 6f, -7 + open * 1.6f, ground)
        }
        if (glad > 0.1f) {
            for (side in floatArrayOf(-1f, 1f)) { star(side * 36, -34 + side * 8, 9 * glad) }
        }
    }
}

/** A gleam, with four points. */
internal fun Crayon.star(x: Float, y: Float, size: Float) {
    at(x, y, turn = 20 * sin(time * 5)) {
        fill(through(0f, -size, size * 0.24f, -size * 0.24f, size, 0f, size * 0.24f, size * 0.24f, 0f, size, -size * 0.24f, size * 0.24f, -size, 0f, -size * 0.24f, -size * 0.24f), ink)
    }
}
