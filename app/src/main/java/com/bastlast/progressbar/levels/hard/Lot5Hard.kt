package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

// What only the HARDCORE version of some levels has. Drawn the same on iPhone, in Levels/Hard/Lot5Hard.swift.

/** On the wall of GameAsleep: how long to sleep, and how long that is, once round. */
internal fun Crayon.tenSeconds(x: Float, y: Float) {
    for (side in floatArrayOf(-1f, 1f)) {
        disc(x + side * 19, y - 33, 10f, shade(0.5f))
        line(x + side * 22, y + 32, x + side * 27, y + 41, shade(0.5f), 5f)
    }
    disc(x, y, 38f, shade(0.5f))
    disc(x, y, 32f, ground)
    each(10) { second ->
        val way = second * PI.toFloat() / 5
        val isPast = mod(time, 10f) >= second
        disc(x + 26 * sin(way), y - 26 * cos(way), 2.8f, pick(isPast, fill, shade(0.35f)))
    }
    write("10 s", x, y, 17f, ink)
}

/** The fog that hides the tower of MinuteStrike, as far over it as told: nothing is seen of the hour any more. */
internal fun Crayon.fog(left: Float, right: Float, over: Float) {
    val away = (1 - over) * 420
    val wide = right - left
    each(24) { puff ->
        val column = mod(puff, 4f)
        val row = (puff - column) / 4
        val x = left + wide * (column + 0.5f) / 4 + away + 9 * sin(time * 0.9f + puff * 1.7f)
        val y = -128 + row * 54 + 5 * cos(time * 1.1f + puff * 2)
        disc(x, y, 48 + 7 * sin(puff * 2.3f), shade(0.26f))
    }
    each(7) { puff ->
        val x = left + wide * (0.16f + 0.7f * mod(puff * 0.38f, 1f)) + away + 11 * sin(time * 0.7f + puff * 1.7f)
        val y = -118 + puff * 42
        arc(x, y, 26f, 190f, 130f, shade(0.42f), 6f)
    }
    write("?", (left + right) / 2 + away, 4f, 54f, shade(0.6f))
}
