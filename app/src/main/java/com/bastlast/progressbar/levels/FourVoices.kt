package com.bastlast.progressbar.levels

import kotlin.math.max
import kotlin.math.sin

/**
 * The squares of [Melody] are four singers, from the lowest voice to the highest, under a curtain that hangs from the
 * bar: they sing a tune, and wait to be made to sing it again.
 */
internal class FourVoices(scene: Scene) : Chalk(scene) {
    /** How far apart they are, and where the stage is. */
    val apart = 118f
    var stage = 190f

    /** Whether it is the turn of the player, and whether all is sung. */
    var isListening = false
    var isDone = false
    private var voices = floats(4, 0f)
    private var awake = 0f
    private var wince = 0f

    /** They take their place from the left, the largest first. */
    fun place(which: Int): Float = (f(which) - 1.5f) * apart
    fun height(which: Int): Float = 124f - f(which) * 13f

    fun sing(which: Int) {
        voices[which] = 1f
        if (!calm) {
            bit(place(which) + 20f, stage - height(which) - 6f, 16f, -46f, 0.8f, 1f)
        }
    }

    /** A wrong note hurts all four. */
    fun suffer() {
        wince = 1f
    }

    override fun live(seconds: Float) {
        for (which in 0 until 4) {
            voices[which] = pick(isDone, 1f, max(0f, voices[which] - seconds * 2.4f))
        }
        awake = near(awake, pick(isListening || isDone, 1f, 0f), 9f, seconds)
        wince = max(0f, wince - seconds * 1.3f)
    }

    override fun picture() {
        curtain()
        box(-right - 4f, stage, right + 4f, low + 4f, 0f, shade(0.17f))
        box(-right - 4f, stage, right + 4f, stage + 7f, 0f, shade(0.34f))
        for (which in 0 until 4) {
            singer(which)
        }
        for (note in bits) {
            at(note.x + sin(note.gone * 7f) * 5f, note.y, sin(note.gone * 7f) * 12f) {
                oval(-3f, 0f, 7f, 5f, faded(ink, 1.6f * (1f - note.gone)))
                line(3.4f, 0f, 3.4f, -22f, faded(ink, 1.6f * (1f - note.gone)), 3f)
                line(3.4f, -22f, 12f, -16f, faded(ink, 1.6f * (1f - note.gone)), 4f)
            }
        }
    }

    /** Drawn aside, on its rings. */
    private fun curtain() {
        for (side in both) {
            val sway = wave(0.16f, side) * 4f
            for (fold in 0 until 5) {
                val x = side * (reach - 4f - f(fold) * 15f)
                val to = side * (reach + 8f - f(fold) * 8f)
                paint(start(x - 9f, 4f) {
                    to(x + 9f, 4f)
                    curve(x + 9f + sway, 60f, to + 7f, 70f, to + 7f, stage)
                    to(to - 7f, stage)
                    curve(to - 7f, 70f, x - 9f + sway, 60f, x - 9f, 4f)
                    close()
                }, tint(fold % 2 == 0, shade(0.3f), shade(0.22f)))
            }
            for (ring in 0 until 5) {
                circle(side * (reach - 4f - f(ring) * 15f), 9f, 3.4f, shade(0.6f))
            }
        }
    }

    /** Dim while another sings, bright when asked; the mouth says how loud. */
    private fun singer(which: Int) {
        val x = place(which)
        val voice = voices[which]
        val high = height(which) * (1f + voice * 0.05f)
        val wide = 38f - f(which) * 4.5f
        val isBright = voice > 0.05f
        val bright = pick(isBright, 1f, 0.34f + awake * 0.36f)
        val robe = tint(isBright, fill, faded(fill, 0.3f + awake * 0.38f))
        val skin = shade(bright)
        val head = stage - high + 20f
        val lean = wave(0.25f, f(which)) * 1.5f + sin(wince * 30f) * wince * 3f
        at(x + lean, 0f) {
            part(start(-wide * 0.62f, head + 20f) {
                curve(-wide, head + 34f, -wide, stage - 20f, -wide * 1.08f, stage)
                to(wide * 1.08f, stage)
                curve(wide, stage - 20f, wide, head + 34f, wide * 0.62f, head + 20f)
                close()
            }, ground, 0f)
            paint(start(-wide * 0.62f, head + 20f) {
                curve(-wide, head + 34f, -wide, stage - 20f, -wide * 1.08f, stage)
                to(wide * 1.08f, stage)
                curve(wide, stage - 20f, wide, head + 34f, wide * 0.62f, head + 20f)
                close()
            }, robe)
            // A score, held with both hands, and what it stands on
            box(-17f, head + 42f, 17f, head + 62f, 3f, ground)
            box(-14.5f, head + 44.5f, 14.5f, head + 59.5f, 2f, skin)
            line(0f, head + 45f, 0f, head + 59f, ground, 2f)
            for (side in both) {
                circle(side * 18f, head + 54f, 5.4f, ground)
                circle(side * 18f, head + 54f, 4f, skin)
            }
            at(0f, head, voice * -4f) { face(which, voice, skin) }
        }
    }

    private fun face(which: Int, voice: Float, skin: Ink) {
        circle(0f, 0f, 24.5f, ground)
        circle(0f, 0f, 21.5f, skin)
        hair(which)
        for (side in both) {
            if (wince > 0.1f) {
                line(side * 10f, -6f, side * 5f, -2f, ground, 2.6f)
                line(side * 10f, 2f, side * 5f, -2f, ground, 2.6f)
            } else if (voice > 0.05f) {
                arc(side * 7.5f, -1f, 3.6f, 200f, 140f, ground, 2.6f)
            } else {
                circle(side * 7.5f, -2f, pick(mod(time + f(which) * 0.9f, 3.7f) < 0.12f, 0.8f, 2.6f), ground)
            }
        }
        oval(0f, 9f, 3f + voice * 3.4f, 1.6f + voice * 7f, ground)
        if (which == 0) {
            // The bass has a moustache
            limb(start(-10f, 6f) { bend(-4f, 2f, 0f, 5f); bend(4f, 2f, 10f, 6f) }, ground, 3.4f, 0f)
        }
    }

    private fun hair(which: Int) {
        val colour = shade(0.42f)
        if (which == 0) {
            for (side in both) {
                circle(side * 20f, -4f, 6f, colour)
            }
        } else if (which == 1) {
            paint(start(-22f, -4f) {
                curve(-22f, -30f, 22f, -30f, 22f, -4f)
                bend(8f, -18f, -22f, -4f)
                close()
            }, colour)
        } else if (which == 2) {
            paint(start(-22f, 0f) {
                curve(-24f, -30f, 24f, -30f, 22f, 0f)
                bend(0f, -26f, -22f, 0f)
                close()
            }, colour)
            circle(0f, -27f, 9f, colour)
        } else {
            for (side in both) {
                circle(side * 23f, -10f, 8f, colour)
            }
            paint(start(-21f, -6f) {
                curve(-20f, -27f, 20f, -27f, 21f, -6f)
                bend(0f, -19f, -21f, -6f)
                close()
            }, colour)
        }
    }
}
