package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The film of VideoBar, and the set it is watched on. Drawn the same on iPhone, in FilmDrawing.swift.

/** The set: its body on its feet, the glass, and what is written under the bar. */
internal fun Crayon.televisionSet(reach: Float, low: Float) {
    for (side in floatArrayOf(-1f, 1f)) {
        line(side * (reach - 60), low - 18, side * (reach - 48), low + 4, shade(0.34f), 8f)
        line(side * 6, -156f, side * 44, -176f, shade(0.34f), 4f)
    }
    box(-reach - 18, -158f, reach + 18, low - 12, 22f, shade(0.2f))
    box(-reach - 6, -147f, reach + 6, low - 70, 12f, ground)
    box(-reach - 3, low - 61, reach + 3, low - 39, 11f, ground)
    // What every player has, and nobody uses
    frame(reach - 15, low - 29, reach - 1, low - 20, 2f, shade(0.55f), 2f)
    write("HD", reach - 34, low - 24, 12f, shade(0.55f))
}

/** A day goes by behind a plant on the sill of a window; then another one. */
internal fun Crayon.window(reach: Float, low: Float, days: Float) {
    val (right, bottom) = reach + 6 to low - 70
    val hour = mod(days, 1f)
    val light = max(0f, min(1f, sin(hour * 2 * PI.toFloat()) * 2.5f + 0.5f))
    clip(-right, -147f, right, bottom) {
        box(-right, -147f, right, bottom, 12f, shade(0.05f + 0.1f * light))
        each(14) { star ->
            val seen = (1 - light) * (0.5f + 0.5f * sin(time * 3 + star * 2))
            disc(mod(star * 137, 2 * right) - right, -136 + mod(star * 53, 130f), 1.6f, ink.faded(seen))
        }
        // The sun, then the moon, from one side to the other
        each(2) { one ->
            val way = mod(days + one * 0.5f, 1f) * 2
            val x = -right + 2 * right * way
            val y = bottom - 50 - sin(min(1f, way) * PI.toFloat()) * 190
            if (way < 1) {
                if (one == 0f) disc(x, y, 30f, fill.faded(0.16f))
                disc(x, y, either(one == 0f, 20f, 14f), pick(one == 0f, fill, shade(0.75f)))
                if (one == 1f) disc(x + 7, y - 4, 12f, shade(0.05f))
            }
        }
        fill(from(-right, bottom) { to(-right, bottom - 62); curve(-right * 0.6f, bottom - 120, -right * 0.35f, bottom - 50, 0f, bottom - 74); curve(right * 0.3f, bottom - 100, right * 0.6f, bottom - 40, right, bottom - 84); to(right, bottom) }, shade(0.1f + 0.08f * light))
        box(-right, bottom - 26, right, bottom, 0f, shade(0.3f))
        line(-right, bottom - 27, right, bottom - 27, shade(0.42f), 3f)
    }
}

/** From a seed to a flower; a ladybug climbs along, and will be there just in time. */
internal fun Crayon.plant(floor: Float, grown: Float, proud: Float) {
    val tall = 14 + 172 * power(grown, 0.8f)
    val sway = sin(time * 1.3f) * 5 * grown + sin(time * 9) * 5 * proud
    val base = floor - 42
    val top = base - tall
    // Where the stem is, that far up
    fun stem(up: Float) = sin(up * 5) * 9 * grown + sway * up * up
    each(6) { leaf ->
        val up = (22 + leaf * 26) / tall
        val size = max(0f, min(1f, (tall - 22 - leaf * 26) / 34))
        val side = either(mod(leaf, 2f) == 0f, 1f, -1f)
        if (size > 0) {
            val droop = side * (-8 - 16 * size) + sway
            at(stem(up), base - tall * up, turn = droop, wide = size * side, high = size) {
                fill(from(0f, 0f) { curve(10f, -20f, 34f, -18f, 44f, -4f); curve(32f, 8f, 12f, 10f, 0f, 0f) }, shade(0.62f))
                line(4f, -1f, 32f, -5f, shade(0.4f), 2f)
            }
        }
    }
    val stalk = from(0f, base) { curve(stem(0.33f) * 1.3f, base - tall * 0.33f, stem(0.66f) * 1.3f, base - tall * 0.66f, stem(1f), top) }
    trace(stalk, shade(0.62f), 5f)
    val bud = max(0f, min(1f, (grown - 0.66f) / 0.2f))
    val open = max(0f, min(1f, (grown - 0.85f) / 0.14f))
    if (bud > 0) {
        at(stem(1f), top, turn = sway * 1.5f) {
            each(8) { petal ->
                val spread = (petal - 3.5f) * (6 + 39 * open)
                at(0f, 0f, turn = spread) { oval(-9 * bud, -36 * bud, 9 * bud, -4 * bud, fill) }
                at(0f, 0f, turn = spread) { line(0f, -24 * bud, 0f, -12 * bud, onFill.faded(0.25f), 1.5f) }
            }
            disc(0f, 0f, 5 + 7 * open, ink)
            if (open > 0.6f) {
                for (side in floatArrayOf(-1f, 1f)) { disc(side * 4, -1f, 1.6f, ground) }
                arc(0f, 1f, 5f, 30f, 120f, ground, 1.6f)
            }
        }
    }
    // The pot
    fill(through(-32f, floor - 42, 32f, floor - 42, 23f, floor, -23f, floor), shade(0.72f))
    box(-37f, floor - 50, 37f, floor - 36, 4f, shade(0.85f))
    // The ladybug, on its way up
    val up = 0.96f * grown
    at(stem(up) + 5, base - tall * up, turn = 4f) {
        line(6f, -4f, 9f, -8f, ink, 1.5f)
        disc(3f, -7f, 4f, ink)
        oval(-4f, -6f, 8f, 8f, fill)
        line(3f, -5f, 2f, 7f, onFill, 1.5f)
        disc(-0.5f, 2f, 1.5f, onFill)
        disc(5f, 1f, 1.5f, onFill)
    }
}

/** What the player shows over the film: what a touch has just done, or that it waits. */
internal fun Crayon.playerSign(x: Float, y: Float, isPlaying: Boolean, seen: Float) {
    val size = 1 + 0.25f * (1 - seen)
    disc(x, y, 38 * size, ground.faded(0.6f * seen))
    ring(x, y, 38 * size, ink.faded(seen), 3.5f)
    if (isPlaying) {
        for (side in floatArrayOf(-1f, 1f)) { line(x + side * 8, y - 12, x + side * 8, y + 12, ink.faded(seen), 7f) }
    } else {
        fill(through(x - 9, y - 16, x + 18, y, x - 9, y + 16), ink.faded(seen))
    }
}

/** Ten seconds further, or back: a bulge of light, arrows, and the seconds. */
internal fun Crayon.skipSign(reach: Float, low: Float, side: Float, seen: Float) {
    val x = side * reach * 0.7f
    clip(-reach - 6, -147f, reach + 6, low - 70) { disc(side * (reach * 0.42f + 420), 10f, 420f, ink.faded(0.13f * seen)) }
    each(3) { arrow ->
        val lit = either(mod((1 - seen) * 7, 3f) >= arrow, 1f, 0.35f)
        val left = x + side * (arrow - 1) * 24
        fill(through(left - side * 8, -12f, left + side * 11, 0f, left - side * 8, 12f), ink.faded(seen * 2 * lit))
    }
    write(pick(side > 0, "+10", "−10"), x, 36f, 24f, ink.faded(seen * 2))
}

/** It loads: what has not come yet cannot be seen. */
internal fun Crayon.loadingSign(x: Float, y: Float) {
    each(8) { dot ->
        val turn = dot * PI.toFloat() / 4
        disc(x + 24 * cos(turn), y + 24 * sin(turn), 4.5f, ink.faded(0.2f + 0.8f * mod(dot / 8 - time * 1.1f, 1f)))
    }
}
