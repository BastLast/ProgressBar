package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.sin

// The phone of GreasyPattern, and what its owner was eating. Drawn the same on iPhone, in FriesDrawing.swift.

/** The phone around the nine dots, whose middle is told; its glass shines once it is unlocked. */
internal fun Crayon.lockedPhone(x: Float, y: Float, half: Float, high: Float, open: Float) {
    box(x - half - 9, y - high - 9, x + half + 9, y + high + 9, 30f, shade(0.34f))
    box(x - half, y - high, x + half, y + high, 22f, ground)
    if (open > 0) box(x - half, y - high, x + half, y + high, 22f, fill.faded(0.25f * open))
    box(x - 24, y - high + 7, x + 24, y - high + 13, 3f, shade(0.34f))
    for (key in floatArrayOf(-0.5f, -0.2f)) { box(x + half + 9, y + high * key, x + half + 13, y + high * key + 26, 2f, shade(0.34f)) }
}

/** The fries in their box, which jump when the pattern is wrong, and are lifted one after the other when it is right. */
internal fun Crayon.fries(x: Float, y: Float, jump: Float, glad: Float) {
    each(8) { one ->
        val lean = (one - 3.5f) * 5
        val lift = abs(sin(time * 20 + one)) * jump * 10 + glad * abs(sin(time * 9 + one)) * 22
        val long = 72 + 15 * sin(one * 2.7f)
        at(x + (one - 3.5f) * 10, y - 34 - lift, turn = lean + 2 * sin(time * 1.5f + one)) {
            line(0f, 20f, 0f, -long + 20, ground, 13f)
            line(0f, 20f, 0f, -long + 20, pick(mod(one, 2f) == 0f, fill, fill.faded(0.72f)), 9f)
        }
    }
    fill(from(x - 48, y - 62) {
        bend(x, y - 38, x + 48, y - 62)
        to(x + 36, y)
        to(x - 36, y)
        close()
    }, shade(0.8f))
    fill(through(x - 30, y - 30, x - 16, y - 27, x - 13, y, x - 26, y), shade(0.5f))
    fill(through(x + 30, y - 30, x + 16, y - 27, x + 13, y, x + 26, y), shade(0.5f))
}

/** What fell on the table, and the two fries out of the box. */
internal fun Crayon.crumbs(x: Float, y: Float) {
    at(x - 74, y - 5, turn = -6f) { line(-26f, 0f, 22f, 0f, fill, 9f) }
    at(x + 62, y - 6, turn = 9f) { line(-14f, 0f, 14f, 0f, fill.faded(0.72f), 9f) }
    each(7) { crumb -> disc(x - 120 + crumb * 37, y - 1 - 2 * abs(sin(crumb * 3)), 1.8f, shade(0.6f)) }
}
