package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The sleepy face of OverflowingBar, as large as the screen, whose mouth is the bar. Drawn the same on iPhone, in YawnDrawing.swift.

/**
 * What is above its mouth, squeezed against the top of the screen as the mouth opens by [up], from 0 to 1; what is under it goes down
 * by [down]. Its eyes are half closed: [peek] opens one, [tight] shuts both.
 */
internal fun Crayon.sleepyFace(edge: Float, top: Float, low: Float, up: Float, down: Float, peek: Float, tight: Float) {
    val breath = sin(time * 2.2f)
    box(-edge, top - 4, edge, low + 4, 0f, shade(0.13f))
    // Its spots
    each(9) { spot ->
        val x = (mod(spot * 0.618f + 0.12f, 1f) * 2 - 1) * edge
        val y = low - 20 - mod(spot * 47, 90f)
        oval(x - 16 - mod(spot, 3f) * 7, y - 8 - mod(spot, 2f) * 5, x + 16 + mod(spot, 3f) * 7, y + 8 + mod(spot, 2f) * 5, shade(0.19f))
    }
    at(0f, top, high = 1 - 0.72f * up) {
        at(0f, -top) {
            for (side in floatArrayOf(-1f, 1f)) {
                // An ear, whose tip hangs and twitches
                val twitch = 4 * sin(time * 23) * max(0f, sin(time * 0.8f + side) - 0.93f) * 14
                fill(from(side * 232, top - 6) {
                    curve(side * 236, top + 26, side * (300 + twitch), top + 66, side * (322 + twitch), top + 74)
                    curve(side * 334, top + 50, side * 322, top + 10, side * 312, top - 6)
                    close()
                }, shade(0.3f))
                fill(from(side * 256, top - 6) {
                    curve(side * 262, top + 22, side * (300 + twitch), top + 48, side * (314 + twitch), top + 56)
                    curve(side * 318, top + 36, side * 308, top + 8, side * 298, top - 6)
                    close()
                }, shade(0.2f))
            }
            sleepyEye(-178f, top * 0.5f, 0.42f * (1 - tight) + 0.5f * peek, tight, 1f)
            sleepyEye(178f, top * 0.5f, 0.34f * (1 - tight), tight, -1f)
            // Its nostrils, wider as it breathes in
            for (side in floatArrayOf(-1f, 1f)) {
                at(side * 22, -29f, turn = side * 24) { oval(-11 - 1.5f * breath, -5.5f - breath, 11 + 1.5f * breath, 5.5f + breath, ground) }
            }
        }
    }
    // It dribbles
    val drip = 32 + 12 * sin(time * 1.1f) + 60 * down
    line(-206f, 0f, -206f, drip, fill, 7f)
    disc(-206f, drip + 3, 7f, fill)
    // Its cheeks, and its two paws under its chin
    for (side in floatArrayOf(-1f, 1f)) {
        at(side * 296, -4 + 30 * down - 30 * up) {
            each(3) { hair -> line(side * (20 - hair * 8), 30 + hair * 13, side * (64 - hair * 6), 24 + hair * 17, shade(0.42f), 2.5f) }
        }
        at(side * 128, low - 6 + 62 * down + 1.5f * breath, turn = side * -5) {
            box(-60f, -58f, 60f, 40f, 34f, ground)
            box(-55f, -53f, 55f, 40f, 30f, shade(0.36f))
            each(2) { gap -> line(-18 + gap * 36, -52f, -18 + gap * 36, -30f, ground, 4f) }
            each(3) { claw ->
                fill(from(-44 + claw * 36, -50f) {
                    bend(-36 + claw * 36, -68f, -28 + claw * 36, -50f)
                    close()
                }, shade(0.85f))
            }
        }
    }
}

/** Open by so much, from 0 to 1, under a heavy lid; shut tight, it is a fold, and a tear comes. */
private fun Crayon.sleepyEye(x: Float, y: Float, open: Float, tight: Float, way: Float) {
    val blink = either(mod(time + x * 0.01f, 5.3f) < 0.22f, 0f, 1f)
    val seen = open * blink
    disc(x, y, 50f, ground)
    disc(x, y, 45f, shade(0.95f))
    disc(x + way * 9, y + 14, 19f, ground)
    disc(x + way * 9 + 6, y + 8, 5f, shade(0.95f))
    // The lid comes down over it, the other one up
    val edge = y + 32 - 68 * seen
    clip(x - 51, y - 51, x + 51, edge) { disc(x, y, 50f, ground); disc(x, y, 46f, shade(0.34f)) }
    clip(x - 51, y + 32, x + 51, y + 51) { disc(x, y, 50f, ground); disc(x, y, 46f, shade(0.24f)) }
    val half = 48 * power(max(0f, 1 - power(abs(edge - y) / 50, 2f)), 0.5f)
    line(x - half, edge, x + half, edge, ground, 6f)
    // Its brow goes up as it yawns
    trace(from(x - 44, y - 54 - 8 * tight) { bend(x, y - 78 - 10 * tight, x + 44, y - 54 - 8 * tight) }, shade(0.5f), 8f)
    if (tight > 0.3f) {
        val drop = mod(time * 0.9f + x, 1f)
        disc(x + way * -44, y + 30 + drop * 34, 8 * min(1f, (1 - drop) * 3) * min(1f, tight * 1.4f), fill)
    }
}

/** The mouth and its lips, from [up] to [low]; those of a jaw are harder. */
internal fun Crayon.lips(half: Float, up: Float, low: Float, isJaw: Boolean) {
    box(-half - 9, up - 9, half + 9, low + 9, 22f, ground)
    box(-half - 6, up - 6, half + 6, low + 6, 20f, shade(either(isJaw, 0.5f, 0.3f)))
    box(-half, up, half, low, 24f, fill)
    for (side in floatArrayOf(-1f, 1f)) { trace(from(side * (half + 12), (up + low) / 2 - 12) { bend(side * (half + 24), (up + low) / 2, side * (half + 14), (up + low) / 2 + 14) }, shade(0.42f), 5f) }
}

/** In the mouth: a tongue at the bottom, a few teeth at both ends, and the small bell of the throat. On jaws, they are sharp. */
internal fun Crayon.mouth(half: Float, up: Float, low: Float, isJaw: Boolean) {
    val high = low - up
    val grown = min(1f, max(0f, (high - 34) / 110))
    if (grown <= 0) { return }
    val dark = onFill.faded(0.22f)
    val tooth = pick(scene.isInkDark, onFill, ink)
    clip(-half, up, half, low) {
        // The throat, then the tongue, which trembles
        oval(-half * 0.62f * grown, up + high * 0.16f, half * 0.62f * grown, low + high * 0.2f, dark)
        val sing = 5 * sin(time * 9) * grown
        line(0f, up, sing * 0.6f, up + 22 * grown + high * 0.1f, fill, 15 * grown)
        disc(sing, up + 30 * grown + high * 0.1f, 15 * grown, fill)
        val lick = low - high * 0.3f + 3 * sin(time * 9)
        fill(from(-half * 0.5f, low + 2) {
            curve(-half * 0.5f, lick - 14, -half * 0.12f, lick - 20, 0f, lick)
            curve(half * 0.12f, lick - 20, half * 0.5f, lick - 14, half * 0.5f, low + 2)
            close()
        }, onFill.faded(0.4f))
        line(0f, lick + 12, 0f, low, dark, 5f)
        if (isJaw) {
            val wide = 2 * half / 15
            each(15) { one ->
                val x = -half + (one + 0.5f) * wide
                val long = (26 + mod(one * 5, 3f) * 7) * grown
                for (path in listOf(through(x - wide * 0.4f, up - 4, x + wide * 0.4f, up - 4, x, up + long), through(x + wide * 0.1f, low + 4, x + wide * 0.9f, low + 4, x + wide / 2, low - long))) {
                    trace(path, ground, 7f)
                    fill(path, tooth)
                }
            }
        } else {
            for (side in floatArrayOf(-1f, 1f)) {
                each(2) { one ->
                    val x = side * (half * 0.4f + one * 62)
                    box(x - 27, up - 24, x + 27, up + (42 - one * 9) * grown, 11f, ground)
                    box(x - 23, up - 20, x + 23, up + (38 - one * 9) * grown, 9f, tooth)
                    box(x - 23 + side * 40, low - (34 - one * 7) * grown, x + 23 + side * 40, low + 24, 11f, ground)
                    box(x - 19 + side * 40, low - (30 - one * 7) * grown, x + 19 + side * 40, low + 20, 9f, tooth)
                }
            }
        }
    }
}

/** What it blows out of its nose as it sleeps, [size] being from 0 to 1, until it bursts. */
internal fun Crayon.snoreBubble(x: Float, y: Float, size: Float, burst: Float) {
    if (burst > 0) {
        each(7) { part ->
            val way = part * 6.283f / 7
            val far = 18 + (1 - burst) * 20
            line(x + 20 + far * cos(way), y + far * sin(way), x + 20 + (far + 8 * burst) * cos(way), y + (far + 8 * burst) * sin(way), fill.faded(burst), 3f)
        }
        return
    }
    val radius = 4 + 16 * size
    disc(x + radius, y, radius, fill.faded(0.3f))
    ring(x + radius, y, radius, fill, 3f)
    arc(x + radius, y, radius * 0.62f, 200f, 60f, ink.faded(0.8f), 2.5f)
}
