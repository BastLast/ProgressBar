package com.bastlast.progressbar.levels

import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * The bar of [NumberPadlock] bars a chest, and its padlock hangs from it. The parrot of the house reads the number of
 * the level again and again: that is the code.
 */
internal class ParrotChest(scene: Scene) : Chalk(scene) {
    var isOpen = false

    /** How full the bar is, from 0 to 1. */
    var full = 0f

    /** What is left of a jolt of the padlock, and of a word of the parrot, from 1 to 0. */
    private var jolt = 0f
    private var word = 0f
    private var nextWord = 1.4f

    /** In the hard version, how near the number is to changing, from 0 to 1. */
    var alarm = 0f
    private var open = 0f
    private var flight = 0f

    fun resist() {
        jolt = 1f
    }

    fun speak() {
        word = 1f
        noise(Sound.PARROT)
    }

    override fun live(seconds: Float) {
        jolt = max(0f, jolt - seconds * 2.2f)
        word = max(0f, word - seconds * 1.6f)
        nextWord -= seconds
        if (nextWord < 0f && !isOpen) {
            nextWord = 3.2f
            speak()
        }
        open = pick(isOpen, min(1f, open + seconds * 4.5f), 0f)
        flight = pick(isOpen, flight + seconds, 0f)
        if (isOpen && bits.size < 14) {
            val coin = f(bits.size)
            bit(-150f + coin * 24f, 20f, (coin - 6f) * 14f, -150f - 30f * abs(sin(coin * 7f)), 0.7f, 6f)
        }
    }

    override fun picture() {
        val lift = ease(open)
        // What shines inside once it is ajar
        if (lift > 0f) {
            paint(start(-214f, 60f) {
                to(-290f, -40f * lift)
                to(290f, -40f * lift)
                to(214f, 60f)
                close()
            }, faded(fill, 0.3f * lift))
            for (coin in bits) {
                circle(coin.x, coin.y + coin.gone * coin.gone * 90f, coin.size, fill)
            }
        }
        chest(lift)
        box(-reach, 54f, reach, 70f, 8f, ground)
        box(-reach, 54f, reach, 70f, 8f, track)
        if (full > 0f) {
            box(-reach, 54f, -reach + 2f * reach * full, 70f, 8f, fill)
        }
        hooks()
        at(-reach + 62f + flight * 60f, 49f - flight * flight * 300f) { parrot() }
        padlock(lift)
    }

    private fun chest(lift: Float) {
        val wood = shade(0.27f)
        val iron = shade(0.5f)
        part(round(-236f, 62f, 236f, min(low - 10f, 214f), 10f), wood)
        for (board in 0 until 3) {
            line(-226f, 98f + f(board) * 32f, 226f, 98f + f(board) * 32f, shade(0.18f), 3f)
        }
        at(0f, 60f - lift * 26f, lift * -5f) {
            part(start(-242f, 2f) {
                curve(-242f, -56f, -206f, -52f, -180f, -52f)
                to(180f, -52f)
                curve(206f, -52f, 242f, -56f, 242f, 2f)
                close()
            }, shade(0.33f))
            line(-222f, -24f, 222f, -24f, shade(0.22f), 3f)
            for (side in both) {
                box(side * 176f - 13f, -52f, side * 176f + 13f, 2f, 0f, iron)
                circle(side * 176f, -40f, 3.4f, ground)
                circle(side * 176f, -14f, 3.4f, ground)
            }
        }
        for (side in both) {
            box(side * 176f - 13f, 64f, side * 176f + 13f, min(low - 10f, 214f), 2f, iron)
            circle(side * 176f, 112f, 3.4f, ground)
            circle(side * 176f, 150f, 3.4f, ground)
            circle(side * 176f, 188f, 3.4f, ground)
        }
    }

    /** What the bar rests in. */
    private fun hooks() {
        for (side in both) {
            limb(start(side * 176f, 88f) { bend(side * 180f, 74f, side * 176f, 48f) }, shade(0.66f), 9f, 2f)
        }
    }

    private fun padlock(lift: Float) {
        val shakes = sin(jolt * 22f) * jolt * 5f
        at(shakes, 0f, shakes * 0.6f) {
            val up = lift * 24f + jolt * abs(sin(jolt * 14f)) * 7f
            limb(start(-34f, 100f) {
                to(-34f, 62f - up)
                curve(-34f, 20f - up, 34f, 20f - up, 34f, 62f - up)
                to(34f, 100f - lift * 22f)
            }, ink, 13f)
            part(round(-94f, 86f, 94f, 190f, 28f), fill, 5f)
            line(-62f, 96f, 62f, 96f, faded(onFill, 0.3f), 3.5f)
        }
    }

    /** Its feet are on the bar; it looks at the number, and says it. */
    private fun parrot() {
        val says = sin(word * pi * 3f) * word
        val beak = max(0f, says) * 24f
        val flaps = pick(isOpen, sin(time * 40f) * 50f, alarm * sin(time * 30f) * 14f)
        val leaning = 8f + max(0f, says) * 10f + wave(0.3f) * 3f
        paint(start(-12f, -14f) {
            to(-40f, 42f)
            to(-26f, 44f)
            to(2f, -6f)
            close()
        }, shade(0.42f))
        line(-3f, -4f, -3f, 1f, shade(0.7f), 5f)
        line(7f, -4f, 7f, 1f, shade(0.7f), 5f)
        at(0f, -2f, leaning) {
            part(start(-14f, 0f) {
                curve(-30f, -30f, -18f, -58f, 2f, -62f)
                curve(26f, -62f, 24f, -18f, 12f, 0f)
                close()
            }, shade(0.62f))
            for (feather in 0 until 3) {
                limb(start(-2f, -76f) { bend(-10f - f(feather) * 6f, -92f - alarm * 8f, -20f - f(feather) * 9f, -90f + f(feather) * 9f - alarm * 12f) }, fill, 6f, 0f)
            }
            part(disc(4f, -68f, 19f, 18f), shade(0.8f))
            // Its beak, upper then lower
            at(14f, -62f, beak) {
                part(start(-2f, 0f) {
                    to(14f, 2f)
                    bend(8f, 13f, -4f, 10f)
                    close()
                }, shade(0.5f), 2f)
            }
            part(start(12f, -79f) {
                curve(32f, -80f, 36f, -62f, 27f, -52f)
                curve(26f, -60f, 20f, -62f, 12f, -62f)
                close()
            }, fill, 2.5f)
            circle(7f, -71f, 6f, ink)
            if (mod(time, 4.1f) > 0.14f) {
                circle(8f, -72f, 3f, ground)
            } else {
                line(3f, -71f, 11f, -71f, ground, 3f)
            }
            at(-8f, -44f, flaps) {
                part(start(6f, -6f) {
                    curve(-20f, -10f, -22f, 24f, -12f, 44f)
                    curve(6f, 38f, 14f, 12f, 6f, -6f)
                    close()
                }, fill, 2.5f)
            }
        }
        // It says what it reads
        if (word > 0.1f && !isOpen) {
            for (ring in 0 until 3) {
                arc(34f, -76f, 12f + f(ring) * 9f, -58f, 62f, faded(ink, word * (1f - f(ring) * 0.28f)), 3.4f)
            }
        }
    }

    companion object {
        /** How low the bar is, and the middle of the wheels of its padlock. */
        const val BAR = 62f
        const val WHEELS = 142f
    }
}
