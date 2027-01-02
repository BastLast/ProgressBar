package com.bastlast.progressbar.levels

import kotlin.math.sin

// The picture of InfinityEight. Drawn the same on iPhone, in MeadowDrawing.swift.

/** The night, over a meadow with its fence. */
internal fun Crayon.meadow(reach: Float, right: Float, low: Float) {
    disc(reach - 66, 62f, 21f, shade(0.85f))
    disc(reach - 56, 55f, 18f, ground)
    each(11) { star -> disc((mod(star * 0.5698f + 0.3f, 1f) * 2 - 1) * reach, 32 + mod(star * 0.7549f, 1f) * 84, 1.7f, shade(0.5f)) }
    oval(-right - 120, 158f, -10f, 330f, shade(0.1f))
    oval(-190f, 166f, right + 190, 340f, shade(0.13f))
    box(-right, 214f, right, low + 4, 0f, shade(0.2f))
    line(-right, 176f, right, 176f, shade(0.33f), 7f)
    line(-right, 197f, right, 197f, shade(0.33f), 7f)
    each(19) { post -> box((post - 9) * 62 - 6, 158f, (post - 9) * 62 + 6, 221f, 3f, shade(0.42f)) }
    each(12) { tuft ->
        val x = (tuft - 5.5f) * 88 + 14 * sin(tuft * 3)
        each(3) { blade -> line(x + blade * 4, 230f, x + blade * 7 - 3, 220 - 2 * sin(blade * 1.6f), shade(0.36f), 2.5f) }
    }
}

/** What a press adds, in two boards on one sign. The 8 is held by a single nail, in its middle. */
internal fun Crayon.signOfEight(angle: Float, down: Float) {
    box(-82f, 160f, -68f, 222f, 3f, shade(0.5f))
    box(68f, 160f, 82f, 222f, 3f, shade(0.5f))
    box(-112f, 70f, 112f, 184f, 18f, shade(0.5f))
    at(0f, 7 * down) {
        box(-112f, 62f, 112f, 176f, 18f, fill)
        line(-79f, 119f, -41f, 119f, onFill, 12f)
        line(-60f, 100f, -60f, 138f, onFill, 12f)
        at(44f, 118f, turn = angle) {
            ring(0f, -21f, 16f, onFill, 13f)
            ring(0f, 20f, 20f, onFill, 13f)
            disc(0f, -2f, 3.6f, fill)
        }
    }
}

internal fun Crayon.sheep(x: Float, y: Float, turn: Float) {
    at(x, y, turn = turn) {
        line(-9f, 6f, -14f, 15f, shade(0.5f), 4f)
        line(-4f, 6f, -1f, 15f, shade(0.5f), 4f)
        line(6f, 6f, 3f, 15f, shade(0.5f), 4f)
        line(10f, 6f, 15f, 15f, shade(0.5f), 4f)
        each(2) { layer ->
            val more = 2.5f * (1 - layer)
            val colour = pick(layer == 0f, ground, ink)
            disc(-11f, -1f, 8 + more, colour)
            disc(-5f, -7f, 8 + more, colour)
            disc(4f, -7f, 8 + more, colour)
            disc(10f, -1f, 8 + more, colour)
            disc(0f, 3f, 9 + more, colour)
        }
        at(17f, -6f, turn = 20f) {
            oval(-7f, -6f, 8f, 6f, ground)
            oval(-5f, -4.5f, 7f, 4.5f, shade(0.5f))
            disc(1.5f, -1.5f, 1.3f, ground)
        }
    }
}
