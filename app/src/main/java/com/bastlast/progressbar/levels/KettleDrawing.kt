package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The kettle of Padlock, which only boils at the right setting. Drawn the same on iPhone, in KettleDrawing.swift.

/** The bar is the thermometer: its bulb, its glass and its marks. */
internal fun Crayon.thermometer(reach: Float, hot: Float) {
    box(-reach - 8, -14f, reach + 10, 14f, 14f, shade(0.26f))
    disc(-reach - 6, 0f, 23f, shade(0.26f))
    disc(-reach - 6, 0f, 16 + hot * 1.5f * sin(time * 12), fill)
    line(-reach - 6, 0f, -reach + 8, 0f, fill, 14f)
    each(21) { mark ->
        val x = -reach + 20 + mark * (reach * 2 - 40) / 20
        line(x, 20f, x, either(mod(mark, 5f) == 0f, 31f, 26f), shade(0.45f), 2.5f)
    }
}

/** The stand, with the plate that heats, and the panel of the dials. */
internal fun Crayon.stand(kettle: Float, left: Float, right: Float, hot: Float) {
    box(left, 84f, right, 180f, 18f, shade(0.22f))
    box(kettle - 84, 170f, right, 188f, 9f, shade(0.34f))
    box(kettle - 58, 163f, kettle + 58, 172f, 4f, shade(0.5f))
    box(kettle - 58, 163f, kettle + 58, 172f, 4f, fill.faded(hot))
    // How hot it is under each dial
    line(left + 16, 94f, right - 16, 94f, shade(0.34f), 2.5f)
}

/**
 * The kettle, on its plate: the hotter it is, the more it trembles and the redder it gets; when it boils it whistles, and its
 * lid dances.
 */
internal fun Crayon.kettle(x: Float, hot: Float, boil: Float) {
    val tremble = sin(time * 47) * (hot * hot * 1.6f + boil * 1.4f)
    at(x + tremble, 162f - boil * abs(sin(time * 21)) * 4, turn = sin(time * 31) * boil * 2) {
        val clatter = abs(sin(time * 29)) * hot * hot * 5
        // The handle, over the lid
        arc(0f, -84f, 46f, 180f, 180f, shade(0.5f), 9f)
        // The spout, on the left
        fill(from(-42f, -30f) {
            curve(-74f, -34f, -72f, -74f, -92f, -86f)
            to(-76f, -98f)
            curve(-52f, -84f, -54f, -66f, -38f, -66f)
            close()
        }, shade(0.66f))
        at(0f, -84 - clatter - boil * (12 + 12 * abs(sin(time * 17))), turn = sin(time * 23) * (hot * hot * 3 + boil * 13)) {
            oval(-34f, -8f, 34f, 8f, shade(0.5f))
            disc(0f, -12f, 7f, ink)
        }
        fill(from(-60f, 0f) {
            curve(-68f, -34f, -50f, -84f, -34f, -84f)
            to(34f, -84f)
            curve(50f, -84f, 68f, -34f, 60f, 0f)
            close()
        }, shade(0.78f))
        // It reddens from below
        clip(-70f, -84 * hot, 70f, 2f) {
            fill(from(-60f, 0f) {
                curve(-68f, -34f, -50f, -84f, -34f, -84f)
                to(34f, -84f)
                curve(50f, -84f, 68f, -34f, 60f, 0f)
                close()
            }, fill.faded(0.25f + 0.55f * hot))
        }
        arc(-18f, -50f, 22f, 170f, 60f, ink, 4f)
        // Asleep when it is cold, then more and more awake
        for (side in floatArrayOf(-1f, 1f)) {
            if (hot < 0.4f) {
                arc(4 + side * 15, -46f, 6f, 20f, 140f, ground, 3.2f)
            } else {
                oval(4 + side * 15 - 5, -48 - 7 * hot, 4 + side * 15 + 5, -48 + 7 * hot, ground)
            }
        }
        if (boil > 0.1f) {
            disc(4f, -26f, 6f, ground)
        } else {
            line(-1f, -27f, 9f, -27f, ground, 3.2f)
        }
    }
}

/** Steam out of the spout, then a whistle. */
internal fun Crayon.steam(x: Float, hot: Float, boil: Float) {
    each(9) { puff ->
        val way = mod(time * (0.35f + hot * 0.5f + boil) + puff / 9, 1f)
        val size = (5 + way * 20) * (0.3f + hot * 0.7f + boil * 0.5f)
        val seen = max(0f, hot - 0.15f) * (1 - way) * 0.75f
        disc(x - 88 - way * (26 + boil * 60) + 8 * sin(puff * 2.4f + time), 66 - way * 62, size, shade(0.7f).faded(seen))
    }
    if (boil > 0.1f) {
        each(3) { wave -> arc(x - 86, 66f, 22 + mod(wave * 14 + time * 90, 42f), 170f, 76f, ink.faded(0.8f), 4f) }
        each(2) { note ->
            val way = mod(time * 1.1f + note / 2, 1f)
            at(x + 40 + note * 30 + 12 * sin(way * 6), 62 - way * 40, turn = 10 * sin(time * 8 + note)) {
                oval(-8f, -5f, 6f, 5f, ink.faded(sin(way * PI.toFloat())))
                line(5f, 0f, 5f, -26f, ink.faded(sin(way * PI.toFloat())), 3f)
                line(5f, -26f, 14f, -20f, ink.faded(sin(way * PI.toFloat())), 3.5f)
            }
        }
    }
}

/** What covers the thermometer for a while, and clears slowly. */
internal fun Crayon.mist(reach: Float, thick: Float) {
    each(30) { puff ->
        val x = -reach + 6 + puff * (reach * 2 - 12) / 29 + 9 * sin(time * 1.3f + puff * 2)
        disc(x, 5 * sin(puff * 1.7f) - (1 - thick) * 16, 27 * min(1f, thick * 1.6f), shade(0.5f).faded(min(1f, thick * 1.8f)))
    }
}
