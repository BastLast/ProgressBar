package com.bastlast.progressbar.levels

import kotlin.math.sin

// The petrol station of HoldButton. Drawn the same on iPhone, in PetrolDrawing.swift.

/**
 * The pick-up at the pump: the button, at this place, is the nozzle in its tank. [tank] and [held] go from 0 to 1;
 * [gone] is how far it has driven off.
 */
internal fun Crayon.refuel(x: Float, y: Float, pump: Float, tank: Float, held: Float, gone: Float) {
    val floor = y + 44
    val end = pump - 30
    val high = y - 26
    petrolPump(pump, floor, tank)
    val hose = from(x + 40, y + 8) { curve(x + 110, floor + 12, end - 70, floor + 12, end, high) }
    trace(hose, ground, 13f)
    trace(hose, shade(0.55f), 8f)
    // What goes through it, from the pump to the tank
    if (held > 0) {
        each(4) { drop ->
            val way = mod(time * 0.9f + drop / 4, 1f)
            val back = 1 - way
            disc(back * back * back * end + 3 * back * back * way * (end - 70) + 3 * back * way * way * (x + 110) + way * way * way * (x + 40),
                 back * back * back * high + 3 * back * back * way * (floor + 12) + 3 * back * way * way * (floor + 12) + way * way * way * (y + 8), 5.5f, fill)
        }
    }
    box(x - 62, y - 9, x - 40, y + 9, 4f, shade(0.6f))
    pickUp(x - 142 - gone, floor, (x - gone) / 18, tank, held, gone)
}

private fun Crayon.petrolPump(x: Float, floor: Float, tank: Float) {
    box(x - 32, floor - 124, x + 32, floor, 9f, shade(0.4f))
    box(x - 40, floor - 8, x + 40, floor, 4f, shade(0.28f))
    box(x - 21, floor - 110, x + 21, floor - 66, 5f, ground)
    // A drop on its screen, which fills as the tank does
    val drop = from(x, floor - 106) {
        curve(x + 4, floor - 97, x + 13, floor - 91, x + 13, floor - 83)
        curve(x + 13, floor - 67, x - 13, floor - 67, x - 13, floor - 83)
        curve(x - 13, floor - 91, x - 4, floor - 97, x, floor - 106)
        close()
    }
    fill(drop, shade(0.25f))
    clip(x - 14, floor - 71 - 36 * tank, x + 14, floor - 70) { fill(drop, fill) }
    box(x - 34, floor - 80, x - 26, floor - 58, 3f, shade(0.65f))
}

private fun Crayon.pickUp(x: Float, floor: Float, roll: Float, tank: Float, held: Float, gone: Float) {
    val isGlad = held > 0 || gone > 0
    at(x, floor + either(gone > 0, sin(time * 40) * 1.2f, 0f)) {
        // The bed, then the cab and its bonnet
        box(-14f, -60f, 92f, -20f, 6f, shade(0.45f))
        line(-8f, -66f, 88f, -66f, shade(0.45f), 5f)
        fill(from(-10f, -20f) {
            to(-10f, -92f)
            bend(-10f, -102f, -20f, -102f)
            to(-54f, -102f)
            bend(-62f, -102f, -66f, -94f)
            to(-78f, -64f)
            bend(-112f, -62f, -116f, -46f)
            to(-116f, -20f)
            close()
        }, fill)
        val window = from(-20f, -64f) {
            to(-20f, -92f)
            to(-53f, -92f)
            to(-66f, -64f)
            close()
        }
        fill(window, ground)
        // Who waits looks back at the nozzle, and is soon bored
        disc(-36f, -72f, 11f, ink)
        line(-47f, -79f, -25f, -79f, shade(0.5f), 6f)
        val look = either(gone > 0, -3f, 3f)
        disc(-40 + look, -72f, 1.8f, ground)
        disc(-33 + look, -72f, 1.8f, ground)
        trace(from(-40 + look, either(isGlad, -67.5f, -65f)) { bend(-36.5f + look, either(isGlad, -63.5f, -68.5f), -33 + look, either(isGlad, -67.5f, -65f)) }, ground, 1.8f)
        box(-118f, -28f, 96f, -18f, 5f, shade(0.6f))
        disc(-110f, -44f, 5f, ink)
        for (wheel in floatArrayOf(-76f, 54f)) {
            at(wheel, -16f, turn = roll * 57) {
                disc(0f, 0f, 22f, ground)
                disc(0f, 0f, 18f, shade(0.28f))
                disc(0f, 0f, 8f, shade(0.75f))
                line(-14f, 0f, 14f, 0f, shade(0.5f), 3f)
                line(0f, -14f, 0f, 14f, shade(0.5f), 3f)
            }
        }
    }
    // Off it goes
    if (gone > 0) { each(3) { puff -> disc(x + 112 + puff * 20, floor - 14 - puff * 7, 7 + puff * 3, shade(0.5f).faded(0.5f - puff * 0.13f)) } }
}

/** The bar is the edge of a roof, on two posts, with lamps under it. */
internal fun Crayon.forecourt(reach: Float, left: Float, right: Float, floor: Float, low: Float) {
    for (side in floatArrayOf(-1f, 1f)) { box(side * (reach - 14) - 5, 4f, side * (reach - 14) + 5, floor, 0f, shade(0.2f)) }
    for (lamp in floatArrayOf(-0.5f, 0f, 0.5f)) {
        fill(through(lamp * reach - 16, 14f, lamp * reach + 16, 14f, lamp * reach + 92, floor, lamp * reach - 92, floor), ink.faded(0.045f))
        box(lamp * reach - 18, 7f, lamp * reach + 18, 14f, 3f, shade(0.6f))
    }
    box(left, floor, right, low, 0f, shade(0.14f))
    each(9) { dash -> line(left + dash * 110, floor + 20, left + dash * 110 + 46, floor + 20, shade(0.26f), 4f) }
}
