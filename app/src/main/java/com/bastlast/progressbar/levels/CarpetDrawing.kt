package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The street of BehindTheWall: its ground is the bar. Drawn the same on iPhone, in CarpetDrawing.swift.

/** A lamp on its post, which a passer-by lights. */
internal fun Crayon.streetLamp(x: Float, floor: Float, lit: Float, isPassed: Boolean) {
    line(x, floor, x, floor - 62, shade(0.3f), 4f)
    line(x - 5, floor - 2, x + 5, floor - 2, shade(0.3f), 5f)
    if (isPassed) disc(x, floor - 74, 17 + lit * 12, fill.faded(0.12f + lit * 0.2f))
    fill(through(x - 7, floor - 64, x - 10, floor - 80, x + 10, floor - 80, x + 7, floor - 64), pick(isPassed, fill, shade(0.2f)))
    line(x - 11, floor - 82, x + 11, floor - 82, shade(0.4f), 4f)
}

/**
 * Somebody in a hat, pushing a roll of carpet whose end is there. Their step goes round as they walk; dizzy, they see
 * stars; proud, they raise their arms.
 */
internal fun Crayon.carpetMan(end: Float, floor: Float, left: Float, step: Float, dizzy: Float, proud: Float) {
    val size = 6 + 12 * left
    val x = end - 26 + proud * 14
    val swing = sin(step) * 8 * (1 - proud)
    val lean = 9 * (1 - proud) - dizzy * 16
    // What is left to unroll
    if (proud < 0.5f) {
        disc(end - 2, floor - size, size, fill)
        ring(end - 2, floor - size, size * 0.55f, onFill.faded(0.45f), 2.5f)
        disc(end - 2, floor - size, 2f, onFill.faded(0.6f))
    }
    line(x - 2, floor - 24, x - 2 - swing, floor - 3, ink, 6f)
    line(x + 2, floor - 24, x + 2 + swing, floor - 3, ink, 6f)
    at(x, floor - 22, turn = lean) {
        box(-9f, -28f, 9f, 2f, 8f, shade(0.62f))
        line(-3f, -2f, 3f, -2f, ground, 2f)
        // Its arms, on the roll or in the air
        for (side in floatArrayOf(-1f, 1f)) { line(side * 5, -21f, either(proud > 0.5f, side * 19, 20f), either(proud > 0.5f, -42 + sin(time * 14 + side) * 3, -4 + side * 2), shade(0.75f), 5f) }
        disc(0f, -38f, 10f, ink)
        for (eye in floatArrayOf(1.5f, 7f)) {
            if (dizzy > 0.3f) line(eye - 2, -40f, eye + 2, -37f, ground, 2f)
            if (dizzy <= 0.3f) disc(eye - proud * 3, -39f, 1.8f, ground)
        }
        line(-12f, -45f, 12f, -45f, fill, 4f)
        box(-7f, -58f, 7f, -44f, 3f, fill)
        line(-7f, -48f, 7f, -48f, onFill.faded(0.5f), 2.5f)
    }
    if (dizzy > 0.05f) {
        each(3) { star ->
            val round = time * 5 + star * 2.1f
            disc(x + sin(round) * 20, floor - 74 + sin(round + 1.57f) * 5, 3f, fill.faded(dizzy))
        }
    }
}

/** The façade that hides the second half of the street, seen through when it is clear, and its bricks once it falls. */
internal fun Crayon.facade(right: Float, floor: Float, clear: Float, open: Float, fallen: Float, trembling: Float, lamps: Int, lampsFrom: Float, lampsApart: Float) {
    val seen = 1 - 0.84f * clear
    val top = floor - 126
    val shake = sin(time * 71) * trembling
    val door = right - 30
    val window = right * 0.38f
    if (fallen <= 0) {
        box(shake, top, right + shake, floor + 20, 0f, ground.faded(seen))
    }
    val long = right / 7
    each(6) { row ->
        val y = top + row * 21
        val late = either(mod(row, 2f) == 1f, 0.5f, 0f)
        each(8) { column ->
            val from = max(0f, (column - late) * long)
            val end = min(right, (column + 1 - late) * long)
            val middle = (from + end) / 2
            val isHole = end - from < 4 || row > 1 && abs(middle - door) < 14
            val gone = max(0f, fallen - 0.03f * row - mod(column * 7 + row * 5, 6f) * 0.02f)
            val aside = (mod(column * 5 + row * 3, 7f) - 3) * 30 * gone
            if (!isHole) {
                at(middle + aside + shake, y + 10.5f + 1_500 * gone * gone, turn = aside * 1.3f) { box(from - middle + 1.5f, -9f, end - middle - 1.5f, 9f, 4f, shade(0.42f).faded(seen)) }
            }
        }
    }
    val drop = 1_300 * max(0f, fallen - 0.05f) * max(0f, fallen - 0.05f)
    if (fallen <= 0) {
        box(door - 30 + shake, floor - 96, door + 30 + shake, floor + 1, 3f, ground.faded(seen))
        box(door - 24 + shake, floor - 90, door + 24 + shake, floor, 0f, shade(0.05f).faded(seen))
        box(window - 28 + shake, floor - 88, window + 28 + shake, floor - 38, 5f, ground.faded(seen))
    }
    // The cornice, the plinth over the bar, and the shutters
    box(-6 + shake, top - 12 + drop, right + 6 + shake, top - 1 + drop, 4f, shade(0.55f).faded(seen))
    if (fallen <= 0) box(shake, floor + 1, right + shake, floor + 20, 3f, shade(0.3f).faded(seen))
    at(window + shake, floor - 63 + drop, turn = drop * 0.05f) {
        box(-25f, -22f, 25f, 22f, 4f, shade(0.24f).faded(seen))
        each(5) { slat -> line(-19f, slat * 8 - 16, 19f, slat * 8 - 16, shade(0.45f).faded(seen), 2.5f) }
        line(0f, -20f, 0f, 20f, ground.faded(seen), 3f)
    }
    // As many steps behind as in front: the lamps tell where, not when
    each(pick(fallen <= 0, lamps, 0)) { lamp ->
        val x = lampsFrom + lamp * lampsApart + shake
        line(x, top + 10, x, top + 16, shade(0.6f).faded(seen), 3f)
        disc(x, top + 20, 5f, shade(0.2f).faded(seen))
    }
    // The door: shut, or pushed open on whoever is there
    frame(door - 25 + shake, floor - 91, door + 25 + shake, floor + 1, 3f, shade(0.6f), 5f)
    if (open < 1) {
        val leaf = 46 * (1 - open)
        box(door + 23 - leaf + shake, floor - 88, door + 23 + shake, floor - 1, 2f, fill.faded(max(seen, 0.5f)))
        if (open < 0.3f) {
            frame(door - 13 + shake, floor - 78, door + 13 + shake, floor - 52, 2f, onFill.faded(0.35f), 2.5f)
            disc(door - 15 + shake, floor - 38, 3f, onFill)
        }
    }
}
