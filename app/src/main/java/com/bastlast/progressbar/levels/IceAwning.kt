package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * Ice creams melt in the sun: the bar of [HiddenBar] is the front of the awning that should be over them, and is rolled
 * up above the screen.
 */
internal class IceAwning(scene: Scene) : Chalk(scene) {
    /** Where the front of the awning is; above the screen, only its fringe is seen. */
    var edge = -200f

    /** From 1 to 0 once the place of the bar was pulled instead of the awning. */
    var tug = 0f

    /** From 0 to 1, how hard the wind blows; less than that, it is about to. */
    var wind = 0f
    private var melt = 0f
    private var drips = floats(3, 0f)
    private var gust = 0f

    private val stall: Float get() = low - 56f
    private val shadow: Float get() = within((edge - top) / max(1f, -top), 0f, 1f)

    override fun live(seconds: Float) {
        tug = max(0f, tug - seconds * 1.2f)
        gust += seconds * (0.3f + wind * 2.6f)
        melt = within(melt + seconds * pick(shadow > 0.7f, -0.9f, 0.05f), 0f, 1f)
        for (cone in 0 until 3) {
            drips[cone] = mod(drips[cone] + seconds * pick(shadow > 0.7f || calm, 0f, 0.55f + f(cone) * 0.13f), 1f)
        }
    }

    override fun picture() {
        sun()
        stallPosts()
        for (cone in 0 until 3) {
            iceCream((f(cone) - 1f) * 118f, cone)
        }
        counter()
        blowing()
        awning()
    }

    /** Right above them, without mercy. */
    private fun sun() {
        val x = reach * 0.66f
        val y = top + 62f
        if (shadow > 0.9f) {
            return
        }
        for (beam in 0 until 3) {
            val to = (f(beam) - 1f) * 118f
            paint(start(x - 14f, y + 20f) {
                to(to - 46f, stall)
                to(to + 46f, stall)
                to(x + 14f, y + 20f)
                close()
            }, faded(fill, 0.07f + wave(0.3f, f(beam)) * 0.015f))
        }
        circle(x, y, 30f, fill)
        for (ray in 0 until 12) {
            at(x, y, f(ray) * 30f + pick(calm, 0f, time * 14f)) { line(0f, -40f, 0f, -52f - wave(0.8f, f(ray)) * 3f, fill, 5f) }
        }
    }

    /** What the awning comes down along, to the place of the bar. */
    private fun stallPosts() {
        for (side in both) {
            line(side * (reach + 8f), 2f, side * (reach + 8f), low, shade(0.4f), 7f)
        }
        if (edge > -6f) {
            return
        }
        val sway = sin(tug * 26f) * tug * 7f
        for (dash in 0 until 26) {
            val x = -reach + 8f + f(dash) * (reach * 2f - 16f) / 25f
            val y = sway * sin(f(dash) * 0.7f)
            line(x - 5f, -8f + y, x + 5f, -8f + y, shade(0.5f), 2.4f)
            line(x - 5f, 8f + y, x + 5f, 8f + y, shade(0.5f), 2.4f)
        }
        for (side in both) {
            for (dash in 0 until 12) {
                val y = -14f - f(dash) * 15f
                if (y > max(top, edge + 20f)) {
                    line(side * (reach + 8f), y, side * (reach + 8f), y - 7f, shade(0.34f), 3f)
                }
            }
        }
    }

    private fun counter() {
        box(-reach - 22f, stall, reach + 22f, stall + 13f, 5f, shade(0.62f))
        val wide = (reach * 2f + 24f) / 14f
        for (stripe in 0 until 14) {
            box(-reach - 12f + f(stripe) * wide, stall + 13f, -reach - 12f + f(stripe + 1) * wide, low + 4f, 0f, tint(stripe % 2 == 0, shade(0.3f), shade(0.18f)))
        }
    }

    /** One scoop, two, then one: they sink into their cones, and drip on the counter. */
    private fun iceCream(x: Float, which: Int) {
        val soft = ease(melt)
        val base = stall - 54f
        val colour = tint(which == 1, fill, tint(which == 0, ink, shade(0.74f)))
        if (melt > 0.05f) {
            oval(x, stall, 14f + 30f * soft, 4f + 3f * soft, colour)
        }
        // The stand, then the cone in it
        line(x - 30f, stall - 22f, x + 30f, stall - 22f, shade(0.45f), 5f)
        line(x - 27f, stall - 22f, x - 27f, stall, shade(0.45f), 5f)
        line(x + 27f, stall - 22f, x + 27f, stall, shade(0.45f), 5f)
        part(start(x - 21f, base) {
            to(x + 21f, base)
            to(x, stall - 4f)
            close()
        }, shade(0.5f), 3f)
        for (cross in 0 until 2) {
            line(x - 13f + f(cross) * 12f, base + 3f, x + 1f + f(cross) * 5f, base + 30f - f(cross) * 10f, shade(0.3f), 2.4f)
            line(x + 13f - f(cross) * 12f, base + 3f, x - 1f - f(cross) * 5f, base + 30f - f(cross) * 10f, shade(0.3f), 2.4f)
        }
        val scoops = pick(which == 1, 2f, 1f)
        for (scoop in 0 until whole(scoops)) {
            val y = base - 11f - f(scoop) * 24f + soft * (6f + f(scoop) * 10f)
            part(disc(x + soft * f(scoop) * 5f, y, 23f - f(scoop) * 4f + soft * 5f, 21f - f(scoop) * 3f - soft * 7f), colour, 3f)
            arc(x - 2f, y, 14f - f(scoop) * 2f, 190f, 60f, tint(which == 1, onFill, ground), 2.6f)
        }
        for (run in 0 until 3) {
            val long = (7f + f(run * 7 % 5) * 3f) * (0.5f + soft * 1.6f)
            line(x - 15f + f(run) * 15f, base - 2f, x - 15f + f(run) * 15f, base + long, colour, 8f)
        }
        val way = drips[which]
        if (way > 0.3f && shadow < 0.7f) {
            circle(x + 15f, base + 8f + (stall - base - 8f) * way * way, 4.4f, colour)
        }
    }

    /** What blows is seen before it blows hard. */
    private fun blowing() {
        if (wind < 0.02f) {
            return
        }
        for (streak in 0 until 7) {
            val x = mod(gust * 330f + f(streak) * 167f, right * 2f + 200f) - right - 100f
            val y = top + 40f + f(streak * 53 % 100) / 100f * (stall - top - 70f)
            trace(start(x - 70f, y) { curve(x - 30f, y - 9f, x + 10f, y + 9f, x + 50f, y) }, faded(ink, 0.3f + 0.5f * wind), 3.4f)
        }
    }

    /** Striped, with its fringe below the bar: that is all one sees of it while it is up. */
    private fun awning() {
        val stripes = 12
        val wide = (reach * 2f + 28f) / f(stripes)
        val flaps = 2.4f + wind * 11f
        val peep = pick(edge < top, top - 4f + 3f * wave(0.5f), edge)
        for (stripe in 0 until stripes) {
            val x = -reach - 14f + f(stripe) * wide
            val colour = tint(stripe % 2 == 0, fill, shade(0.34f))
            if (edge > top) {
                box(x, top - 4f, x + wide, edge, 0f, colour)
            }
            val hem = peep + 20f + sin(time * (3f + wind * 16f) + f(stripe) * 0.9f) * pick(calm, 0f, flaps)
            part(start(x, peep - 2f) {
                to(x + wide, peep - 2f)
                to(x + wide, hem - 6f)
                curve(x + wide, hem + 9f, x, hem + 9f, x, hem - 6f)
                close()
            }, colour, 1.5f)
        }
        if (edge > top) {
            box(-reach - 14f, edge - 11f, reach + 14f, edge + 11f, 11f, ground)
        }
    }
}
