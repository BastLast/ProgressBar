package com.bastlast.progressbar.levels

import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The pump of FastButton, whose handle is the button, and the rubber bar it blows up. Drawn the same on iPhone, in PumpDrawing.swift.

/** The rubber around the bar, more and more stretched, and its hole, until it is mended. */
internal fun Crayon.rubber(reach: Float, full: Float, beat: Float, isMended: Boolean) {
    val swell = 5 + full * 9 + beat * 3 + sin(time * 24) * full * 0.8f
    box(-reach - 6 - swell, -8 - swell, reach + 6 + swell, 8 + swell, 8 + swell, shade(0.3f))
    line(-reach + 20, -5 - swell, reach - 60, -5 - swell, shade(0.5f), 2.5f)
    val end = reach + 6 + swell
    if (isMended) {
        for (turn in floatArrayOf(-45f, 45f)) { at(end - 8, 0f, turn = turn) { box(-15f, -5f, 15f, 5f, 4f, ink) } }
    } else {
        oval(end - 6, -4f, end, 4f, ground)
        // What it loses, and faster when it is full
        each(5) { puff ->
            val way = mod(time * (1.2f + full * 1.6f) + puff * 0.2f, 1f)
            disc(end + 6 + way * (26 + full * 34), sin(puff * 2.4f + time * 5) * way * 12, 2.5f + way * 6, ink.faded((0.15f + full * 0.5f) * (1 - way)))
        }
    }
}

/** The pump on its feet, and its pipe up to the bar, where each stroke goes by. It comes in from below: a camera may be beside. */
internal fun Crayon.pump(reach: Float, top: Float, handle: Float, strokes: FloatArray) {
    val left = -reach + 36
    val pipe = from(-24f, 176f) {
        curve(-110f, 206f, left + 6, 190f, left, 96f)
        curve(left - 2, 66f, left, 40f, left, 8f)
    }
    trace(pipe, shade(0.45f), 8f)
    trace(pipe, shade(0.62f), 2.5f)
    for (stroke in strokes) {
        if (stroke >= 0 && stroke < 1) {
            // First along the floor, then up
            val isLow = stroke < 0.65f
            val t = either(isLow, stroke / 0.65f, (stroke - 0.65f) / 0.35f)
            val u = 1 - t
            val x = either(isLow, mixed(u, t, -24f, -110f, left + 6, left), mixed(u, t, left, left - 2, left, left))
            val y = either(isLow, mixed(u, t, 176f, 206f, 190f, 96f), mixed(u, t, 96f, 66f, 40f, 8f))
            disc(x, y, 9f, fill)
        }
    }
    // The rod, then the barrel over it
    line(0f, handle, 0f, 168f, shade(0.8f), 7f)
    box(-24f, top, 24f, 184f, 7f, shade(0.3f))
    box(-17f, top + 12, -11f, 172f, 3f, shade(0.45f))
    box(-29f, top - 7, 29f, top + 5, 5f, shade(0.5f))
    line(-54f, 188f, 54f, 188f, shade(0.5f), 7f)
}

/** Along a curve between four places. */
internal fun Crayon.mixed(u: Float, t: Float, a: Float, b: Float, c: Float, d: Float): Float {
    val start = u * u * u * a + 3 * u * u * t * b
    return start + 3 * u * t * t * c + t * t * t * d
}

/** Air under the handle when it is pushed. */
internal fun Crayon.gasp(top: Float, push: Float) {
    if (push < 0.05f) return
    for (side in floatArrayOf(-1f, 1f)) {
        each(2) { puff -> disc(side * (36 + (1 - push) * 26), top - 2 - puff * 9, max(1f, 6 * min(1f, push * 1.5f) - puff * 2), ink.faded(push * 0.5f)) }
    }
}
