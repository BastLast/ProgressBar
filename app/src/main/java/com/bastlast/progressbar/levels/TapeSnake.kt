package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * The tape of [TapeMeasure] is the bar, and what it measures a snake, exactly as long. It holds still as well as it can,
 * and recoils each time the tape slaps back.
 */
internal class TapeSnake(scene: Scene) : Chalk(scene) {
    /** How much of the tape is out, from 0 to 1, how far its button is pushed, and whether the snake is measured. */
    var out = 0f
    var pushed = 0f
    var isDone = false

    /** In the hard version, where the tape has to be stopped, and how many of these are done. */
    var marks = floats(0, 0f)
    var stopped = 0
    private var clack = 0f
    private var recoil = 0f
    private var done = 0f

    /** Where the tape comes out of its case. */
    val mouth: Float get() = -reach + 100f

    fun slap(hard: Float) {
        clack = hard
        recoil = hard
    }

    override fun live(seconds: Float) {
        clack = max(0f, clack - seconds * 2f)
        recoil = near(recoil, 0f, 2.4f, seconds)
        done = pick(isDone, min(1f, done + seconds * 4f), 0f)
    }

    override fun picture() {
        measured()
        snake()
        ribbon()
        at(-reach - abs(sin(clack * 5f * pi)) * clack * 9f, 0f) { housing() }
    }

    /** From its nose and its tail up to the tape. */
    private fun measured() {
        for (dash in 0 until 7) {
            val y = -30f + f(dash) * 17f
            line(reach, y, reach, y + 7f, shade(0.5f), 3.5f)
        }
        for (dash in 0 until 4) {
            val y = 50f + f(dash) * 15f
            line(mouth + 4f, y, mouth + 4f, y + 6f, shade(0.3f), 3f)
        }
        for (mark in marks.indices) {
            val x = mouth + marks[mark] * (reach - mouth)
            val isNext = mark == stopped
            val lit = tint(isNext, ink, shade(0.35f))
            val beat = pick(isNext, max(0f, wave(1.2f)) * 4f, 0f)
            part(start(x - 9f - beat, -40f - beat * 2f) {
                to(x + 9f + beat, -40f - beat * 2f)
                to(x, -22f)
                close()
            }, tint(mark < stopped, fill, lit), 3f)
        }
    }

    private fun backY(along: Float): Float = 122f + sin(along * 15f + wave(0.3f) * 0.5f) * (7f + recoil * 26f) * (1f - along * 0.7f)
    private fun backX(along: Float): Float = mouth + 4f + along * (reach - mouth - 30f) * (1f - recoil * 0.16f)

    private fun snake() {
        val skin = shade(0.56f)
        // Its back is a wave, thinner towards its tail
        for (layer in 0 until 2) {
            for (step in 0 until 44) {
                val along = f(step) / 44f
                val next = f(step + 1) / 44f
                val thick = 8f + 26f * min(1f, along * 2.6f)
                line(backX(along), backY(along), backX(next), backY(next), tint(layer == 0, ground, skin), thick + pick(layer == 0, 8f, 0f))
            }
        }
        for (ring in 0 until 13) {
            val along = 0.14f + f(ring) * 0.063f
            val half = (4f + 13f * min(1f, along * 2.6f)) * 0.9f
            line(backX(along), backY(along) - half, backX(along + 0.008f), backY(along) + half, fill, 7f)
        }
        at(backX(1f), backY(1f) - done * 10f, done * -10f, 1.25f, 1.25f) { face(skin) }
    }

    private fun face(skin: Ink) {
        // It sticks its tongue out now and then, and for good once it is measured
        val lick = pick(isDone, 1f, max(0f, sin(time * 2.3f) - 0.7f) * 3.3f) * pick(recoil > 0.2f, 0f, 1f)
        if (lick > 0.02f) {
            val tip = 30f + 14f * lick
            trace(start(24f, 4f) { to(tip, 5f) }, fill, 3f)
            trace(start(tip + 6f * lick, 0f) {
                to(tip, 5f)
                to(tip + 6f * lick, 10f)
            }, fill, 3f)
        }
        part(start(-16f, -17f) {
            curve(4f, -24f, 28f, -16f, 30f, 2f)
            curve(28f, 17f, 2f, 20f, -16f, 17f)
            close()
        }, skin, 0f)
        arc(14f, 1f, 11f, 20f, 70f, ground, 2.6f)
        circle(25f, -3f, 1.8f, ground)
        // Its eyes follow the hook, and nearly leave their sockets when it slaps
        val hook = within(out * 2f - 1f, -1f, 1f)
        for (eye in 0 until 2) {
            val x = -4f + f(eye) * 15f
            val size = 8f + recoil * 4f
            circle(x, -17f - recoil * 3f, size + 2.5f, ground)
            circle(x, -17f - recoil * 3f, size, ink)
            if (isDone) {
                arc(x, -14f, 5f, 200f, 140f, ground, 3f)
            } else {
                circle(x + hook * 2.6f, -19f - recoil * 3f, 3.6f - recoil, ground)
            }
        }
    }

    private fun ribbon() {
        val peek = pick(out == 0f, max(0f, sin(time * 2.5f)) * 14f, 0f)
        val end = mouth + out * (reach - mouth) + peek
        box(mouth - 20f, -15f, end, 15f, 0f, fill)
        var tick = 1
        while (mouth + f(tick) * 18f < end) {
            // It is printed from the hook, and comes out with it
            val x = end - f(tick) * 18f
            line(x, 13f, x, pick(tick % 5 == 0, -4f, 5f), onFill, 2.5f)
            tick += 1
        }
        part(round(end - 3f, -17f, end + 6f, 26f, 3f), ink, 3f)
    }

    private fun housing() {
        // The button jumps with the clack, for the eye to find it
        val button = -80f + 15f * pushed - sin(clack * pi) * 9f
        box(24f, button, 72f, -50f, 9f, fill)
        for (ridge in 0 until 3) {
            line(38f + f(ridge) * 10f, button + 6f, 38f + f(ridge) * 10f, button + 11f, onFill, 3f)
        }
        part(round(3f, -58f, 100f, 42f, 26f), ink, 5f)
        box(8f, -53f, 95f, 37f, 21f, shade(0.3f))
        circle(50f, -8f, 28f, ground)
        // The spring turns with the tape
        for (turn in 0 until 3) {
            arc(50f, -8f, 18f, out * 1_200f + f(turn) * 120f, 70f, fill, 5f)
        }
        circle(50f, -8f, 5f, ink)
    }
}
