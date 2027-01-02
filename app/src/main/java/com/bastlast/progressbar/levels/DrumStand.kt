package com.bastlast.progressbar.levels

import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar of [Rhythm] is the front of a stand where a crowd waits for its rhythm: once on the cymbal, twice on the drum.
 * The longer it holds, the more of them are up.
 */
internal class DrumStand(scene: Scene) : Chalk(scene) {
    /** How much of the stand is up, from 0 to 1. */
    var full = 0f

    /** Where the instruments are, and how many strokes each wants. */
    var places: List<Float> = listOf(-80f, 80f)
    var strokes = listOf(2, 1)
    var axis = 105f
    private var hits = floats(3, 0f)
    private var beat = 0f
    private var hush = 0f
    private var ups = floats(13, 0f)

    /** In the hard version, from 0 to 1, how long they have waited for the next stroke. */
    var doubt = 0f

    fun hit(which: Int) {
        hits[which] = 1f
        beat = 1f
        // The one of three strokes is small, so higher
        noise(if (strokes[which] == 1) Sound.CYMBAL else Sound.DRUM, semitones = if (strokes[which] == 3) 7 else 0)
    }

    /** Out of rhythm: nobody moves any more. */
    fun miss() {
        hush = 1f
        beat = 0f
    }

    override fun live(seconds: Float) {
        for (one in 0 until 3) {
            hits[one] = max(0f, hits[one] - seconds * 3.4f)
        }
        beat = max(0f, beat - seconds * 3.6f)
        hush = max(0f, hush - seconds * 0.8f)
        for (fan in 0 until 13) {
            val isUp = f(fan) < full * 13f - 0.2f
            ups[fan] = near(ups[fan], pick(isUp, 1f - doubt * 0.7f, 0f), 12f, seconds)
        }
    }

    override fun picture() {
        // The bar hides the rest of them
        clip(round(-right, top, right, 0f, 0f)) {
            for (fan in 0 until 13) {
                supporter(fan)
            }
        }
        line(-reach - 10f, 19f, reach + 10f, 19f, shade(0.2f), 5f)
        for (post in 0 until 9) {
            val x = -reach + f(post) * reach / 4f
            line(x, 20f, x, 34f, shade(0.2f), 5f)
        }
        for (which in 0 until places.size) {
            if (strokes[which] == 2) {
                drum(places[which], hits[which])
            } else if (strokes[which] == 1) {
                cymbal(places[which], hits[which])
            } else {
                snare(places[which], hits[which])
            }
        }
    }

    private fun supporter(fan: Int) {
        val x = (f(fan) - 6f) * reach / 6.4f
        val up = ups[fan]
        // Lower under the number
        val room = pick(abs(x) < 74f, 0.3f, 1f)
        val jump = (beat * beat * 15f * up + abs(wave(0.35f, f(fan) * 1.7f)) * 2f) * room
        val y = -20f - 9f * up * room - jump + hush * 5f + f(fan % 3) * 3f * room
        val skin = tint(up > 0.5f, ink, shade(0.36f))
        val coat = tint(up > 0.5f, fill, shade(0.24f))
        if (up > 0.05f && room > 0.5f) {
            for (side in both) {
                limb(start(x + side * 11f, y + 14f) { bend(x + side * 20f, y + 4f, x + side * (17f - beat * 7f), y - 15f * up - jump * 0.4f) }, coat, 7f, 2f)
                circle(x + side * (17f - beat * 7f), y - 17f * up - jump * 0.4f, 4.4f, skin)
            }
        }
        part(round(x - 14f, y + 8f, x + 14f, y + 46f, 9f), coat, 2f)
        circle(x, y, 12.5f, ground)
        circle(x, y, 10f, skin)
        if (fan % 4 == 1) {
            // One in four wears a cap
            paint(start(x - 11f, y - 2f) {
                bend(x - 10f, y - 13f, x, y - 13f)
                bend(x + 10f, y - 13f, x + 11f, y - 2f)
                close()
            }, coat)
        }
        for (eye in both) {
            circle(x + eye * 3.6f, y + 1f, 1.5f, ground)
        }
        if (up > 0.5f) {
            oval(x, y + 5f, 3f, 1f + beat * 2.6f, ground)
        }
    }

    /** What its button says stands out on its skin. */
    private fun drum(x: Float, hit: Float) {
        for (side in both) {
            limb(start(x + side * 40f, axis + 34f) { to(x + side * 60f, axis + 70f) }, shade(0.4f), 7f, 0f)
        }
        circle(x, axis, 65f, shade(0.34f))
        for (rod in 0 until 8) {
            at(x, axis, f(rod) * 45f + 22.5f) { box(-4f, -69f, 4f, -54f, 3f, shade(0.7f)) }
        }
        circle(x, axis, 54f, ground)
        circle(x, axis, 51f - hit * 3f, fill)
        ring(x, axis, 43f - sin(hit * 20f) * hit * 5f, faded(onFill, 0.25f), 3f)
        marks(x, axis, 2)
        mallet(x + 46f, axis - 44f, hit, 1f)
    }

    /** Small and bright beside the drum, and seen from its side. */
    private fun cymbal(x: Float, hit: Float) {
        limb(start(x, axis) { to(x, axis + 78f) }, shade(0.4f), 7f, 0f)
        limb(start(x - 26f, axis + 82f) { to(x, axis + 62f); to(x + 26f, axis + 82f) }, shade(0.4f), 7f, 0f)
        at(x, axis, -13f + sin(hit * 30f) * hit * 15f) {
            oval(0f, 5f, 53f, 19f, shade(0.55f))
            oval(0f, 0f, 53f, 19f, ink)
            trace(disc(0f, 0f, 42f, 13.5f), shade(0.7f), 2.2f)
            oval(0f, -11f, 15f, 9f, ink)
            line(-9f, 4f, 9f, 4f, ground, 7f)
        }
        if (hit > 0.3f) {
            for (ray in 0 until 5) {
                at(x, axis - 12f, f(ray - 2) * 32f) { line(0f, -34f - (1f - hit) * 20f, 0f, -44f - (1f - hit) * 20f, ink, 4f) }
            }
        }
        mallet(x + 42f, axis - 30f, hit, 1f)
    }

    /** Three strokes, for the hard version: a small drum with its snares. */
    private fun snare(x: Float, hit: Float) {
        part(round(x - 56f, axis - 30f, x + 56f, axis + 40f, 12f), fill, 0f)
        box(x - 60f, axis - 38f, x + 60f, axis - 24f - hit * 2f, 7f, ink)
        box(x - 60f, axis + 32f, x + 60f, axis + 46f, 7f, shade(0.6f))
        marks(x, axis + 4f, 3)
        for (side in both) {
            line(x + side * 34f, axis + 48f, x + side * 46f, axis + 76f, shade(0.4f), 7f)
        }
        mallet(x + 46f, axis - 52f, hit, 1f)
    }

    private fun marks(x: Float, y: Float, count: Int) {
        val apart = pick(count == 3, 27f, 32f)
        for (mark in 0 until count) {
            val middle = x + (f(mark) - f(count - 1) / 2f) * apart
            line(middle - 7f, y, middle + 7f, y, onFill, 7f)
        }
    }

    /** At rest against it, and down at each stroke. */
    private fun mallet(x: Float, y: Float, hit: Float, side: Float) {
        at(x, y, side * (18f - sin(hit * pi) * 46f)) {
            limb(start(0f, 0f) { to(36f, -28f) }, shade(0.75f), 6f, 2f)
            circle(-3f, 3f, 11f, ground)
            circle(-3f, 3f, 8.5f, ink)
        }
    }
}
