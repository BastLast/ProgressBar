package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

// What only the HARDCORE version of some levels has. Drawn the same on iPhone, in Levels/Hard/Lot5Hard.swift.

/** On the wall of GameAsleep: how long to sleep, and how long that is, once round; then how long it was, from 0 on. */
internal fun Crayon.tenSeconds(x: Float, y: Float, slept: Float) {
    for (side in floatArrayOf(-1f, 1f)) {
        disc(x + side * 19, y - 33, 10f, shade(0.5f))
        line(x + side * 22, y + 32, x + side * 27, y + 41, shade(0.5f), 5f)
    }
    disc(x, y, 38f, shade(0.5f))
    disc(x, y, 32f, ground)
    each(10) { second ->
        val way = second * PI.toFloat() / 5
        val isPast = if (slept < 0) mod(time, 10f) >= second else slept > second
        disc(x + 26 * sin(way), y - 26 * cos(way), 2.8f, pick(isPast, fill, shade(0.35f)))
    }
    write(if (slept < 0) "10 s" else "${slept.toInt()} s", x, y, if (slept < 0) 17f else 21f, ink)
}
