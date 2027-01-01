package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The snow of HoldButton, which melts around a button held warm. Drawn the same on iPhone, in WinterDrawing.swift.

/** A fir under the snow, which falls off it as it gets warm. */
internal fun Crayon.fir(x: Float, y: Float, size: Float, warm: Float) {
    at(x, y, wide = size, high = size) {
        line(0f, 0f, 0f, -14f, shade(0.3f), 9f)
        each(3) { floor ->
            val top = -44 - floor * 26
            val half = 36 - floor * 9
            fill(through(-half, top + 34, 0f, top - 4, half, top + 34), shade(0.24f + floor * 0.03f))
            val snow = max(0f, 1 - warm * 1.5f)
            if (snow > 0.05f) fill(through(-half * 0.55f * snow, top - 4 + 21 * snow, 0f, top - 5, half * 0.55f * snow, top - 4 + 21 * snow, 0f, top - 4 + 14 * snow), shade(0.85f))
        }
    }
}

/** The ground, white, and bare where it is warm; the ring of warmth first. */
internal fun Crayon.snowfield(x: Float, left: Float, right: Float, y: Float, low: Float, warm: Float) {
    if (warm > 0.01f) {
        each(3) { ring -> disc(x, y - 44, (52 + ring * 24) * (0.7f + 0.5f * warm) + 3 * sin(time * 3 + ring), fill.faded(0.13f * warm)) }
    }
    fill(from(left, y + 10) {
        bend(left * 0.7f, y - 12, left * 0.4f, y + 4)
        bend(0f, y + 16, right * 0.4f, y + 2)
        bend(right * 0.7f, y - 10, right, y + 8)
        to(right, low)
        to(left, low)
        close()
    }, shade(0.82f))
    // It melts from the middle
    val melted = warm * (right - left) * 0.5f * (1 + 0.4f * warm)
    if (melted > 4) {
        oval(x - melted, y - 3 - warm * 12, x + melted, y + 20 + warm * 140, shade(0.24f))
    }
    each(10) { flower ->
        val away = (flower - 4.5f) * 54
        val grown = min(1f, max(0f, (warm * 330 - abs(away) + 20) / 70))
        if (grown > 0.02f && abs(away) > 60) {
            val footY = y + 12 + 7 * sin(flower * 2.7f)
            val sway = sin(time * 2 + flower) * 3
            line(x + away, footY, x + away + sway, footY - 24 * grown, shade(0.6f), 3f)
            each(5) { petal ->
                val way = petal * PI.toFloat() * 0.4f
                disc(x + away + sway + 6 * grown * sin(way), footY - 24 * grown - 6 * grown * sin(way + PI.toFloat() / 2), 4.5f * grown, fill)
            }
            disc(x + away + sway, footY - 24 * grown, 3.2f * grown, ground)
        }
    }
}

/** It snows, less and less. */
internal fun Crayon.snowfall(left: Float, right: Float, top: Float, low: Float, warm: Float) {
    each(34) { flake ->
        val way = mod(time * (0.1f + 0.04f * mod(flake, 3f)) + flake * 0.37f, 1f)
        val x = left + (right - left) * mod(flake * 0.618f, 1f) + sin(time * 1.3f + flake * 2) * 12
        disc(x, top + (low - top) * way, 2 + mod(flake, 3f) * 0.8f, ink.faded(0.7f * max(0f, 1 - warm * 1.3f)))
    }
}

/** What hangs from the bar, and drips away. */
internal fun Crayon.icicles(reach: Float, warm: Float) {
    each(15) { one ->
        val x = -reach + 24 + one * (reach * 2 - 48) / 14
        val long = (12 + 15 * abs(sin(one * 2.3f))) * max(0f, 1 - warm * 1.15f)
        if (long > 2) fill(through(x - 6, 6f, x + 6, 6f, x, 8 + long), shade(0.75f))
        if (warm > 0.05f && warm < 0.95f) {
            val way = mod(time * 0.9f + one * 0.29f, 1f)
            disc(x, 10 + long + way * way * 90, 2.6f, shade(0.75f).faded(1 - way))
        }
    }
    // And the snow on it
    val deep = max(0f, 1 - warm * 1.15f)
    if (deep > 0.05f) {
        each(9) { heap ->
            val x = -reach + 30 + heap * (reach * 2 - 60) / 8
            oval(x - 34 * deep, -8 - 9 * deep, x + 34 * deep, -5f, shade(0.85f))
        }
    }
}

/** The cap of snow of the button, its shivers, or its hearts. */
internal fun Crayon.coldOrWarm(x: Float, y: Float, warm: Float, held: Float) {
    if (held < 0.5f) {
        for (side in floatArrayOf(-1f, 1f)) {
            each(2) { wave -> arc(x + side * (64 + wave * 10), y, 12f, either(side > 0, -40f, 140f), 80f, ink.faded(0.3f + 0.3f * abs(sin(time * 9 + wave))), 3f) }
        }
    } else {
        each(3) { one ->
            val way = mod(time * 0.8f + one / 3, 1f)
            val size = (0.5f + 0.5f * way) * (0.6f + 0.6f * warm)
            at(x + (one - 1) * 30 + 8 * sin(way * 6 + one), y - 56 - way * 44, wide = size, high = size) { heart(fill.faded(1 - way)) }
        }
    }
}

internal fun Crayon.heart(colour: Int) {
    fill(from(0f, 11f) {
        curve(-18f, -2f, -11f, -14f, 0f, -5f)
        curve(11f, -14f, 18f, -2f, 0f, 11f)
        close()
    }, colour)
}
