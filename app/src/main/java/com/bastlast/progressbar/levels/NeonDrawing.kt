package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

// The sign of TwoZeros, whose tube is the bar. Drawn the same on iPhone, in NeonDrawing.swift.

/** A wall at night, and the pavement below. */
internal fun Crayon.nightWall(edge: Float, low: Float) {
    each(26) { brick ->
        val x = mod(brick * 379, 2 * edge) - edge
        val y = -150 + mod(brick * 7, 17f) * 20
        if (abs(x) > 120 || y > 30) box(x, y, x + 34, y + 13, 3f, shade(0.085f))
    }
    box(-edge, low - 24, edge, low + 4, 0f, shade(0.17f))
    line(-edge, low - 24, edge, low - 24, shade(0.3f), 3f)
    each(8) { slab -> line(-edge + slab * 120, low - 22, -edge + slab * 120 - 16, low, ground.faded(0.5f), 2f) }
}

/** What the writing hangs from: the tube of the bar, held at its ends, and the board, which may go along on two wheels. */
internal fun Crayon.signBoard(reach: Float, middle: Float, wide: Float, lit: Float, isMoving: Boolean) {
    for (side in floatArrayOf(-1f, 1f)) {
        box(side * (reach + 2) - 9, -13f, side * (reach + 2) + 9, 13f, 4f, shade(0.4f))
        val x = middle + side * (wide / 2 - 26)
        line(x, 6f, x, 42f, shade(0.45f), 4f)
        if (isMoving) {
            disc(x, 12f, 8f, shade(0.6f))
            disc(x, 12f, 3f, ground)
        }
    }
    if (lit > 0) box(-reach - 8, -16f, reach + 8, 16f, 16f, fill.faded(0.16f * lit))
    box(middle - wide / 2, 40f, middle + wide / 2, 136f, 10f, shade(0.13f))
    frame(middle - wide / 2, 40f, middle + wide / 2, 136f, 10f, shade(0.38f), 3.5f)
}

/** A letter made of a tube: out, one only sees its glass; lit, it shines around. */
internal fun Crayon.neon(text: String, x: Float, y: Float, lit: Float, colour: Int) {
    if (lit > 0.02f) {
        write(text, x, y, 78f, colour.faded(0.13f * lit), 22f)
        write(text, x, y, 78f, colour.faded(0.2f * lit), 11f)
        write(text, x, y, 78f, colour.faded(lit))
    }
    write(text, x, y, 78f, shade(0.65f).faded(1 - lit), 3.5f)
}

/** The cable that a fallen letter trails, with its plug. */
internal fun Crayon.looseCable(x: Float, y: Float, low: Float, side: Float) {
    trace(from(x + side * 14, y + 22) { curve(x + side * 30, low - 4, x + side * 44, low - 34, x + side * 62, low - 15) }, shade(0.45f), 3f)
    box(x + side * 66 - 6, low - 21, x + side * 66 + 6, low - 10, 3f, shade(0.6f))
    line(x + side * 74, low - 18, x + side * 78, low - 18, shade(0.75f), 2f)
    line(x + side * 74, low - 13, x + side * 78, low - 13, shade(0.75f), 2f)
}

/** Where the current does not get through. */
internal fun Crayon.fizz(x: Float, y: Float, left: Float) {
    each(6) { spark ->
        val way = spark * PI.toFloat() / 3 + 0.4f
        val far = 20 + (1 - left) * 40
        line(x + far * cos(way), y + far * sin(way), x + (far + 9 * left) * cos(way), y + (far + 9 * left) * sin(way), fill.faded(left * 2), 3f)
    }
}

/** A moth, which cannot help it. */
internal fun Crayon.moth(x: Float, y: Float, lean: Float) {
    val beat = 0.35f + 0.65f * abs(sin(time * 17))
    at(x, y, turn = lean) {
        for (side in floatArrayOf(-1f, 1f)) {
            at(0f, 0f, wide = side * beat) {
                fill(through(1f, -4f, 15f, -12f, 17f, 0f, 9f, 3f, 12f, 10f, 2f, 5f), shade(0.72f))
                disc(11f, -5f, 2f, shade(0.35f))
            }
            line(side * 1, -8f, side * 5, -14f, shade(0.85f), 1.5f)
        }
        oval(-3f, -8f, 3f, 8f, ink)
        for (side in floatArrayOf(-1f, 1f)) { disc(side * 1.6f, -6f, 1.1f, ground) }
    }
}

/** How a tube comes on: not at once. */
internal fun Crayon.flickering(lit: Float): Float = either(lit <= 0.02f || lit >= 0.98f, lit, max(0f, lit - 0.7f * max(0f, sin(time * 47) * sin(time * 31))))
