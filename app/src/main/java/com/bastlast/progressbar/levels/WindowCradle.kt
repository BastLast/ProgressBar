package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar of [BothButtons] is the cradle of a window cleaner, hung from a rope at each end. Pulled by one only, it leans
 * and sends them sliding; pulled by both, it goes up, and the windows behind go by, clean.
 */
internal class WindowCradle(scene: Scene) : Chalk(scene) {
    /** How high it is, from 0 to 1, as is drawn; and how far it leans, in degrees, its right end the lower. */
    var high = 0f
    var lean = 0f

    /** Where the buttons are, on each side, and whether each is held. */
    var keyX = 260f
    var keyY = 105f
    var isLeft = false
    var isRight = false
    private var shown = 0f

    /** How far it leans as it is drawn. */
    var leaning = 0f
    private var place = -0.34f
    private var wipe = 0f
    private var turned = floats(2, 0f)

    /** How high the whole house is. */
    private val climb = 640f
    private val floorHigh = 128f

    override fun live(seconds: Float) {
        shown = near(shown, high, 12f, seconds)
        leaning = near(leaning, lean, 9f, seconds)
        // Downhill, until the rail stops them
        place = near(place, pick(abs(leaning) < 1.5f, -0.34f, pick(leaning > 0f, 0.86f, -0.86f)), 3.4f, seconds)
        val works = abs(leaning) < 1.5f
        wipe += seconds * pick(works && !calm, 5f, 0f)
        if (isLeft) {
            turned[0] += seconds * 260f
        }
        if (isRight) {
            turned[1] += seconds * 260f
        }
    }

    override fun picture() {
        house()
        ropes()
        at(0f, 0f, leaning) { cradle() }
    }

    private fun house() {
        val down = shown * climb
        val roof = -climb - 74f + down
        // The sky, then the wall under its roof
        if (roof > top) {
            for (star in 0 until 16) {
                val x = -right + f(star * 137 % 100) / 50f * right
                circle(x, top + f(star * 61 % 100) / 100f * 100f, 1.6f + f(star % 3) * 0.5f, faded(ink, 0.5f + wave(0.3f, f(star)) * 0.2f))
            }
        }
        box(-reach - 26f, max(top - 4f, roof), reach + 26f, low + 4f, 0f, shade(0.085f))
        box(-reach - 36f, roof - 12f, reach + 36f, roof, 3f, shade(0.3f))
        val columns = 6
        val wide = (reach * 2f + 20f) / f(columns)
        for (floor in 0 until 6) {
            val y = -climb + down + f(floor) * floorHigh
            if (y > top - 80f && y < low + 80f) {
                for (column in 0 until columns) {
                    pane(-reach - 10f + wide * (f(column) + 0.5f), y, wide * 0.3f, floor * columns + column)
                }
            }
        }
        // The pavement, where it starts
        val street = low - 20f + down
        if (street < low + 4f) {
            box(-right - 4f, street, right + 4f, low + 4f, 0f, shade(0.2f))
        }
    }

    /** Those under the cradle have been cleaned, and shine. */
    private fun pane(x: Float, y: Float, wide: Float, number: Int) {
        val isClean = y > 10f && shown > 0.02f
        val isLit = number * 7 % 11 < 3
        box(x - wide, y - 32f, x + wide, y + 32f, 5f, tint(isLit, faded(fill, 0.34f), shade(0.17f)))
        line(x - wide - 5f, y + 36f, x + wide + 5f, y + 36f, shade(0.26f), 5f)
        line(x, y - 30f, x, y + 30f, shade(0.085f), 4f)
        if (number % 4 == 1) {
            // Somebody has a plant
            box(x + 8f, y + 18f, x + 22f, y + 33f, 3f, shade(0.3f))
            for (leaf in 0 until 3) {
                line(x + 15f, y + 18f, x + 7f + f(leaf) * 8f, y + 3f - f(leaf % 2) * 6f, shade(0.3f), 4f)
            }
        }
        if (isClean) {
            line(x - wide + 8f, y - 8f, x - wide + 22f, y - 24f, shade(0.62f), 4f)
            line(x - wide + 10f, y + 6f, x - wide + 32f, y - 20f, shade(0.62f), 2.4f)
        } else {
            for (spot in 0 until 3) {
                circle(x - wide + 11f + f(spot) * 11f, y - 16f + f((spot + number) % 3) * 13f, 4.4f, shade(0.24f))
            }
        }
    }

    /** From each end up to a pulley, and back down to a winch, which is a button. */
    private fun ropes() {
        for (side in both) {
            val isHeld = pick(side < 0f, pick(isLeft, 1f, 0f), pick(isRight, 1f, 0f)) > 0f
            val colour = tint(isHeld, ink, shade(0.5f))
            val end = side * (reach - 6f)
            val fall = side * leaning * reach * pi / 180f
            line(end, top - 4f, end, fall - 40f, colour, 4f)
            line(side * (keyX + 30f), top - 4f, side * (keyX + 30f), keyY, colour, 4f)
            // The winch turns behind its button
            at(side * keyX, keyY, turned[whole(pick(side < 0f, 0f, 1f))]) {
                circle(0f, 0f, 46f, shade(0.3f))
                for (tooth in 0 until 8) {
                    at(0f, 0f, f(tooth) * 45f) { box(-7f, -54f, 7f, -40f, 3f, shade(0.3f)) }
                }
            }
        }
    }

    private fun cradle() {
        box(-reach - 5f, -13f, reach + 5f, 13f, 13f, shade(0.5f))
        // The rail, left open where the number is
        for (side in both) {
            line(side * (reach - 6f), 0f, side * (reach - 6f), -42f, shade(0.6f), 5f)
            line(side * (reach - 6f), -40f, side * 78f, -40f, shade(0.45f), 4f)
            line(side * 78f, -40f, side * 78f, -6f, shade(0.45f), 4f)
        }
        val x = place * reach
        bucket(x - 48f)
        at(x, -9f, -leaning * 0.6f) { cleaner() }
    }

    private fun bucket(x: Float) {
        part(start(x - 13f, -31f) {
            to(x + 13f, -31f)
            to(x + 9f, -9f)
            to(x - 9f, -9f)
            close()
        }, shade(0.66f), 3f)
        arc(x, -31f, 12f, 180f, 180f, shade(0.5f), 2.6f)
        circle(x - 5f, -33f, 5f, ink)
        circle(x + 4f, -34f, 6f, ink)
    }

    /** They wipe as long as it is level, and hold on when it is not. */
    private fun cleaner() {
        val isAfraid = abs(leaning) > 1.5f
        val hand = pick(isAfraid, 34f, 30f + sin(wipe) * 9f)
        val height = pick(isAfraid, -96f - abs(wave(3f)) * 6f, -92f + cos(wipe * 2f) * 5f)
        for (leg in both) {
            limb(start(leg * 6f, -30f) { to(leg * pick(isAfraid, 13f, 7f), -4f) }, shade(0.5f), 10f, 3f)
        }
        part(round(-15f, -66f, 15f, -24f, 12f), fill, 3f)
        limb(start(-10f, -56f) { bend(-24f, -50f, pick(isAfraid, -34f, -17f), pick(isAfraid, -90f, -32f)) }, fill, 9f, 3f)
        limb(start(10f, -56f) { bend(26f, -60f, hand, height + 8f) }, fill, 9f, 3f)
        // What they wipe with
        line(hand, height + 8f, hand, height - 2f, shade(0.6f), 4f)
        line(hand - 11f, height - 4f, hand + 11f, height - 4f, ink, 6f)
        circle(0f, -78f, 15f, ground)
        circle(0f, -78f, 12.5f, ink)
        part(start(-14f, -80f) {
            bend(-13f, -94f, 0f, -94f)
            bend(13f, -94f, 14f, -80f)
            close()
        }, shade(0.5f), 0f)
        line(-16f, -80f, 19f, -80f, shade(0.5f), 4f)
        for (eye in both) {
            circle(eye * 4f + 2f, -75f, pick(isAfraid, 2.4f, 1.8f), ground)
        }
        if (isAfraid) {
            circle(2f, -69f, 2.4f, ground)
        } else {
            arc(2f, -72f, 4f, 30f, 120f, ground, 1.8f)
        }
    }
}
