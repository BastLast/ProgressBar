package com.bastlast.progressbar.levels

import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * The bar of [MissingPiece] is a bridge over a river, and a van cannot cross until the piece that is on the barge is
 * back in its hole.
 */
internal class GapBridge(scene: Scene) : Chalk(scene) {
    /** The middle of the hole, half as long as it is, and where the barge has the piece. */
    var gap = 0f
    var half = 61f
    var home = 105f

    /** Whether the piece is in, and how far the van has gone since, from 0 to 1. */
    var isFitted = false
    var gone = 0f

    /** From 1 to 0 once the piece was touched: the edges of the hole light up. */
    var glow = 0f

    /** From 1 to 0 once the piece fell beside the hole. */
    var splash = 0f
    private var hop = 0f

    /** Where the front of the van is, never in front of the number while it waits, and what is full behind it. */
    private val stop: Float get() = min(gap - half - 36f, -76f)
    private val front: Float get() = stop + (right + 110f - stop) * gone

    /** The horn: a van that is asked nothing waits with patience, then less. */
    private val honks: Float get() = pick(!isFitted && !calm && mod(time, 4.2f) > 3.7f, 1f, 0f)

    private var wasHonking = false

    override fun live(seconds: Float) {
        if (honks > 0f && !wasHonking) noise(Sound.HORN)
        wasHonking = honks > 0f
        glow = max(0f, glow - seconds * 1.3f)
        splash = max(0f, splash - seconds * 1.4f)
        hop = near(hop, pick(gone > 0f && gone < 1f, 1f, honks), 12f, seconds)
    }

    override fun picture() {
        river()
        barge()
        piers()
        deck(-reach, gap - half, true)
        deck(gap + half, reach, false)
        if (isFitted) {
            deck(gap - half - 2f, gap + half + 2f, true)
        }
        edges()
        van()
    }

    private fun river() {
        val from = home + 34f
        box(-right - 4f, from, right + 4f, low + 4f, 0f, shade(0.1f))
        for (wave in 0 until 22) {
            val x = mod(f(wave * 137 % 100) / 100f * right * 2f + pick(calm, 0f, time * 12f), right * 2f) - right
            val y = from + 9f + f(wave * 53 % 100) / 100f * max(10f, low - from - 14f)
            line(x - 13f, y, x + 13f, y, shade(0.2f), 3f)
        }
    }

    /** Flat, for what it carries to be seen. */
    private fun barge() {
        val y = home + 26f
        part(start(-half - 34f, y) {
            to(half + 62f, y)
            bend(half + 56f, y + 24f, half + 34f, y + 24f)
            to(-half - 16f, y + 24f)
            bend(-half - 30f, y + 24f, -half - 34f, y)
            close()
        }, shade(0.42f), 0f)
        box(half + 18f, y - 34f, half + 50f, y, 5f, shade(0.55f))
        box(half + 25f, y - 27f, half + 43f, y - 13f, 3f, ground)
        line(-half - 26f, y + 8f, half + 54f, y + 8f, shade(0.25f), 3f)
        line(half + 44f, y - 36f, half + 44f, y - 46f, shade(0.42f), 7f)
    }

    private fun piers() {
        for (side in both) {
            val x = side * reach * 0.8f
            part(start(x - 17f, 20f) {
                to(x + 17f, 20f)
                to(x + 24f, home + 46f)
                to(x - 24f, home + 46f)
                close()
            }, shade(0.3f), 0f)
            line(x - 26f, home + 46f, x + 26f, home + 46f, shade(0.34f), 6f)
        }
    }

    /** A road on top, and a row of arches cut out of what carries it. */
    private fun deck(from: Float, to: Float, isFull: Boolean) {
        if (to - from < 12f) {
            return
        }
        val path = round(from, -24f, to, 24f, 7f)
        paint(path, track)
        clip(path) {
            val full = pick(isFull, to, front - 40f)
            if (full > from) {
                box(from, -24f, full, 24f, 0f, fill)
            }
            val arches = max(1f, f(whole((to - from) / 40f)))
            val wide = (to - from) / arches
            for (arch in 0 until whole(arches)) {
                val x = from + wide * (f(arch) + 0.5f)
                paint(start(x - wide * 0.34f, 28f) {
                    to(x - wide * 0.34f, 12f)
                    curve(x - wide * 0.34f, -8f, x + wide * 0.34f, -8f, x + wide * 0.34f, 12f)
                    to(x + wide * 0.34f, 28f)
                    close()
                }, faded(ground, 0.55f))
            }
        }
    }

    /** What is torn off, and lights up when the piece that fits is in hand. */
    private fun edges() {
        if (isFitted) {
            return
        }
        for (side in both) {
            val x = gap + side * half
            for (bar in 0 until 3) {
                line(x, -15f + f(bar) * 14f, x - side * (9f + f(bar % 2) * 6f), -15f + f(bar) * 14f, shade(0.5f), 3.4f)
            }
        }
        if (glow > 0f) {
            trace(round(gap - half + 3f, -24f, gap + half - 3f, 24f, 7f), faded(ink, glow), 4f)
        }
        if (splash > 0f) {
            for (drop in 0 until 7) {
                val way = 1f - splash
                val x = gap + (f(drop) - 3f) * 22f * (0.4f + way)
                circle(x, home + 40f - sin(way * pi) * (70f - abs(f(drop) - 3f) * 14f), 5f * splash + 1f, shade(0.7f))
            }
        }
    }

    /** Its front first, seen from its side. */
    private fun van() {
        val bounce = abs(sin(time * 24f)) * hop * 2.4f + wave(3.4f) * 0.4f
        if (honks > 0f) {
            for (sound in 0 until 2) {
                arc(front + 4f, -44f, 11f + f(sound) * 9f, -36f, 72f, shade(0.7f), 3.4f)
            }
        }
        at(front, -24f - bounce) {
            for (wheel in both) {
                circle(-44f + wheel * 25f, -7f + bounce, 12.5f, ground)
            }
            part(start(-88f, -11f) {
                to(-88f, -50f)
                bend(-88f, -57f, -81f, -57f)
                to(-25f, -57f)
                bend(-15f, -57f, -9f, -37f)
                bend(0f, -34f, 0f, -24f)
                to(0f, -11f)
                close()
            }, ink, 3f)
            box(-88f, -28f, -32f, -21f, 0f, fill)
            paint(start(-28f, -50f) {
                to(-24f, -50f)
                bend(-18f, -50f, -14f, -36f)
                to(-28f, -36f)
                close()
            }, ground)
            circle(-4f, -25f, 3.6f, fill)
            line(-32f, -52f, -32f, -14f, shade(0.6f), 2.4f)
            box(-91f, -15f, 3f, -9f, 3f, shade(0.5f))
        }
        for (wheel in both) {
            circle(front - 44f + wheel * 25f, -31f, 9.5f, shade(0.5f))
            at(front - 44f + wheel * 25f, -31f, front * 6f) { line(-4f, 0f, 4f, 0f, ground, 3.4f) }
        }
    }
}
