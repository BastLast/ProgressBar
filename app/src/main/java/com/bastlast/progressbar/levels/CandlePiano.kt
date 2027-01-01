package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max

/**
 * Each of the seven keys of [PianoKeys] lights a candle on top of an old piano, the bar: none burns for long, and all
 * have to at once.
 */
internal class CandlePiano(scene: Scene) : Chalk(scene) {
    /** From the middle of a key to that of the next one, and where they start and end. */
    var pitch = 84f
    var keyTop = 48f
    var keyLow = 166f

    /** How much of its flame each candle still has, from 0 to 1. */
    var flames = floats(7, 0f)

    /** Whether a finger plays. */
    var isPlayed = false
    private var rest = 0f
    private var pressed = floats(7, 0f)
    private var smoke = floats(7, 0f)

    private fun x(key: Int): Float = f(key - 3) * pitch

    override fun live(seconds: Float) {
        rest = pick(isPlayed, 0f, rest + seconds)
        for (key in 0 until 7) {
            if (flames[key] > 0f) {
                smoke[key] = 1f
            } else {
                smoke[key] = max(0f, smoke[key] - seconds * 1.4f)
            }
            pressed[key] = near(pressed[key], pick(flames[key] > 0f, 1f, 0f), 20f, seconds)
        }
    }

    override fun picture() {
        body()
        for (key in 0 until 7) {
            white(key)
        }
        // The black keys are only there to say piano
        for (key in 0 until 6) {
            if (key != 2) {
                val middle = x(key) + pitch / 2f
                val y = (lift(key) + lift(key + 1)) / 2f
                val high = (keyLow - keyTop) * 0.5f
                box(middle - pitch * 0.25f, keyTop - 4f + y, middle + pitch * 0.25f, keyTop + high + y, 7f, ground)
                box(middle - pitch * 0.2f, keyTop - 2f + y, middle + pitch * 0.2f, keyTop + high - 4f + y, 5f, shade(0.5f))
            }
        }
        for (key in 0 until 7) {
            candle(key)
        }
    }

    /** From time to time, a wave goes through the keys the way the finger should. */
    private fun lift(key: Int): Float {
        if (rest <= 0f || calm) {
            return 0f
        }
        val now = mod(rest, 3f) * 12f - 9f
        return max(0f, 1f - abs(now - f(key)) / 1.6f) * -12f
    }

    private fun body() {
        box(-reach - 20f, -12f, reach + 20f, low + 30f, 14f, shade(0.2f))
        box(-reach - 30f, -15f, reach + 30f, 15f, 15f, shade(0.34f))
        box(-pitch * 3.5f - 14f, keyTop - 14f, pitch * 3.5f + 14f, keyLow + 20f, 10f, ground)
        box(-pitch * 3.5f - 14f, keyTop - 14f, pitch * 3.5f + 14f, keyTop - 5f, 4f, faded(fill, 0.5f))
        for (side in both) {
            // Its ends, carved as they were
            val x = side * (pitch * 3.5f + 14f + (reach + 20f - pitch * 3.5f - 14f) / 2f)
            if (reach + 20f - pitch * 3.5f > 46f) {
                ring(x, (keyTop + keyLow) / 2f - 16f, 14f, shade(0.34f), 4f)
                circle(x, (keyTop + keyLow) / 2f - 16f, 5f, shade(0.34f))
                line(x, (keyTop + keyLow) / 2f + 8f, x, keyLow + 6f, shade(0.34f), 4f)
            }
        }
    }

    private fun white(key: Int) {
        val y = lift(key) + pressed[key] * 7f
        val half = pitch / 2f - 3.5f
        val isLit = flames[key] > 0f
        val path = start(x(key) - half, keyTop + y) {
            to(x(key) + half, keyTop + y)
            to(x(key) + half, keyLow + y - 11f)
            bend(x(key) + half, keyLow + y, x(key) + half - 11f, keyLow + y)
            to(x(key) - half + 11f, keyLow + y)
            bend(x(key) - half, keyLow + y, x(key) - half, keyLow + y - 11f)
            close()
        }
        paint(path, tint(isLit, fill, shade(0.8f)))
        line(x(key) - half + 8f, keyLow + y - 8f, x(key) + half - 8f, keyLow + y - 8f, tint(isLit, faded(onFill, 0.3f), shade(0.55f)), 4f)
    }

    /** Burnt down by many evenings, and the lowest under the number. */
    private fun candle(key: Int) {
        val x = x(key)
        val high = pick(key == 3, 9f, 14f + f(key * 5 % 3) * 6f)
        box(x - 13f, -19f, x + 13f, -14f, 2.5f, shade(0.6f))
        box(x - 7f, -19f - high, x + 7f, -18f, 3f, ink)
        line(x - 4.5f, -17f - high, x - 4.5f, -17f - high * 0.5f, shade(0.7f), 3f)
        val wick = -19f - high
        line(x, wick, x, wick - 4f, shade(0.5f), 2f)
        val flame = flames[key]
        if (flame > 0f) {
            val grown = pick(key == 3, 0.55f, 1f) * (0.45f + 0.55f * flame)
            val lean = wave(2.3f, f(key) * 2f) * 3f
            circle(x, wick - 9f * grown, 21f * grown, faded(fill, 0.22f))
            paint(start(x, wick - 27f * grown) {
                curve(x + 3f + lean, wick - 17f * grown, x + 9f * grown, wick - 11f * grown, x + 7f * grown, wick - 4f)
                curve(x + 5f * grown, wick + 1f, x - 5f * grown, wick + 1f, x - 7f * grown, wick - 4f)
                curve(x - 9f * grown, wick - 11f * grown, x - 3f + lean, wick - 17f * grown, x, wick - 27f * grown)
                close()
            }, fill)
            oval(x, wick - 5f * grown, 2.6f * grown, 5f * grown, ground)
        } else if (smoke[key] > 0f) {
            val up = (1f - smoke[key]) * 16f
            trace(start(x, wick - 5f - up) { curve(x + 7f, wick - 11f - up, x - 7f, wick - 15f - up, x, wick - 21f - up) }, faded(ink, 0.5f * smoke[key]), 2.6f)
        }
    }
}
