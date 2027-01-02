package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/**
 * The hole of [CameraHole] is that of a golf course, with its flag; the club is the bar, and a mole who lives there
 * follows the ball with its eyes.
 */
internal class GolfMole(scene: Scene) : Chalk(scene) {
    /** The middle of the hole, half its size, and whether the screen has a real one there. */
    var holeX = 0f
    var holeY = 0f
    var holeWide = 20f
    var holeHigh = 20f
    var isReal = false

    /** In the hard version, the mole has dug holes of its own, all along the way but for a path. */
    var isDug = false
    val traps: List<Pair<Float, Float>>
        get() {
            val side = pick(holeX < 0f, -1f, 1f)
            return if (isDug) listOf(0.42f to 62f, 0.66f to 106f, -0.22f to 92f, 0.32f to -62f, -0.6f to -56f).map { (x, y) -> side * reach * x to y } else emptyList()
        }

    /** The ball, how large it still is from 1 to 0 as it falls in, and how many were. */
    var ballX = 0f
    var ballY = 0f
    var ballSize = 1f
    var isBallOut = true
    var holed = 0

    private var rolled = 0f
    private var turnedX = 0f
    private var turnedY = 0f
    private var beforeX = 0f
    private var beforeY = 0f
    private var cheer = 0f
    private var counted = 0
    private var refusal = 0f
    private var tremble = 0f

    private val moleX: Float get() = reach * 0.66f
    private val moleY: Float get() = low - 26f

    /** Pushed with a finger, it only trembles, and the mole shakes its head: that is not golf. */
    fun refuse() {
        refusal = 1f
        tremble = 1f
    }

    override fun live(seconds: Float) {
        val moved = hypot(ballX - beforeX, ballY - beforeY)
        if (moved < 80f) {
            rolled += moved
            turnedX += ballX - beforeX
            turnedY += ballY - beforeY
        }
        beforeX = ballX
        beforeY = ballY
        if (holed > counted) {
            cheer = 1f
            for (scrap in 0 until 9) {
                bit(holeX, holeY, sin(f(scrap) * 2.4f) * 150f, cos(f(scrap) * 2.4f) * 150f, 0.6f, 5f)
            }
        }
        counted = holed
        cheer = max(0f, cheer - seconds * 0.8f)
        refusal = max(0f, refusal - seconds * 1.3f)
        tremble = max(0f, tremble - seconds * 2f)
    }

    override fun picture() {
        grass()
        club()
        traps.forEachIndexed { index, (x, y) -> burrow(x, y, f(index)) }
        hole()
        mole()
        if (isBallOut) {
            ball()
        }
        for (scrap in bits) {
            at(scrap.x, scrap.y, scrap.gone * 400f) { box(-scrap.size, -2f, scrap.size, 2f, 1f, faded(fill, 1.5f * (1f - scrap.gone))) }
        }
    }

    /** A hole in its heap of earth: nothing like that of the flag. */
    private fun burrow(x: Float, y: Float, index: Float) {
        for (clod in 0 until 11) {
            val way = f(clod) / 11f * 2f * pi + index
            circle(x + cos(way) * 27f, y + sin(way) * 23f, 7f + 2.5f * sin(f(clod) * 5f + index), shade(pick(clod % 2 == 0, 0.3f, 0.38f)))
        }
        oval(x, y, 24f, 20f, shade(0.24f))
        oval(x, y + 1f, 19f, 15f, ground)
    }

    private fun grass() {
        for (band in 0 until 8) {
            val x = -right + f(band) * right / 4f
            if (band % 2 == 0) {
                // Seen through, for the number to stay as it is
                box(x, top, x + right / 4f, low, 0f, faded(ink, 0.055f))
            }
        }
        for (tuft in 0 until 15) {
            val x = -right + 30f + f(tuft * 43 % 100) / 100f * (right * 2f - 60f)
            val y = 34f + f(tuft * 71 % 100) / 100f * (low - 60f)
            val bends = wave(0.3f, f(tuft)) * 2f
            for (blade in 0 until 3) {
                val lean = f(blade - 1) * 5f
                trace(start(x + lean, y) { bend(x + lean, y - 7f, x + lean * 2f + bends, y - 13f) }, shade(0.2f), 2.6f)
            }
        }
    }

    /** The shaft is the bar, which is drawn under it: here are its grip and its head. */
    private fun club() {
        part(round(-reach - 12f, -11f, -reach + 74f, 11f, 9f), shade(0.36f))
        for (ring in 0 until 6) {
            line(-reach + 2f + f(ring) * 12f, -8f, -reach - 4f + f(ring) * 12f, 8f, shade(0.2f), 3f)
        }
        part(start(reach - 16f, -9f) {
            to(reach + 4f, -11f)
            curve(reach + 22f, -8f, reach + 26f, 20f, reach + 16f, 44f)
            curve(reach + 6f, 60f, reach - 34f, 60f, reach - 44f, 46f)
            curve(reach - 46f, 30f, reach - 22f, 26f, reach - 16f, -9f)
            close()
        }, shade(0.62f))
        for (groove in 0 until 3) {
            line(reach - 26f - f(groove) * 2f, 32f + f(groove) * 8f, reach + 10f, 30f + f(groove) * 8f, shade(0.4f), 2.4f)
        }
    }

    private fun hole() {
        for (ring in 0 until 2) {
            val grown = mod(time / 1.6f + f(ring) * 0.5f, 1f)
            val more = 5f + 24f * grown
            trace(round(holeX - holeWide - more, holeY - holeHigh - more, holeX + holeWide + more, holeY + holeHigh + more, holeWide + more), faded(fill, 1f - grown), 3.4f)
        }
        if (!isReal) {
            oval(holeX, holeY, holeWide, holeHigh, ground)
            trace(disc(holeX, holeY, holeWide, holeHigh), ink, 3f)
        }
        // Its flag stands on the side of the green
        val side = pick(holeX < 0f, 1f, -1f)
        val x = holeX + side * (holeWide + 15f)
        val y = holeY + 8f
        line(x, y, x, y - 92f - cheer * 6f, ink, 4f)
        oval(x, y, 7f, 3f, shade(0.3f))
        val flies = wave(1.1f) * 4f
        paint(start(x, y - 92f - cheer * 6f) {
            bend(x + side * 24f, y - 92f + flies, x + side * 48f, y - 78f + flies)
            bend(x + side * 24f, y - 66f - flies, x, y - 60f - cheer * 6f)
            close()
        }, fill)
    }

    private fun ball() {
        val size = 17f * ballSize
        val x = ballX + sin(tremble * 40f) * tremble * 3f
        oval(x + 3f * ballSize, ballY + size * 0.72f, size * 0.95f, size * 0.5f, faded(ground, 0.7f))
        circle(x, ballY, size + 3f * ballSize, ground)
        circle(x, ballY, size, ink)
        // Its dimples turn with it
        clip(disc(x, ballY, size, size)) {
            for (row in 0 until 5) {
                for (column in 0 until 5) {
                    val across = mod(f(column) * 9f + f(row % 2) * 4.5f + turnedX * 0.8f + 4_500f, 45f) - 22.5f
                    val down = mod(f(row) * 9f + turnedY * 0.8f + 4_500f, 45f) - 22.5f
                    circle(x + across * ballSize, ballY + down * ballSize, 2.1f * ballSize, shade(0.72f))
                }
            }
        }
    }

    /** It comes out of its hill as far as it dares. */
    private fun mole() {
        val hill = moleY
        val far = hypot(ballX - moleX, ballY - moleY)
        val hides = pick(far < 90f && cheer == 0f, 30f, 0f)
        val up = 44f - hides + cheer * 16f * abs(sin(cheer * 14f)) + wave(0.25f) * 2f
        val turned = sin(refusal * 26f) * refusal * 7f
        clip(round(moleX - 70f, top, moleX + 70f, hill + 2f, 0f)) {
            at(moleX + turned, hill - up) {
                part(start(-29f, 70f) {
                    curve(-32f, 6f, -24f, -24f, 0f, -24f)
                    curve(24f, -24f, 32f, 6f, 29f, 70f)
                    close()
                }, shade(0.42f))
                oval(0f, 12f, 17f, 13f, shade(0.7f))
                oval(turned * 0.5f, 4f, 7f, 5f, fill)
                line(-5f, 20f, -5f, 25f, ink, 6f)
                line(5f, 20f, 5f, 25f, ink, 6f)
                // Small eyes, behind large glasses, on the ball
                val lookX = within((ballX - moleX) / 90f, -1f, 1f) * 3.4f
                val lookY = within((ballY - moleY) / 90f, -1f, 1f) * 3f
                for (side in both) {
                    circle(side * 12f, -7f, 11f, ground)
                    circle(side * 12f, -7f, 8.6f, ink)
                    if (cheer > 0.1f || refusal > 0.2f) {
                        arc(side * 12f, -4f, 4.6f, 200f, 140f, ground, 3f)
                    } else {
                        circle(side * 12f + lookX, -7f + lookY, 3.4f, ground)
                    }
                }
                for (side in both) {
                    val hand = pick(cheer > 0f, -30f - abs(sin(cheer * 20f)) * 8f, 26f)
                    limb(start(side * 26f, 34f) { to(side * 31f, hand + 8f) }, shade(0.42f), 13f, 3f)
                    for (claw in 0 until 3) {
                        line(side * 31f - 5f + f(claw) * 5f, hand + 6f, side * 31f - 6f + f(claw) * 6f, hand - 2f, ink, 3f)
                    }
                }
            }
        }
        part(start(moleX - 62f, hill + 16f) {
            curve(moleX - 44f, hill - 8f, moleX - 26f, hill - 4f, moleX - 8f, hill - 6f)
            curve(moleX + 24f, hill - 8f, moleX + 42f, hill - 2f, moleX + 62f, hill + 16f)
            close()
        }, shade(0.3f), 2f)
        for (clod in 0 until 4) {
            circle(moleX - 36f + f(clod) * 24f, hill + 7f - f(clod % 2) * 5f, 3.4f, shade(0.44f))
        }
    }
}
