package com.bastlast.progressbar.levels

import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The padlock of PasswordStrength, which works out. Drawn the same on iPhone, in LockDrawing.swift.

/**
 * A padlock with arms, from its feet: asleep for nothing, it flexes them more and more the stronger the word is. It shakes
 * its head when it is not impressed, and lifts its shackle as a hat once it is.
 */
internal fun Crayon.strongLock(x: Float, y: Float, strong: Float, no: Float, open: Float) {
    at(x + sin(no * 19) * no * 7, y) {
        val muscle = 4 + 9 * strong
        val lift = max(open, strong)
        val tremble = sin(time * 31) * strong * 1.2f
        for (side in floatArrayOf(-1f, 1f)) {
            line(side * 9, -7f, side * 10, -1f, shade(0.6f), 7f)
            // From hanging down to a fist beside the head
            val (elbowX, elbowY) = side * (26 + 7 * lift) to -16 - 8 * lift
            val (fistX, fistY) = side * (27 - 3 * lift) + tremble to -4 - 40 * lift - 12 * open
            line(side * 17, -26f, elbowX, elbowY, shade(0.6f), 7f)
            line(elbowX, elbowY, fistX, fistY, shade(0.6f), 6.5f)
            disc((side * 17 + elbowX) / 2, (-26 + elbowY) / 2 - muscle * 0.35f, muscle, shade(0.6f))
            disc(fistX, fistY, 5f, shade(0.75f))
        }
        // Its shackle, which is its hat
        at(0f, -38 - 13 * open, turn = -16 * open) {
            arc(0f, 0f, 11f, 180f, 180f, ink, 5.5f)
            line(-11f, 0f, -11f, 7f, ink, 5.5f)
            line(11f, 0f, 11f, either(open > 0.2f, 1f, 7f), ink, 5.5f)
        }
        box(-20f, -37f, 20f, -4f, 8f, fill)
        // Asleep, then awake, then wide awake
        val awake = min(1f, strong * 4)
        for (side in floatArrayOf(-1f, 1f)) {
            if (awake < 0.15f) {
                line(side * 8 - 3, -24f, side * 8 + 3, -24f, onFill, 2.2f)
            } else {
                oval(side * 8 - 3.2f, -24 - 4 * awake, side * 8 + 3.2f, -24 + 4 * awake, onFill)
                disc(side * 8 + 1, -25f, 1.2f, fill)
            }
        }
        if (strong > 0.55f || open > 0) arc(0f, -17f, 6f, 15f, 150f, onFill, 2.4f)
        if (strong <= 0.55f && open == 0f) line(-4f, -13f, 4f, -13f, onFill, 2.4f)
        if (strong < 0.04f && open == 0f) {
            val puff = mod(time * 0.5f, 1f)
            write("z", 24 + puff * 8, -40 - puff * 16, 13f, ink.faded(1 - puff))
        }
        if (strong > 0.5f && open == 0f) {
            val drop = mod(time * 1.3f, 1f)
            disc(25f, -40 + drop * 14, 2.4f, ink.faded(1 - drop))
        }
    }
}

/** The plates that make a barbell of the bar: one more at each end as the word gets stronger. */
internal fun Crayon.plates(left: Float, right: Float, y: Float, strong: Float) {
    each(3) { plate ->
        val seen = min(1f, max(0f, strong * 3.4f - plate))
        val tall = (20 - plate * 3) * seen
        if (seen > 0.05f) {
            box(left - 9 - plate * 8, y - tall, left - 3 - plate * 8, y + tall, 2.5f, shade(0.7f - plate * 0.14f))
            box(right + 3 + plate * 8, y - tall, right + 9 + plate * 8, y + tall, 2.5f, shade(0.7f - plate * 0.14f))
        }
    }
    line(left - 30, y, left + 4, y, shade(0.5f), 4f)
    line(right - 4, y, right + 30, y, shade(0.5f), 4f)
}
