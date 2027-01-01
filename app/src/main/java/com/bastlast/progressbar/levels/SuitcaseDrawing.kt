package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The suitcase of Padlock, packed too full, on the belt of an airport. Drawn the same on iPhone, in SuitcaseDrawing.swift.

/** The belt, which is the bar, on its rollers. */
internal fun Crayon.belt(reach: Float, y: Float) {
    box(-reach - 12, y - 12, reach + 12, y + 20, 14f, shade(0.24f))
    each(13) { roller ->
        val x = -reach + 8 + roller * (reach * 2 - 16) / 12
        disc(x, y + 14, 4.5f, shade(0.5f))
    }
}

/**
 * The suitcase, from the middle of its foot: it swells as the code comes, and trembles; at the end its lid is thrown open.
 */
internal fun Crayon.suitcase(y: Float, half: Float, high: Float, full: Float, beat: Float, open: Float) {
    val swell = full * full * 12 + beat * 3
    val shake = sin(time * 40) * max(0f, full - 0.6f) * 3
    at(shake, y) {
        val top = -high - swell
        val side = half + swell
        // What is inside comes out: first a sock, then a sleeve
        if (open < 0.05f) {
            if (full > 0.35f) sleeve(-side + 84, top + 8, min(1f, (full - 0.35f) * 2.2f))
            if (full > 0.6f) sock(side - 92, top + 8, min(1f, (full - 0.6f) * 2.8f))
        }
        // Its handle
        at(0f, -open * 62, turn = -open * 9) {
            frame(-44f, top - 20, 44f, top + 14, 12f, shade(0.6f), 8f)
            box(-side, top, side, -high * 0.56f, 18f, shade(0.3f))
            box(-side + 10, top + 9, side - 10, top + 13, 2f, shade(0.45f))
        }
        if (open > 0.02f) box(-side + 8, -high * 0.56f - open * 40, side - 8, -high * 0.5f, 6f, ground)
        box(-side, -high * 0.56f + 3, side, 0f, 18f, shade(0.34f))
        for (edge in floatArrayOf(-1f, 1f)) {
            // Its corners, and its two straps
            disc(edge * (side - 13), -13f, 8f, shade(0.6f))
            disc(edge * (side - 13), top + 13 - open * 62, 8f, shade(0.6f))
            box(edge * (side - 46) - 8, -high * 0.56f + 3, edge * (side - 46) + 8, 0f, 0f, shade(0.5f))
            if (open < 0.05f) {
                box(edge * (side - 46) - 8, top, edge * (side - 46) + 8, -high * 0.5f, 0f, shade(0.5f))
                box(edge * (side - 46) - 12, -high * 0.56f - 9, edge * (side - 46) + 12, -high * 0.56f + 9, 4f, fill)
            }
        }
    }
}

internal fun Crayon.sock(x: Float, y: Float, out: Float) {
    at(x, y + 30 * (1 - out), turn = 14 + 5 * sin(time * 3)) {
        line(0f, 4f, 0f, -22f, fill, 13f)
        line(0f, -24f, 11f, -28f, fill, 13f)
        line(-6f, -8f, 6f, -8f, onFill.faded(0.5f), 4f)
    }
}

internal fun Crayon.sleeve(x: Float, y: Float, out: Float) {
    at(x, y + 30 * (1 - out), turn = -18 + 6 * sin(time * 2.4f)) {
        line(0f, 6f, 0f, -24f, shade(0.85f), 15f)
        line(0f, -24f, -14f, -34f, shade(0.85f), 13f)
        line(-10f, -38f, -19f, -28f, shade(0.6f), 4f)
    }
}

/** All that was inside, thrown up in the air. */
internal fun Crayon.clothes(y: Float, age: Float) {
    each(9) { one ->
        val way = (one - 4) * 74
        val x = way * (0.4f + age * 1.5f)
        val high = y - age * (430 + 60 * abs(sin(one * 2.1f))) + age * age * 430
        at(x, high, turn = age * 300 * sin(one * 1.9f) + one * 40) {
            if (mod(one, 3f) == 0f) {
                sock(0f, 12f, 1f)
            } else if (mod(one, 3f) == 1f) {
                // A shirt
                fill(through(-14f, -16f, 14f, -16f, 28f, -4f, 20f, 6f, 13f, 0f, 13f, 20f, -13f, 20f, -13f, 0f, -20f, 6f, -28f, -4f), shade(0.85f))
                line(0f, -14f, 0f, 18f, shade(0.5f), 2f)
            } else {
                // Pants with spots
                fill(through(-18f, -10f, 18f, -10f, 16f, 8f, 5f, 9f, 0f, 2f, -5f, 9f, -16f, 8f), ink)
                each(3) { spot -> disc(-10 + spot * 10, -4 + 4 * sin(spot * PI.toFloat() / 2), 2.6f, fill) }
            }
        }
    }
}
