package com.bastlast.progressbar.levels

import android.graphics.Path
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The bottle of ShakePhone, whose drink is the bar, and who waits for it. Drawn the same on iPhone, in BottleDrawing.swift.

/** A table with its cloth, too high for the guests. */
internal fun Crayon.table(right: Float) {
    clip(-right - 8, 48f, right + 8, 84f) {
        each(23) { fold -> disc((fold - 11) * 44f, 50f, 21f, shade(pick(mod(fold, 2f) == 0f, 0.2f, 0.13f))) }
    }
    box(-right - 8, 38f, right + 8, 51f, 0f, shade(0.3f))
}

/** Around what is inside, or [more] than that: a body, its shoulders and a neck, up to [lip]. */
private fun Crayon.flask(left: Float, lip: Float, more: Float): Path {
    val body = 30 + more
    val neck = 12 + more
    val start = left - more
    return from(start + 16, -body) {
        to(lip - 140, -body)
        curve(lip - 98, -body, lip - 104, -neck, lip - 56, -neck)
        to(lip, -neck)
        to(lip, neck)
        to(lip - 56, neck)
        curve(lip - 104, neck, lip - 98, body, lip - 140, body)
        to(start + 16, body)
        bend(start, body, start, body - 16)
        to(start, 16 - body)
        bend(start, -body, start + 16, -body)
        close()
    }
}

/** Half of the height inside, there. */
private fun Crayon.girth(x: Float, lip: Float): Float {
    val way = min(1f, max(0f, (x - lip + 140) / 84f))
    return 30 - 18 * way * way * (3 - 2 * way)
}

/** Lying down, [full] of foam up to there. [fizz] is how much the drink is stirred, [clock] how far its bubbles have gone. */
internal fun Crayon.bottle(left: Float, lip: Float, full: Float, fizz: Float, clock: Float) {
    val glass = flask(left, lip, 6f)
    trace(glass, ground, 8f)
    fill(glass, shade(0.42f))
    val inside = flask(left, lip, 0f)
    fill(inside, ground)
    fill(inside, track)
    // The drink at rest, under its waves
    val drink = fill.faded(0.5f)
    clip(left, 1f, lip, 32f) { fill(inside, drink) }
    val waves = through(left, 1f, isClosed = false)
    each(80) { wave ->
        val x = left + (lip - left) * wave / 79
        waves.to(x, 1 - min(10f, 1.5f + 8 * fizz) * (0.5f + 0.5f * sin(x * 0.045f + time * (2 + 5 * fizz))))
    }
    waves.to(lip, 1f)
    fill(waves, drink)
    each(44) { one ->
        val x = left + 12 + mod(one * 0.618f, 1f) * (lip - left - 24)
        val low = girth(x, lip) - 4
        val way = mod(clock * (0.6f + mod(one * 0.37f, 0.5f)) + one * 0.29f, 1f)
        val seen = min(1f, max(0f, (0.16f + fizz - one / 44) * 8f))
        if (seen > 0f) disc(x + 2 * sin(way * 9 + one), low + (2 - low) * way, 1.4f + mod(one * 0.77f, 1f) * 2.6f, ink.faded(0.75f * seen))
    }
    foam(left, lip, full, inside)
    // The light on the glass
    line(left + 22, -21f, lip - 150, -21f, ink.faded(0.4f), 3.5f)
    line(left + 8, -18f, left + 8, -6f, ink.faded(0.4f), 3.5f)
    line(lip - 48, -6f, lip - 14, -6f, ink.faded(0.4f), 3f)
    box(lip - 12, -21f, lip, 21f, 4f, ground)
    box(lip - 9, -20f, lip, 20f, 4f, shade(0.62f))
    label(left + 132)
}

private fun Crayon.foam(left: Float, lip: Float, full: Float, inside: Path) {
    if (full < 0.005f) return
    val front = left + (lip - left) * full
    clip(left, -32f, front - 4, 32f) { fill(inside, fill) }
    // Its edge, never the same
    val high = girth(front, lip)
    each(7) { puff ->
        val y = (puff - 3) / 3
        val size = min(high * 0.36f, 5 + full * 20) * (0.85f + 0.15f * sin(time * 7 + puff * 2))
        disc(min(lip - size, front - size * 0.5f + 3 * sin(puff * 2.7f + time * 3)), y * (high - size), size, fill)
    }
    each(56) { bead ->
        val x = left + 8 + mod(bead * 0.618f, 1f) * (lip - left - 16)
        val y = mod(bead * 0.445f - time * 0.06f, 1f) * 2 - 1
        if (x < front - 8) ring(x, y * (girth(x, lip) - 6f), 1.5f + mod(bead * 0.71f, 1f) * 3f, onFill.faded(0.28f), 1.6f)
    }
}

/** What is in it: an orange, and all that is written small. */
private fun Crayon.label(x: Float) {
    box(x - 47, -25f, x + 47, 25f, 9f, ground)
    box(x - 44, -22f, x + 44, 22f, 7f, ink)
    disc(x - 21, 2f, 17f, ground)
    disc(x - 21, 2f, 14.5f, fill)
    fill(from(x - 21, -12f) {
        bend(x - 16, -22f, x - 3, -19f)
        bend(x - 7, -8f, x - 21, -12f)
        close()
    }, shade(0.45f))
    arc(x - 21, 2f, 10f, 110f, 70f, onFill.faded(0.45f), 2.5f)
    line(x + 6, -10f, x + 34, -10f, ground.faded(0.8f), 5f)
    each(3) { small -> line(x + 6, 1 + small * 6, x + 32 - small * 7, 1 + small * 6, ground.faded(0.45f), 2f) }
}

/** Held by nothing but habit. */
internal fun Crayon.cork(x: Float, y: Float, turn: Float) {
    at(x, y, turn = turn) {
        box(-17f, -11f, 8f, 11f, 2f, shade(0.58f))
        box(1f, -19f, 31f, 19f, 11f, ground)
        box(4f, -16f, 28f, 16f, 9f, shade(0.78f))
        line(12f, -7f, 12f, -3f, shade(0.5f), 2.5f)
        line(19f, 2f, 19f, 6f, shade(0.5f), 2.5f)
    }
}

/** Once the cork is gone, for so many seconds: all that was waiting behind it, back from the [edge] of the screen too. */
internal fun Crayon.spray(lip: Float, edge: Float, since: Float) {
    each(60) { drop ->
        val late = mod(drop * 0.618f, 1f) * 0.3f
        val t = since - late
        if (t > 0f) {
            val way = (mod(drop * 0.381f, 1f) - 0.56f) * 2.3f
            val fast = 240 + 420 * mod(drop * 0.73f, 1f)
            val x = lip + cos(way) * fast * t
            val y = sin(way) * fast * t + 430 * t * t
            disc(either(x > edge, edge - (x - edge) * 0.6f, x), y, (3 + 6 * mod(drop * 0.29f, 1f)) * (1 - t * 0.5f), pick(mod(drop, 3f) == 0f, ink, fill))
        }
    }
    val grown = min(1f, since * 7)
    each(8) { puff -> disc(lip + 4 + grown * (6 + puff * 5), grown * 15 * sin(puff * 2.2f + since * 9), grown * (16 - puff), fill) }
}

/** Three who are thirsty: where they look, how much they fear the worst, and how glad they are of it. */
internal fun Crayon.guests(low: Float, look: Float, fear: Float, joy: Float, hops: FloatArray) {
    each(3) { one ->
        val x = -205 + one * 205
        val hop = 26 * sin(hops[one.toInt()] * 3.14f) + joy * abs(sin(time * 9 + one)) * 12
        guest(x, 122 + 7 * mod(one, 2f) - hop, low, min(1f, max(-1f, (look - x) / 170f)), fear, joy, one)
    }
}

private fun Crayon.guest(x: Float, y: Float, low: Float, gaze: Float, fear: Float, joy: Float, one: Float) {
    val skin = shade(0.68f)
    val quiver = fear * 1.2f * sin(time * 40 + one)
    box(x - 35, y + 22, x + 35, low + 40, 28f, shade(0.3f + 0.07f * one))
    each(2) { button -> disc(x, y + 48 + button * 18, 3f, ground) }
    // Ears, or a bun on either side
    for (side in floatArrayOf(-1f, 1f)) disc(x + side * 27, y + 2 - one * 3, pick(one == 1f, 11f, 8f), pick(one == 1f, shade(0.4f), skin))
    disc(x + quiver, y, 31f, ground)
    disc(x + quiver, y, 28f, skin)
    partyHat(x + quiver, y - 22 - joy * 14, (one - 1) * 9 + joy * 16 * sin(time * 8 + one), one)
    for (side in floatArrayOf(-1f, 1f)) {
        val eyeX = x + quiver + side * 10 + gaze * 4
        val eyeY = y - 5
        if (joy > 0.5f) {
            arc(eyeX, eyeY + 3, 6f, 200f, 140f, ground, 3.5f)
        } else if (mod(time + one * 1.1f, 3.4f) < 0.12f) {
            line(eyeX - 5, eyeY, eyeX + 5, eyeY, ground, 3f)
        } else {
            disc(eyeX, eyeY, 7.5f + fear * 1.5f, ink)
            disc(eyeX + gaze * 3, eyeY - 3, 3.6f - fear, ground)
        }
    }
    val mouthX = x + quiver + gaze * 4
    if (joy > 0.5f) {
        fill(from(mouthX - 10, y + 8) {
            to(mouthX + 10, y + 8)
            curve(mouthX + 9, y + 23, mouthX - 9, y + 23, mouthX - 10, y + 8)
            close()
        }, ground)
    } else if (fear > 0.3f) {
        oval(mouthX - 4, y + 9, mouthX + 4, y + 12 + fear * 8, ground)
    } else {
        trace(from(mouthX - 7, y + 11) { bend(mouthX, y + 17, mouthX + 7, y + 11) }, ground, 3f)
    }
    if (one == 2f) { trace(from(mouthX - 12, y + 7) { curve(mouthX - 4, y + 1, mouthX + 4, y + 1, mouthX + 12, y + 7) }, shade(0.3f), 5f) }
    // Hands on the ears, then in the air
    for (side in floatArrayOf(-1f, 1f)) {
        val up = max(fear, joy)
        val handX = x + side * (38 - 4 * fear + 16 * joy)
        val handY = y + 58 - up * 54 - joy * 22
        line(x + side * 30, y + 50, handX, handY, ground, 16f)
        line(x + side * 30, y + 50, handX, handY, shade(0.3f + 0.07f * one), 10f)
        disc(handX, handY, 9.5f, ground)
        disc(handX, handY, 7.5f, skin)
    }
}

private fun Crayon.partyHat(x: Float, y: Float, turn: Float, one: Float) {
    at(x, y, turn = turn) {
        trace(through(-17f, 0f, 0f, -36f, 17f, 0f), ground, 8f)
        fill(through(-17f, 0f, 0f, -36f, 17f, 0f), fill)
        if (one == 1f) {
            each(3) { dot -> disc(-6 + dot * 7, -6 - mod(dot, 2f) * 10f, 2.6f, onFill.faded(0.6f)) }
        } else {
            line(-11f, -9f, 8f, -16f, onFill.faded(0.6f), 3f)
            line(-5f, -21f, 4f, -24f, onFill.faded(0.6f), 3f)
        }
        disc(0f, -36f, 6f, ink)
    }
}
