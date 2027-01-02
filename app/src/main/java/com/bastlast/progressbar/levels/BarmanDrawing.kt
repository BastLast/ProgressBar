package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.sin

// The bar of PouringGlasses, and who keeps it. Drawn the same on iPhone, in BarmanDrawing.swift.

/** The cups behind, one on the other, out of the light, on both sides of the one who serves. */
internal fun Crayon.cups(left: Float, right: Float, y: Float) {
    for (side in floatArrayOf(-1f, 1f)) {
        val start = either(side < 0, left, 96f)
        val end = either(side < 0, -96f, right)
        line(start, y, end, y, shade(0.2f), 4f)
        each(7) { one ->
            val x = start + 20 + one * (end - start - 40) / 6
            each(if (sin(one * 2.3f + side) > 0) 3 else 2) { high ->
                val low = y - 2 - high * 21
                box(x + 6, low - 15, x + 18, low - 4, 5f, shade(0.2f))
                box(x + 9, low - 12, x + 15, low - 7, 2f, ground)
                box(x - 12, low - 19, x + 12, low, 5f, shade(0.15f))
            }
        }
    }
}

/**
 * The barman, seen over the number he leans on: he follows what is poured, holds his head when it overflows, and throws his
 * arms up when the glass is exactly full.
 */
internal fun Crayon.barman(x: Float, y: Float, lookX: Float, lookY: Float, worry: Float, glad: Float) {
    val hop = glad * abs(sin(time * 12)) * 7
    at(x, y - hop) {
        // His shirt, his waistcoat and his bow tie
        box(-32f, 27f, 32f, 62f, 14f, shade(0.85f))
        fill(through(-32f, 34f, -12f, 28f, 0f, 62f, -32f, 62f), shade(0.3f))
        fill(through(32f, 34f, 12f, 28f, 0f, 62f, 32f, 62f), shade(0.3f))
        fill(through(-12f, 26f, 0f, 32f, -12f, 39f), fill)
        fill(through(12f, 26f, 0f, 32f, 12f, 39f), fill)
        for (side in floatArrayOf(-1f, 1f)) {
            // On the number, on his cheeks, or in the air
            val handX = side * (40 - 16 * worry + 12 * glad)
            val handY = 58 - 52 * worry - 74 * glad
            line(side * 30, 42f, side * (46 + 4 * worry), 50 - 20 * worry - 34 * glad, shade(0.85f), 10f)
            line(side * (46 + 4 * worry), 50 - 20 * worry - 34 * glad, handX, handY, shade(0.85f), 9f)
            disc(handX, handY, 7.5f, ink)
        }
        disc(0f, 0f, 27f, ground)
        disc(0f, 0f, 24f, ink)
        // Parted hair, and a moustache
        fill(from(-24f, -3f) {
            curve(-24f, -32f, 24f, -32f, 24f, -3f)
            curve(16f, -18f, 2f, -16f, -4f, -20f)
            curve(-10f, -12f, -20f, -14f, -24f, -3f)
            close()
        }, shade(0.34f))
        for (side in floatArrayOf(-1f, 1f)) {
            val wide = 3.2f + 2.2f * worry
            if (glad > 0.5f) {
                arc(side * 9, -1f, 4.5f, 200f, 140f, ground, 3f)
            } else {
                disc(side * 9 + lookX * 4, -2 + lookY * 4, wide, ground)
            }
            fill(from(0f, 9f) {
                bend(side * 9, 4f, side * 17, 12f)
                bend(side * 8, 16f, 0f, 12f)
                close()
            }, shade(0.34f))
        }
        if (worry > 0.3f) disc(0f, 17f, 3.5f, ground)
        if (worry > 0.3f) {
            each(3) { drop ->
                val way = mod(time * 1.8f + drop / 3, 1f)
                disc(either(drop == 1f, 1f, -1f) * (26 + way * 18), -22 + way * way * 30, 3f, ink.faded(1 - way))
            }
        }
    }
}
