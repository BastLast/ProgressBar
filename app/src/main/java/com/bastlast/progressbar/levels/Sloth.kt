package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar of [Lullaby] is a hammock, and who lies in it a sloth that cannot sleep. A lantern swings at the right pace,
 * and goes out once it is asleep.
 */
internal class Sloth(scene: Scene) : Chalk(scene) {
    /** How deep it sleeps and how full its hammock is, from 0 to 1. */
    var sleep = 0f

    /** How far the phone leans, from -1 to 1, and whether it was just shaken. */
    var lean = 0f
    var isStartled = false
    var isDone = false

    private var swing = 0f
    private var open = 0.5f
    private var startled = 0f
    private var shown = 0f
    private var nextZ = 1f
    private var dark = 0f

    override fun live(seconds: Float) {
        swing = near(swing, lean, 7f, seconds)
        startled = near(startled, pick(isStartled, 1f, 0f), pick(isStartled, 22f, 5f), seconds)
        open = near(open, pick(isStartled, 1f, 0.55f * (1f - sleep)), pick(isStartled, 20f, 4f), seconds)
        shown = near(shown, sleep, 8f, seconds)
        dark = near(dark, pick(isDone, 1f, 0f), 9f, seconds)
        nextZ -= seconds
        if (nextZ < 0f && sleep > 0.3f && !isStartled) {
            nextZ = 1.1f - 0.5f * sleep
            bit(clothX(0f) - 84f, clothY(0f) - 84f, 16f, -34f, 2f, 7f + 8f * sleep)
        }
    }

    private fun clothX(along: Float): Float = along * (reach - 6f) + (swing * 62f + wave(0.37f) * 5f) * (1f - along * along)
    private fun clothY(along: Float): Float = -2f + 116f * (1f - along * along) - abs(swing) * 10f * (1f - along * along) - startled * 8f

    override fun picture() {
        trees()
        lantern()
        val tilt = swing * -9f + wave(0.37f) * -1f
        cloth(-15f, shade(0.2f), 30f, 1f)
        at(clothX(0f), clothY(0f) - 6f - startled * 14f, tilt) { body() }
        // Its near side, which fills along with its sleep
        cloth(0f, ground, 40f, 1f)
        cloth(0f, track, 30f, 1f)
        if (shown > 0.005f) {
            cloth(0f, fill, 30f, shown)
        }
        for (knot in 0 until 9) {
            val along = -0.8f + f(knot) * 0.2f
            line(clothX(along), clothY(along) - 7f, clothX(along), clothY(along) + 7f, faded(ground, 0.45f), 2.4f)
        }
        at(clothX(0f), clothY(0f) - 6f - startled * 14f, tilt) { arm() }
        for (z in bits) {
            letter(z.x + wave(0.5f, z.y / 20f) * 6f, z.y, z.size * (0.6f + z.gone * 0.6f), faded(ink, 1.6f * (1f - z.gone)))
        }
    }

    /** From its left end, so far along. */
    private fun cloth(lower: Float, colour: Ink, width: Float, far: Float) {
        trace(start(clothX(-1f), clothY(-1f) + lower) {
            for (step in 1 until 33) {
                val along = -1f + 2f * far * f(step) / 32f
                to(clothX(along), clothY(along) + lower * (1f - along * along))
            }
        }, colour, width)
    }

    private fun trees() {
        for (side in both) {
            val x = side * (reach + 16f)
            val bark = shade(0.2f)
            paint(start(x - 13f, top - 4f) {
                bend(x - 7f, 20f, x - 18f, low + 4f)
                to(x + 18f, low + 4f)
                bend(x + 7f, 20f, x + 13f, top - 4f)
                close()
            }, bark)
            for (mark in 0 until 4) {
                val y = top + 40f + f(mark) * 74f
                line(x - 7f, y, x + 4f, y + 4f, shade(0.34f), 3f)
            }
            line(x - side * 12f, -2f, x + side * 12f, -6f, shade(0.5f), 7f)
            for (leaf in 0 until 4) {
                at(x - side * 8f, top + 4f + f(leaf) * 9f, side * (-62f - f(leaf) * 30f) + wave(0.2f, f(leaf)) * 3f, side, 1f) {
                    paint(start(0f, 0f) {
                        bend(-34f, -16f, -76f, 2f)
                        bend(-36f, 16f, 0f, 0f)
                        close()
                    }, shade(0.16f + 0.05f * f(leaf % 2)))
                }
            }
        }
    }

    /** It gives the pace. */
    private fun lantern() {
        val x = -reach * 0.62f
        at(x, top - 4f, sin(time * 2f * pi / 2.7f) * 13f) {
            val long = -top - 70f
            line(0f, 0f, 0f, long, shade(0.4f), 2.4f)
            circle(0f, long + 24f, 46f, faded(fill, 0.13f * (1f - dark)))
            circle(0f, long + 24f, 30f, faded(fill, 0.16f * (1f - dark)))
            box(-9f, long - 2f, 9f, long + 5f, 2f, shade(0.5f))
            part(round(-14f, long + 5f, 14f, long + 42f, 8f), tint(isDone, shade(0.25f), shade(0.34f)))
            oval(0f, long + 25f, 7f - dark * 7f, 12f - dark * 12f + wave(2f), fill)
            box(-10f, long + 41f, 10f, long + 47f, 2f, shade(0.5f))
        }
    }

    private fun body() {
        val fur = shade(0.5f)
        val light = shade(0.84f)
        oval(-84f, -20f, 50f, 20f, fill)
        // The leg that sticks out, then its belly
        limb(start(66f, -20f) { bend(98f, -34f, 112f, -66f - startled * 16f) }, fur, 21f)
        claws(112f, -72f - startled * 16f, 190f)
        val breath = wave(0.28f - 0.1f * sleep) * 2.5f
        part(start(-62f, 0f) {
            curve(-66f, -58f - breath, -10f, -72f - breath, 30f, -62f - breath)
            curve(72f, -54f, 92f, -20f, 84f, 6f)
            close()
        }, fur)
        paint(start(-34f, -44f) {
            curve(-20f, -66f - breath, 34f, -66f - breath, 56f, -36f)
            curve(30f, -18f, -14f, -18f, -34f, -44f)
            close()
        }, shade(0.64f))
        at(-82f, -46f + wave(0.28f), -14f + 6f * sleep - startled * 10f) { face(fur, light) }
    }

    private fun face(fur: Ink, light: Ink) {
        for (lock in 0 until 3) {
            limb(start(-4f + f(lock) * 7f, -26f) { bend(-6f + f(lock) * 9f, -38f - startled * 8f, -12f + f(lock) * 13f, -41f - startled * 12f) }, fur, 6f, 0f)
        }
        part(disc(0f, 0f, 37f, 32f), fur)
        oval(0f, 3f, 29f, 24f, light)
        for (side in both) {
            at(side * 14f, 0f, side * 24f) {
                oval(side * 5f, 0f, 15f, 8.5f, shade(0.3f))
            }
            eye(side * 13f)
        }
        oval(0f, 8f, 6f, 4.4f, ground)
        if (startled > 0.5f) {
            oval(0f, 19f, 5f, 5f, ground)
        } else {
            arc(0f, 6f, 13f, 40f, 100f, ground, 2.6f)
        }
    }

    private fun eye(x: Float) {
        if (open < 0.1f) {
            arc(x, -4f, 6.5f, 25f, 130f, ink, 3f)
            return
        }
        circle(x, -1f, 7.5f + startled * 2f, ink)
        circle(x + 1f, 0f, 3.6f - startled, ground)
        // Its lid, as heavy as it is sleepy
        if (open < 0.92f) {
            val lid = -9.5f + 17f * (1f - open)
            clip(round(x - 10f, -11f, x + 10f, lid, 0f)) { circle(x, -1f, 8.5f, shade(0.3f)) }
            line(x - 7f, lid, x + 7f, lid, shade(0.16f), 2.4f)
        }
    }

    /** It hangs out of the hammock, and up in the air when it is woken. */
    private fun arm() {
        val fur = shade(0.5f)
        val hang = 1f - startled
        val handX = -6f + swing * 26f - startled * 20f
        val handY = 52f * hang - 96f * startled
        limb(start(-20f, -36f) { bend(4f, 4f * hang - 70f * startled, handX, handY) }, fur, 20f)
        claws(handX, handY + 6f * hang - 6f * startled, 180f * startled)
    }

    private fun claws(x: Float, y: Float, turn: Float) {
        at(x, y, turn) {
            for (claw in 0 until 3) {
                limb(start(-7f + f(claw) * 7f, 0f) { bend(-9f + f(claw) * 7f, 10f, -5f + f(claw) * 7f, 17f) }, ink, 4f, 1.5f)
            }
        }
    }

    private fun letter(x: Float, y: Float, size: Float, colour: Ink) {
        trace(start(x - size / 2f, y - size / 2f) {
            to(x + size / 2f, y - size / 2f)
            to(x - size / 2f, y + size / 2f)
            to(x + size / 2f, y + size / 2f)
        }, colour, max(2.4f, size / 5f))
    }
}
