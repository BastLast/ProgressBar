package com.bastlast.progressbar.levels

import android.graphics.Path
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * What the bubble wrap of [BubbleWrap] was wrapped around: a dog as long as a bar. Each burst bubble opens a window on
 * it; once it is free it stands up, and points its nose at the bubble that is left.
 */
internal class SausageDog(scene: Scene) : Chalk(scene) {
    /** How much air is in each bubble, from 1 to 0, and what is left of its last jolt. */
    var air = floats(19, 1f)
    var jolts = floats(19, 0f)

    /** Where the last finger landed, for it to look at. */
    var finger = 0f
    var isFree = false
    var isHappy = false

    /** Seconds since it is free, and since it was given its last bubble. */
    private var free = 0f
    private var happy = 0f
    private var fright = 0f
    private var shown = 0f

    fun placeX(index: Int): Float = pick(index < 10, (f(index) - 4.5f) * PITCH, (f(index) - 14f) * PITCH)
    fun placeY(index: Int): Float = pick(index < 10, FIRST_ROW, SECOND_ROW)

    fun burst(index: Int) {
        air[index] = 0f
        jolts[index] = 1f
        fright = 1f
        for (drop in 0 until 7) {
            val turn = f(drop) * 0.9f + f(index)
            bit(placeX(index), placeY(index), sin(turn + pi / 2) * 130f, sin(turn) * 130f, 0.3f, 3f)
        }
    }

    override fun live(seconds: Float) {
        for (index in 0 until 19) {
            jolts[index] = max(0f, jolts[index] - seconds * 4f)
        }
        fright = near(fright, 0f, 5f, seconds)
        var flat = 0f
        for (index in 0 until 19) {
            flat += 1f - air[index]
        }
        shown = near(shown, flat / 19f, 6f, seconds)
        free = pick(isFree, free + seconds, 0f)
        happy = pick(isHappy, happy + seconds, 0f)
    }

    override fun picture() {
        val fallen = within(free / 0.7f, 0f, 1f)
        box(-250f - ease(free * 2f) * 20f, 160f, 290f, 167f, 4f, shade(0.14f))
        dog()
        if (fallen < 1f) {
            at(0f, fallen * fallen * 150f, fallen * 6f) { wrap(1f - fallen) }
        }
        for (drop in bits) {
            circle(drop.x, drop.y, drop.size * (1f - drop.gone), ink)
        }
    }

    private fun wrap(seen: Float) {
        val left = -SHEET
        val above = FIRST_ROW - 37f
        val below = SECOND_ROW + 37f
        val holes = mutableListOf<Path>()
        for (index in 0 until 19) {
            if (air[index] < 0.5f) {
                holes.add(disc(placeX(index), placeY(index), 27f, 27f))
            }
        }
        around(left, above, SHEET, below, holes) {
            box(left, above, SHEET, below, 16f, faded(ground, 0.66f * seen))
            box(left, above, SHEET, below, 16f, faded(ink, 0.13f * seen))
        }
        trace(round(left, above, SHEET, below, 16f), faded(ink, 0.3f * seen), 2f)
        for (index in 0 until 19) {
            bubble(placeX(index), placeY(index), air[index], jolts[index], seen)
        }
    }

    private fun bubble(x: Float, y: Float, full: Float, jolt: Float, seen: Float) {
        if (full < 0.98f) {
            // What is left of the plastic
            ring(x, y, 26f, faded(ink, 0.34f * seen), 2f)
            arc(x, y, 21f, 20f, 60f, faded(ink, 0.3f * seen), 2f)
            arc(x, y, 20f, 190f, 40f, faded(ink, 0.3f * seen), 2f)
        }
        if (jolt > 0f && full < 0.5f) {
            ring(x, y, 28f * (1.5f - jolt * 0.5f), faded(ink, jolt * seen), 3f)
        }
        if (full < 0.05f) {
            return
        }
        // Taut, and ready to burst
        val size = 28f * full * (1f + sin(jolt * 9f) * jolt * 0.08f + wave(0.4f, x / 90f + y) * 0.015f)
        circle(x, y, size, faded(ground, 0.5f * seen))
        circle(x, y, size, faded(fill, 0.34f * seen))
        ring(x, y, size, faded(fill, seen), 3f)
        arc(x, y, size * 0.68f, 30f, 70f, faded(fill, 0.7f * seen), 3.4f)
        // A light goes over them all
        val glint = 0.55f + 0.45f * wave(0.35f, -x / 110f)
        arc(x, y, size * 0.64f, 188f, 62f, faded(ink, (0.35f + 0.65f * glint) * seen), 4.6f)
        circle(x - size * 0.02f, y - size * 0.64f, 2.3f, faded(ink, (0.35f + 0.65f * glint) * seen))
    }

    private fun dog() {
        val coat = shade(0.68f)
        val dark = shade(0.42f)
        val up = ease((free - 0.25f) * 3f)
        // It shakes itself once free, then barks at the number now and then
        val shakes = pick(free > 0.3f && free < 0.9f, sin(free * 60f) * 3f, 0f)
        val bark = pick(free > 1.2f && !isHappy, max(0f, sin(free * 3f) - 0.8f) * 5f, 0f)
        val leap = pick(isHappy, abs(sin(happy * 9f)) * 26f, bark * 7f)
        val rise = up * 20f + leap
        at(shakes, -rise, shakes * 0.25f) {
            val wag = sin(time * (5f + 13f * shown)) * (2f + 13f * shown)
            limb(start(-240f, 96f) { bend(-286f, 92f, -304f + wag * 0.3f, 54f + wag) }, coat, 11f)
            for (leg in listOf(-222f, 134f)) {
                limb(start(leg + 26f, 120f) { to(leg + 28f, 158f + up * 20f) }, dark, 15f)
                limb(start(leg, 120f) { to(leg - 2f, 158f + up * 20f) }, coat, 16f)
                oval(leg + 3f, 160f + up * 20f, 12f, 6f, coat)
            }
            part(start(-252f, 98f) {
                curve(-252f, 70f, -222f, 76f, -190f, 76f)
                bend(-20f, 70f + wave(0.35f) * 2f, 150f, 74f)
                curve(192f, 72f, 210f, 92f, 202f, 114f)
                curve(196f, 136f, 168f, 138f, 140f, 136f)
                bend(-30f, 140f, -210f, 136f)
                curve(-244f, 136f, -254f, 118f, -252f, 98f)
                close()
            }, coat)
            // The saddle of its back
            paint(start(-200f, 76f) {
                bend(-20f, 70f + wave(0.35f) * 2f, 132f, 74f)
                bend(110f, 102f, 20f, 98f)
                bend(-150f, 104f, -200f, 76f)
                close()
            }, dark)
            limb(start(176f, 100f) { bend(200f, 96f, 226f, 88f - up * 26f) }, coat, 34f, 0f)
            line(190f, 78f - up * 6f, 206f, 116f - up * 8f, ground, 15f)
            line(190f, 78f - up * 6f, 206f, 116f - up * 8f, fill, 9f)
            circle(206f, 124f - up * 8f, 6f, fill)
            // Free, its nose goes to the number
            val faces = pick(free > 0.9f, -1f, 1f)
            val squeezed = within(abs(free - 0.9f) * 8f, 0.25f, 1f)
            val lifted = pick(free > 0.9f, 30f + bark * 6f, up * -8f - fright * 5f)
            at(226f, 88f - up * 30f, lifted, faces * squeezed) { head(coat, dark) }
            if (bark > 0.2f) {
                for (ring in 0 until 3) {
                    arc(150f, 26f, 14f + f(ring) * 9f, 190f, 60f, faded(ink, bark * (1f - f(ring) * 0.25f)), 3.5f)
                }
            }
        }
    }

    /** It looks to the right, from its neck. */
    private fun head(coat: Ink, dark: Ink) {
        part(start(2f, -24f) {
            curve(34f, -26f, 40f, -12f, 74f, -6f)
            curve(92f, -2f, 92f, 18f, 76f, 20f)
            curve(46f, 26f, 16f, 30f, 0f, 22f)
            curve(-20f, 14f, -20f, -22f, 2f, -24f)
            close()
        }, coat)
        trace(start(80f, 12f) { bend(58f, 18f, 44f, 12f) }, ground, 2.6f)
        circle(84f, 1f, 7.5f, ground)
        circle(82f, -2f, 2f, ink)
        // Its eye follows the finger
        val look = within((finger - 226f) / 90f, -1f, 1f) * 2f
        val isShut = mod(time, 3.7f) < 0.13f || isHappy
        if (isShut) {
            arc(30f, -6f, 6f, 200f, 140f, ground, 3f)
        } else {
            circle(30f, -7f, 6.5f + fright * 1.5f, ink)
            circle(30f + look, -7f, 3.6f, ground)
        }
        at(0f, -12f, fright * 24f + wave(0.3f) * 4f) {
            part(start(8f, -10f) {
                curve(-16f, -12f, -28f, 18f, -20f, 42f)
                curve(-10f, 58f, 8f, 46f, 10f, 26f)
                curve(12f, 10f, 18f, 2f, 8f, -10f)
                close()
            }, dark, 3f)
        }
    }

    companion object {
        const val PITCH = 66f
        const val FIRST_ROW = 72f
        const val SECOND_ROW = 138f
        const val SHEET = 340f
    }
}
