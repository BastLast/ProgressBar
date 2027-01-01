package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * The door of [KnockKnock], on a step that is the bar, and who knocks from the other side: eyes in the letterbox, feet
 * under it, and a penguin with its suitcase once it is open.
 */
internal class DoorGuest(scene: Scene) : Chalk(scene) {
    /** The floor, from the middle of a bar. */
    var floor = 0f
    var isOpen = false
    private var jolt = 0f
    private var inside = 0f
    private var turn = 0f
    private var call = 0f
    private var open = 0f
    private var peek = 0f

    /** The guest knocks, or the player does. */
    fun knock(isGuest: Boolean) {
        jolt = 1f
        inside = pick(isGuest, 1f, 0f)
        peek = pick(isGuest, peek, 1f)
        for (speck in 0 until 5) {
            val side = f(speck - 2) * 24f
            bit(side, top + 30f, side * 0.6f, 50f, 0.6f, 2.6f)
        }
    }

    /** The screen was tapped: the handle moves for nothing, and the edges tell to knock from behind. */
    fun tap() {
        turn = 1f
        call = 1f
    }

    /** The middle of the plate the number is on. */
    fun plateY(): Float = top + 24f + (floor - top - 24f) * 0.36f

    fun shift(): Float = sin(jolt * 9f) * jolt * 6f

    override fun live(seconds: Float) {
        jolt = max(0f, jolt - seconds / 0.22f)
        turn = max(0f, turn - seconds / 0.5f)
        call = max(0f, call - seconds / 1.2f)
        peek = near(peek, pick(mod(time, 5f) > 3.4f, 1f, 0f), pick(peek > 0.5f, 1.2f, 6f), seconds)
        open = pick(isOpen, min(1f, open + seconds * 4f), 0f)
    }

    override fun picture() {
        val above = top + 24f
        val tall = floor - above
        val half = tall * 0.3f
        // The wall, and the lamp over the street
        for (row in 0 until 5) {
            val y = above + 10f + f(row) * tall / 5f
            for (side in both) {
                val x = side * (half + 62f + f(row % 2) * 34f + f(row * 37 % 5) * 22f)
                box(x - 17f, y, x + 17f, y + 13f, 3f, shade(0.1f))
            }
        }
        part(round(-half - 15f, above - 15f, half + 15f, floor, 12f), shade(0.3f))
        box(-half - 3f, above - 3f, half + 3f, floor, 5f, tint(isOpen, fill, ground))
        if (isOpen) {
            clip(round(-half - 3f, above - 3f, half + 3f, floor, 5f)) {
                at(0f, floor - abs(sin(open * 9f)) * 7f, sin(open * 9f) * 4f, tall / 190f, tall / 190f) { guest() }
            }
        }
        // It turns on its hinges, which are on the left
        at(-half + shift(), 0f, 0f, 1f - 0.84f * ease(open), 1f) { door(above, half, tall) }
        if (!isOpen) {
            under(half)
        }
        box(-half - 30f, floor - 1f, half + 30f, floor + 5f, 2f, shade(0.55f))
        for (speck in bits) {
            circle(speck.x, speck.y, speck.size, faded(ink, 0.7f * (1f - speck.gone)))
        }
        if (call > 0f) {
            edges()
        }
    }

    private fun door(above: Float, half: Float, tall: Float) {
        val wide = half * 2f
        val wood = shade(0.24f)
        box(0f, above, wide, floor - 5f, 4f, wood)
        for (plank in 1 until 4) {
            val x = wide * f(plank) / 4f
            line(x, above + 3f, x, floor - 9f, shade(0.15f), 3f)
        }
        for (hinge in 0 until 2) {
            val y = above + tall * (0.12f + 0.68f * f(hinge))
            paint(start(-3f, y - 6f) {
                to(wide * 0.6f, y - 3f)
                bend(wide * 0.7f, y, wide * 0.6f, y + 3f)
                to(-3f, y + 6f)
                close()
            }, shade(0.46f))
            circle(7f, y, 2.4f, ground)
            circle(wide * 0.45f, y, 2f, ground)
        }
        // The plate the number is on
        part(round(wide * 0.13f, above + tall * 0.2f, wide * 0.87f, above + tall * 0.52f, 7f), ground, 0f)
        trace(round(wide * 0.13f, above + tall * 0.2f, wide * 0.87f, above + tall * 0.52f, 7f), shade(0.5f), 2.6f)
        letterbox(wide * 0.5f, above + tall * 0.65f, half * 0.52f)
        val knobY = above + tall * 0.62f
        at(wide - 13f, knobY, sin(turn * 12f) * turn * 28f) {
            part(round(-5f, -11f, 7f, 14f, 5f), shade(0.5f), 2f)
            limb(start(0f, 0f) { bend(-9f, -1f, -18f, 2f) }, fill, 6.5f, 2f)
            circle(0f, 0f, 5f, fill)
        }
    }

    /** Somebody looks out of it. */
    private fun letterbox(x: Float, y: Float, half: Float) {
        box(x - half - 3f, y - 10f, x + half + 3f, y + 10f, 5f, shade(0.5f))
        box(x - half, y - 7f, x + half, y + 7f, 3f, ground)
        val seen = ease(peek)
        if (seen > 0.05f) {
            clip(round(x - half, y - 7f, x + half, y + 7f, 3f)) {
                val look = wave(0.35f) * 3f
                for (side in both) {
                    circle(x + side * 9f, y + 11f * (1f - seen), 7f, ink)
                    circle(x + side * 9f + look, y + 11f * (1f - seen), 3f, ground)
                }
            }
        }
        // Its flap is lifted from behind
        box(x - half, y - 7f - 5f * seen, x + half, y + 7f - 13f * seen, 3f, shade(0.62f))
    }

    /** Light, and two feet that cannot wait. */
    private fun under(half: Float) {
        box(-half + 3f, floor - 6f, half - 3f, floor - 1f, 0f, fill)
        for (side in both) {
            val taps = max(0f, wave(0.9f, side)) * 3f + inside * jolt * 3f
            box(side * 13f - 9f + wave(0.2f) * 5f, floor - 6f, side * 13f + 9f + wave(0.2f) * 5f, floor - 1f - taps, 1f, ground)
        }
    }

    /** From its feet. */
    private fun guest() {
        for (side in both) {
            oval(side * 15f, -5f, 15f, 6f, shade(0.6f))
        }
        part(start(-36f, -8f) {
            curve(-46f, -70f, -34f, -122f, 0f, -122f)
            curve(34f, -122f, 46f, -70f, 36f, -8f)
            bend(0f, 4f, -36f, -8f)
            close()
        }, shade(0.2f), 3f)
        paint(start(-24f, -10f) {
            curve(-32f, -60f, -30f, -84f, -17f, -100f)
            curve(-8f, -104f, 0f, -98f, 0f, -92f)
            curve(0f, -98f, 8f, -104f, 17f, -100f)
            curve(30f, -84f, 32f, -60f, 24f, -10f)
            bend(0f, -2f, -24f, -10f)
            close()
        }, ink)
        for (side in both) {
            circle(side * 10f, -86f, 3.6f, ground)
        }
        paint(start(-8f, -80f) {
            to(8f, -80f)
            bend(4f, -69f, 0f, -67f)
            bend(-4f, -69f, -8f, -80f)
            close()
        }, shade(0.5f))
        limb(start(-34f, -78f) { bend(-52f, -96f, -50f, -112f + sin(open * 20f) * 8f) }, shade(0.2f), 11f, 3f)
        limb(start(34f, -76f) { bend(50f, -58f, 46f, -42f) }, shade(0.2f), 11f, 3f)
        part(round(28f, -36f, 68f, -6f, 5f), shade(0.5f), 3f)
        trace(round(40f, -43f, 56f, -33f, 4f), shade(0.5f), 3.5f)
        line(30f, -21f, 66f, -21f, ground, 2.4f)
    }

    /** Small strokes all around the screen: it comes from behind it. */
    private fun edges() {
        val long = 10f + 8f * abs(sin(call * 9f))
        val seen = faded(ink, call)
        for (step in 1 until 10) {
            val x = -right + right * 2f * f(step) / 10f
            line(x, top + 8f, x, top + 8f + long, seen, 4f)
            line(x, low - 8f, x, low - 8f - long, seen, 4f)
        }
        for (step in 1 until 5) {
            val y = top + (low - top) * f(step) / 5f
            line(-right + 8f, y, -right + 8f + long, y, seen, 4f)
            line(right - 8f, y, right - 8f - long, y, seen, 4f)
        }
    }
}
