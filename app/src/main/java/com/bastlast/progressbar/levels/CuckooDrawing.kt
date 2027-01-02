package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

// The cuckoo clock of WrongClock. Drawn the same on iPhone, in CuckooDrawing.swift.

/** The chalet around the dial, whose middle and radius are told, down to the plate that gives the hour. */
internal fun Crayon.chalet(x: Float, y: Float, size: Float, hasPlate: Boolean) {
    val (eaves, top) = y - size - 8 to y - size - 76
    val half = size + 16
    box(x - half + 8, eaves - 6, x + half - 8, y + size + 16, 8f, shade(0.22f))
    each(5) { plank -> line(x - half + 16, eaves + 22 + plank * 40, x + half - 16, eaves + 22 + plank * 40, shade(0.15f), 2.5f) }
    fill(through(x - half + 12, eaves, x, top + 4, x + half - 12, eaves), shade(0.22f))
    // The door of the cuckoo, dark inside
    box(x - 25, eaves - 46, x + 25, eaves + 6, 22f, shade(0.5f))
    box(x - 20, eaves - 41, x + 20, eaves + 6, 18f, ground)
    // Its roof, with snow on it
    for (side in floatArrayOf(-1f, 1f)) {
        line(x, top, x + side * (half + 10), eaves + 8, shade(0.5f), 13f)
        line(x + side * 3, top - 5, x + side * (half - 6), eaves - 12, shade(0.85f), 6f)
        disc(x + side * (half + 4), eaves + 22, 5f, fill)
    }
    if (hasPlate) {
        box(x - 46, y + size + 4, x + 46, y + size + 34, 7f, shade(0.5f))
        box(x - 42, y + size + 8, x + 42, y + size + 30, 5f, ground)
    }
}

/** The dial alone: seen in a mirror, its figures are back to front. */
internal fun Crayon.cuckooDial(x: Float, y: Float, size: Float, isMirrored: Boolean) {
    disc(x, y, size, ground)
    ring(x, y, size - 1, shade(0.85f), 5f)
    each(12) { hour ->
        val turn = hour * PI.toFloat() / 6
        if (mod(hour, 3f) != 0f) disc(x + (size - 15) * sin(turn), y - (size - 15) * cos(turn), 3f, shade(0.6f))
    }
    at(x, y, wide = either(isMirrored, -1f, 1f)) {
        write("12", 0f, -size + 21, 21f, shade(0.85f))
        write("3", size - 20, 0f, 21f, shade(0.85f))
        write("6", 0f, size - 21, 21f, shade(0.85f))
        write("9", -size + 20, 0f, 21f, shade(0.85f))
    }
}

/** A hand, carved at its end, turned by some degrees. */
internal fun Crayon.carvedHand(x: Float, y: Float, turn: Float, long: Float, width: Float, colour: Int) {
    at(x, y, turn = turn) {
        line(0f, 8f, 0f, -long + 8, ground, width + 5)
        line(0f, 8f, 0f, -long + 8, colour, width)
        fill(through(-width, -long + 14, 0f, -long - 2, width, -long + 14, 0f, -long + 24), colour)
    }
}

/** What swings under it, and the two cones that wind it up. */
internal fun Crayon.pendulum(x: Float, top: Float, low: Float) {
    for (side in floatArrayOf(-1f, 1f)) {
        val end = top + (low - top) * (0.5f + side * 0.14f)
        line(x + side * 62, top - 4, x + side * 62, end, shade(0.4f), 2f)
        fill(through(x + side * 62 - 7, end, x + side * 62 + 7, end, x + side * 62 + 4, end + 24, x + side * 62, end + 28, x + side * 62 - 4, end + 24), shade(0.55f))
    }
    at(x, top - 30, turn = 13 * sin(time * 3.2f)) {
        line(0f, 20f, 0f, low - top + 22, shade(0.5f), 3.5f)
        disc(0f, low - top + 20, 11f, fill)
        disc(-3f, low - top + 17, 3f, onFill.faded(0.3f))
    }
}

/**
 * The cuckoo, as far out of its door as told. It looks that way; it shakes its head when the hour is wrong, and sings when
 * it is right.
 */
internal fun Crayon.cuckoo(x: Float, y: Float, out: Float, look: Float, no: Float, song: Float) {
    if (out < 0.03f) return
    val shaken = sin(no * 26) * no * 7
    clip(x - 120, y - 120, x + 120, y + 6) {
        at(x + shaken, y + 34 * (1 - out) - song * 3 * abs(sin(time * 14)), wide = 1 + 0.25f * song, high = 1 + 0.25f * song) {
            // What it stands on
            line(0f, 4f, 0f, 30f, shade(0.5f), 5f)
            for (side in floatArrayOf(-1f, 1f)) {
                at(side * 9, -14f, turn = -side * (16 + 70 * song * abs(sin(time * 13)))) { oval(-5f, -2f, 5f, 20f, fill) }
            }
            oval(-13f, -25f, 13f, 7f, fill)
            oval(-8f, -12f, 8f, 6f, shade(0.9f))
            disc(0f, -27f, 11.5f, fill)
            line(-2f, -38f, -5f, -44f, fill, 3f)
            line(2f, -38f, 3f, -45f, fill, 3f)
            for (side in floatArrayOf(-1f, 1f)) {
                disc(side * 5 + look * 2, -30f, 4f, ink)
                disc(side * 5 + look * 3.4f, -30f, 1.9f, ground)
            }
            // Its beak, which opens
            fill(through(look * 3 - 4.5f, -25f, look * 3 + 4.5f, -25f, look * 8, -19f - 4 * song), onFill)
            fill(through(look * 3 - 4f, -25f, look * 3 + 4f, -25f, look * 3, -20f), ink)
        }
    }
}

/** The notes of its song, away on both sides. */
internal fun Crayon.cuckooSong(x: Float, y: Float, song: Float) {
    each(4) { note ->
        val way = mod(time * 1.6f + note * 0.25f, 1f)
        val side = either(mod(note, 2f) == 0f, -1f, 1f)
        val seen = song * (1 - way)
        at(x + side * (34 + 60 * way), y - 14 - 26 * sin(way * 4), turn = side * 12) {
            oval(-6f, -4f, 5f, 4f, ink.faded(seen))
            line(4f, 0f, 4f, -20f, ink.faded(seen), 2.5f)
            line(4f, -20f, max(4f, 11f), -14f, ink.faded(seen), 2.5f)
        }
    }
}
