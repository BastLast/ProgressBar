package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

// The two queues of OtherQueue, at the tills of a shop. Drawn the same on iPhone, in CheckoutDrawing.swift.

/** A belt, which is a bar, and its till, whose light blinks as it serves. */
internal fun Crayon.checkout(left: Float, right: Float, y: Float, filled: Float, colour: Int, busy: Float, rank: Int) {
    box(left - 8, y - 12, right + 6, y + 16, 12f, shade(0.24f))
    box(left, y - 9, right, y + 9, 9f, track)
    box(left, y - 9, left + max(18f, (right - left) * filled), y + 9, 9f, colour)
    line(left + 22, y + 16, left + 22, y + 32, shade(0.24f), 7f)
    line(right - 30, y + 16, right - 30, y + 32, shade(0.24f), 7f)
    line(left + 8, y + 33, right - 14, y + 33, shade(0.16f), 3f)
    // The till, and the number of the queue on its pole
    line(right - 4, y - 14, right - 4, y - 70, shade(0.34f), 4f)
    box(right - 17, y - 88, right + 9, y - 66, 5f, pick(busy > 0.05f, colour, shade(0.34f)))
    write(pick(rank == 0, "1", "2"), right - 4, y - 77, 15f, pick(busy > 0.05f, ground, shade(0.8f)))
}

/**
 * Somebody in a queue, from their feet: one of four heads, looking at the other queue or ahead, up in the air when they
 * hop, and leaning when they cannot stand it any more.
 */
internal fun Crayon.customer(x: Float, y: Float, kind: Float, colour: Int, colourOfFace: Int, look: Float, itch: Float, glad: Float) {
    at(x, y, turn = sin(time * 22) * itch * 6 + itch * look * 8) {
        val beat = sin(time * 3 + kind * 2) * 0.8f
        line(-5f, -9f, -5f, -2f, colour, 6f)
        line(5f, -9f, 5f, -2f, colour, 6f)
        box(-12f, -31 - beat, 12f, -6f, 9f, colour)
        // An arm on the basket, or both in the air
        if (glad > 0.3f) {
            for (side in floatArrayOf(-1f, 1f)) { line(side * 10, -24f, side * 18, -42 + 4 * sin(time * 16 + side), colour, 5f) }
        } else {
            line(9f, -22f, 18f, -15f, colour, 5f)
        }
        disc(0f, -41 - beat, 11f, colour)
        if (kind == 1f) {
            box(-13f, -50 - beat, 13f, -45 - beat, 2f, shade(0.85f))
            box(-8f, -60 - beat, 8f, -48 - beat, 3f, shade(0.85f))
        }
        if (kind == 2f) {
            disc(0f, -54 - beat, 6f, shade(0.85f))
        }
        if (kind == 3f) {
            each(3) { hair -> line(-5 + hair * 5, -50 - beat, -7 + hair * 7, -57 - beat, shade(0.85f), 3f) }
        }
        for (side in floatArrayOf(-1f, 1f)) { disc(3 + side * 4, -42 - beat + look * 2.5f, 1.9f, colourOfFace) }
        if (itch > 0.2f) line(0f, -35 - beat, 7f, -36 - beat, colourOfFace, 2f)
        if (glad > 0.3f) arc(3f, -38 - beat, 4f, 20f, 140f, colourOfFace, 2f)
    }
}

/** The basket they push along, with what they buy. */
internal fun Crayon.basket(x: Float, y: Float, colour: Int, kind: Float) {
    fill(through(x - 9, y - 17, x + 11, y - 17, x + 8, y - 5, x - 6, y - 5), shade(0.55f))
    disc(x - 4, y - 2.5f, 2.5f, shade(0.7f))
    disc(x + 6, y - 2.5f, 2.5f, shade(0.7f))
    if (mod(kind, 2f) == 0f) {
        box(x - 6, y - 26, x, y - 17, 1.5f, colour)
        disc(x + 5, y - 20, 4f, shade(0.85f))
    } else {
        line(x - 3, y - 17, x + 2, y - 29, shade(0.85f), 4f)
        box(x + 2, y - 23, x + 9, y - 17, 1.5f, colour)
    }
}

/** Not that queue! What bursts over a head that has had enough. */
internal fun Crayon.hadEnough(x: Float, y: Float, seen: Float) {
    each(3) { ray ->
        val way = -PI.toFloat() / 2 + (ray - 1) * 0.6f
        val (dx, dy) = sin(way + PI.toFloat() / 2) to -abs(sin(way))
        line(x + dx * 8, y + dy * 8, x + dx * 17, y + dy * 17, ink.faded(seen), 3f)
    }
}
