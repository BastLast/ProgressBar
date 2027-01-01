package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The computer of MouseArrow, on its desk. Drawn the same on iPhone, in DeskDrawing.swift.

/** All that does not move: the screen, whose bar is that of the level, and the keyboard. */
internal fun Crayon.computer(reach: Float, edge: Float, low: Float) {
    box(-46f, 148f, 46f, 176f, 0f, shade(0.22f))
    box(-edge, 174f, edge, low + 4, 0f, shade(0.13f))
    line(-edge, 174f, edge, 174f, shade(0.28f), 3f)
    box(-80f, 170f, 80f, 179f, 4f, shade(0.34f))
    box(-reach - 20, -166f, reach + 20, 154f, 16f, shade(0.3f))
    box(-reach - 8, -154f, reach + 8, 138f, 7f, shade(0.07f))
    disc(0f, 146f, 3f, fill)
    // The keyboard, seen from above
    val tall = min(16f, (low - 197) / 3)
    box(-286f, 184f, -40f, 192 + 3 * (tall + 1.5f), 7f, shade(0.3f))
    each(3) { row ->
        each(14) { key ->
            val x = -278f + key * 16.6f + row * 2
            val isSpace = row == 2f && key > 3 && key < 9
            if (x < -60 && !isSpace) box(x, 189 + row * (tall + 1.5f), x + 13.5f, 188 + row * (tall + 1.5f) + tall, 2f, shade(0.5f))
        }
    }
    box(-207f, 189 + 2 * (tall + 1.5f), -126f, 188 + 2 * (tall + 1.5f) + tall, 2f, shade(0.5f))
}

/** The mouse of the desk, which goes as the arrow does; [turned], its tail is on the wrong side and so is all the rest. */
internal fun Crayon.deskMouse(x: Float, y: Float, low: Float, pressed: Float, isTurned: Boolean) {
    box(60f, 181f, 320f, min(low - 3, 262f), 9f, shade(0.2f))
    if (isTurned) {
        trace(from(x, y + 16) { curve(x, y + 40, x + 50, y + 20, x + 90, low + 20) }, shade(0.55f), 3f)
    } else {
        trace(from(x, y - 16) { curve(x, y - 34, x - 60, y - 10, 60f, 176f) }, shade(0.55f), 3f)
    }
    at(x, y, turn = either(isTurned, 180f, 0f), wide = 1 - 0.06f * pressed, high = 1 - 0.06f * pressed) {
        box(-14f, -19f, 14f, 19f, 13f, ground)
        box(-12f, -17f, 12f, 17f, 12f, shade(0.85f))
        line(-11f, -3f, 11f, -3f, ground.faded(0.5f), 1.5f)
        line(0f, -16f, 0f, -3f, ground.faded(0.5f), 1.5f)
        line(0f, -12f, 0f, -8f, fill, 3.5f)
    }
}

/** A window of the computer around its button. Some have eyes, and do not mean to be caught. */
internal fun Crayon.dialog(x: Float, y: Float, grown: Float, pressed: Float, isOver: Boolean, eyes: Float) {
    at(x, y - 10, wide = grown, high = grown) {
        box(-78f, -52f, 82f, 54f, 8f, ground.faded(0.6f))
        box(-80f, -54f, 80f, 50f, 8f, shade(0.55f))
        box(-77f, -32f, 77f, 47f, 5f, shade(0.16f))
        each(3) { dot -> disc(-68 + dot * 11, -43f, 3.5f, shade(0.2f)) }
        line(64f, -47f, 71f, -40f, shade(0.2f), 2.5f)
        line(71f, -47f, 64f, -40f, shade(0.2f), 2.5f)
        if (eyes > 0) {
            for (side in floatArrayOf(-1f, 1f)) {
                disc(side * 9, -58f, 8f, ink)
                disc(side * 9 + 3 * eyes, -56f, 3.4f, ground)
            }
        }
        val size = 1 - 0.1f * pressed
        at(0f, 9f, wide = size, high = size) {
            if (isOver) frame(-58f, -32f, 58f, 32f, 20f, ink, 3.5f)
            box(-52f, -26f, 52f, 26f, 15f, fill)
            line(-8f, 0f, 8f, 0f, onFill, 4f)
            line(0f, -8f, 0f, 8f, onFill, 4f)
        }
    }
}

/** Won, the last window bounces away, and leaves itself all along, as at the end of a game of patience. */
internal fun Crayon.cascade(x: Float, y: Float, since: Float) {
    each(14) { step ->
        val gone = step * 0.045f
        if (gone < since) {
            val fallen = abs(sin(1.2f + gone * 7)) * max(0.35f, 1 - gone)
            dialog(x - gone * 620, y + 26 - 120 * fallen + 40 * gone, 1f, 0f, false, 0f)
        }
    }
}

/** The arrow everyone knows; its tip is where it is. Its click spreads. */
internal fun Crayon.arrow(x: Float, y: Float, pressed: Float) {
    at(x, y, wide = 1 - 0.25f * pressed, high = 1 - 0.25f * pressed) {
        val shape = through(0f, 0f, 0f, 36f, 9f, 28f, 15f, 41f, 22f, 38f, 16f, 25f, 27f, 25f)
        trace(shape, ground, 7f)
        fill(shape, ink)
    }
}

internal fun Crayon.ripple(x: Float, y: Float, left: Float) {
    ring(x, y, 6 + (1 - left) * 44, ground.faded(left), 7f)
    ring(x, y, 6 + (1 - left) * 44, ink.faded(left), 3f)
}
