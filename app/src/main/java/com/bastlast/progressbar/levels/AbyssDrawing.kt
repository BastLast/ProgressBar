package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The picture of StepBack. Drawn the same on iPhone, in AbyssDrawing.swift.

/**
 * What StepBack draws back from: a level, on the phone of somebody, who sits on a planet, which is the bar of a level.
 * [near] is how much larger than itself the planet is when the phone fills the screen, [zoom] how much it is now.
 */
internal fun Crayon.abyss(reach: Float, near: Float, zoom: Float, share: Float, label: String, labelY: Float, size: Float) {
    val high = 8 + 15 * min(1f, (zoom - 1) / 2)
    val far = min(1f, max(0f, (26 - zoom) / 18))
    // Somebody is that small on it
    val small = 0.05f
    val atX = -reach * 0.26f
    val atY = -high - 100 * small
    val fixed = near / (near - 1) * (1 - zoom)
    stars(reach, far)
    at(atX * fixed, atY * fixed, wide = zoom, high = zoom) {
        if (zoom > 20) {
            // So near that only the ground around is drawn
            val side = reach * 1.6f / zoom
            val lit = -reach + 2 * reach * share
            val edge = min(atX + side, max(atX - side, lit))
            box(atX - side, -high, edge, -high + side, 0f, fill)
            box(edge, -high, atX + side, -high + side, 0f, shade(0.22f))
        } else {
            barPlanet(reach, high, share)
            village(reach, -high, atX)
        }
        at(atX, atY, wide = small, high = small) { playsOutside(label, labelY / (near * small), size / (near * small), reach / (near * small), share) }
    }
    write(label, 0f, labelY, size, ink.faded((3.4f - zoom) / 1.8f))
}

private fun Crayon.stars(reach: Float, seen: Float) {
    if (seen > 0) {
        each(46) { star ->
            val x = (mod(star * 0.5698f, 1f) * 2.5f - 1.25f) * reach
            val y = mod(star * 0.7549f, 1f) * 420 - 190
            disc(x, y, 1.2f + mod(star * 0.73f, 1f) * 1.6f, ink.faded(seen * (0.45f + 0.3f * sin(time * 1.5f + star))))
        }
    }
}

private fun Crayon.barPlanet(reach: Float, high: Float, share: Float) {
    val deep = (high - 8) / 15
    box(-reach, -high, reach, high, high, shade(0.22f))
    clip(-reach, -high, -reach + 2 * reach * share, high) { box(-reach, -high, reach, high, high, fill) }
    // Its seas
    each(7) { sea ->
        val x = (-0.84f + sea * 0.28f) * reach
        val y = 5 + 5 * sin(sea * 2.1f)
        oval(x - 30 - 8 * sin(sea * 3), y - 4, x + 30 + 9 * sin(sea * 5), y + 4, ground.faded(0.3f * deep))
    }
}

/** Houses, trees and hills, all along; but not where somebody sits. */
private fun Crayon.village(reach: Float, y: Float, away: Float) {
    each(23) { one ->
        val x = (-0.9f + one * 0.082f) * reach
        val size = 5 + 3 * abs(sin(one * 2.7f))
        if (abs(x - away) > 11) {
            if (mod(one, 5f) == 2f) {
                fill(through(x - size * 1.9f, y + 0.5f, x, y - size * 2.1f, x + size * 1.9f, y + 0.5f), shade(0.32f))
            } else if (mod(one, 3f) == 0f) {
                box(x - size * 0.7f, y - size, x + size * 0.7f, y + 0.5f, 0f, shade(0.5f))
                fill(through(x - size, y - size, x, y - size * 1.8f, x + size, y - size), shade(0.72f))
                box(x - size * 0.2f, y - size * 0.55f, x + size * 0.2f, y + 0.5f, 0f, shade(0.2f))
            } else {
                line(x, y, x, y - size, shade(0.4f), size * 0.2f)
                disc(x, y - size * 1.3f, size * 0.55f, shade(0.58f))
            }
        }
    }
}

/** Seen from behind, a phone in both hands; its screen is 77 wide, and its middle 3 under the bar of its level. */
private fun Crayon.playsOutside(label: String, labelY: Float, size: Float, reach: Float, share: Float) {
    each(9) { tuft ->
        val x = -232 + tuft * 58 + 9 * sin(tuft * 4)
        if (abs(x) > 40) { each(3) { blade -> line(x + blade * 4, 101f, x + blade * 7 - 3, 89 - 3 * sin(blade * 1.6f), shade(0.4f), 3f) } }
    }
    line(152f, 102f, 152f, 24f, shade(0.34f), 13f)
    disc(152f, -8f, 44f, shade(0.42f))
    disc(122f, 14f, 28f, shade(0.42f))
    disc(184f, 10f, 30f, shade(0.42f))
    box(-43.5f, -18f, 43.5f, 24f, 5.5f, shade(0.5f))
    box(-38.5f, -15.5f, 38.5f, 21.5f, 2.5f, ground)
    write(label, 0f, labelY, size, ink)
    val half = 0.9f
    box(-reach, -half, reach, half, half, shade(0.16f))
    if (share > 0.01f) { box(-reach, -half, -reach + 2 * reach * share, half, half, fill) }
    // Arms, then a back and a head with its cap
    for (side in floatArrayOf(-1f, 1f)) {
        trace(from(side * 21, 66f) { bend(side * 52, 56f, side * 43, 19f) }, ground, 14f)
        trace(from(side * 21, 66f) { bend(side * 52, 56f, side * 43, 19f) }, fill, 10f)
        line(side * 42.5f, 18f, side * 38, 9f, ink, 7f)
    }
    fill(from(-30f, 102f) {
        curve(-34f, 74f, -24f, 60f, 0f, 60f)
        curve(24f, 60f, 34f, 74f, 30f, 102f)
        close()
    }, fill)
    disc(0f, 44f, 17f, ground)
    disc(0f, 44f, 14.5f, ink)
    fill(from(-15f, 43f) {
        curve(-15f, 23f, 15f, 23f, 15f, 43f)
        close()
    }, shade(0.45f))
}
