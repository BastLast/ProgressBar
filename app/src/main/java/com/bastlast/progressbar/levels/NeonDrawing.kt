package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

// The sign of MissingZero, whose tube is the bar. Drawn the same on iPhone, in NeonDrawing.swift.

/** The roofs far away under the stars, the top of a wall just over the bar, and the pavement below. */
internal fun Crayon.nightStreet(edge: Float, reach: Float, low: Float) {
    // None over the number nor the moon
    each(34) { star ->
        val x = (mod(star * 0.5698f + 0.33f, 1f) * 2 - 1) * edge
        if (abs(x) > 105 && abs(x + reach * 0.52f) > 52) disc(x, -76 - mod(star * 0.7549f, 1f) * 145, 1.1f + mod(star, 3f) * 0.5f, shade(0.3f + 0.15f * mod(star, 4f)))
    }
    each(24) { house ->
        val x = (house - 12) * 40
        val top = -52 - mod(house * 17, 13f)
        box(x, top, x + 41, -30f, 0f, shade(0.1f))
        if (abs(x + 20) > 100) {
            if (mod(house, 3f) == 1f) box(x + 10, top + 7, x + 15, top + 13, 1f, shade(0.45f))
            if (mod(house, 4f) == 2f) box(x + 25, top + 6, x + 30, top + 12, 1f, shade(0.3f))
        }
    }
    // An aerial and a chimney, on the wall
    val roof = reach * 0.56f
    line(roof, -34f, roof, -98f, shade(0.4f), 3f)
    each(4) { rod -> line(roof - 20 + rod * 3, -94 + rod * 9, roof + 20 - rod * 3, -94 + rod * 9, shade(0.4f), 2.5f) }
    box(roof + 42, -64f, roof + 72, -30f, 0f, shade(0.22f))
    box(roof + 38, -70f, roof + 76, -60f, 2f, shade(0.32f))
    box(-edge, -32f, edge, low, 0f, shade(0.05f))
    each(26) { brick ->
        val x = (mod(brick * 0.5698f, 1f) * 2 - 1) * edge
        val y = -14 + mod(brick * 7, 11f) * 20
        box(x, y, x + 34, y + 13, 3f, shade(0.11f))
    }
    box(-edge, -36f, edge, -25f, 0f, shade(0.2f))
    line(-edge, -36f, edge, -36f, shade(0.34f), 2.5f)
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

/** Where a letter was: the plate behind it, and the two contacts that held it. */
internal fun Crayon.emptySocket(x: Float, y: Float) {
    box(x - 24, y - 37, x + 24, y + 37, 9f, ground)
    frame(x - 24, y - 37, x + 24, y + 37, 9f, shade(0.3f), 2f)
    for (side in floatArrayOf(-1f, 1f)) {
        box(x - 10, y + side * 33 - 4, x + 10, y + side * 33 + 4, 2f, shade(0.5f))
        line(x - 5, y + side * 29, x - 5, y + side * 23, shade(0.75f), 2.5f)
        line(x + 5, y + side * 29, x + 5, y + side * 23, shade(0.75f), 2.5f)
    }
}

/** The current jumps out of a contact. */
internal fun Crayon.spark(x: Float, y: Float, left: Float) {
    disc(x, y, 7 * left, fill.faded(0.35f))
    disc(x, y, 3.5f * left, fill)
    each(7) { ray ->
        val way = ray * PI.toFloat() * 2 / 7 + 0.3f
        val far = 6 + (1 - left) * (14 + 5 * mod(ray, 3f))
        line(x + far * cos(way), y + far * sin(way), x + (far + 7 * left) * cos(way), y + (far + 7 * left) * sin(way), fill.faded(left * 2), 2.5f)
    }
}

/** Full and round; and, once [lit] in the sign, its last 0. */
internal fun Crayon.moon(turn: Float, lit: Float) {
    at(0f, 0f, turn = turn, wide = 1 - 0.2f * lit) {
        disc(0f, 0f, 50f, ink.faded(0.06f * (1 - lit)))
        disc(0f, 0f, 39f, ink.faded(0.1f * (1 - lit)))
        disc(0f, 0f, 29f, shade(0.95f).faded(1 - lit))
        val sea = shade(0.74f).faded(1 - lit)
        disc(-10f, -9f, 8f, sea)
        disc(11f, 5f, 6f, sea)
        disc(-5f, 14f, 4.5f, sea)
        disc(12f, -13f, 3.5f, sea)
        disc(-18f, 5f, 2.5f, sea)
        disc(2f, -20f, 2f, sea)
    }
    if (lit > 0) neon("0", 0f, 0f, lit, ink)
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
