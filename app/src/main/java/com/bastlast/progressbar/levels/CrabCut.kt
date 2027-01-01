package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar of [SliceBar], too long for what fills it, and a crab that walks under it, snipping at the air with its large
 * claw: it would know what to do. What is cut off falls on its head.
 */
internal class CrabCut(scene: Scene) : Chalk(scene) {
    /** Where the bar ends, and how far it is full, as parts of its first length. */
    var end = 1f
    var full = 0.6f
    var isDone = false
    private var x = 0f
    private var walked = 0f
    private var jolt = 0f
    private var bump = 0f
    private var bumpIn = -1f
    private var joy = 0f

    /** A piece that falls; what is full in it is told apart by its size, less than 0. */
    fun drop(from: Float, to: Float, isFull: Boolean) {
        val length = (to - from) * reach * 2f
        if (length > 2f) {
            bit(-reach + (from + to) * reach, 0f, 0f, 0f, 0.95f, pick(isFull, -length, length))
        }
        jolt = 1f
        if (abs(-reach + (from + to) * reach - x) < length / 2f + 30f) {
            bumpIn = 0.4f
        }
    }

    override fun live(seconds: Float) {
        weight = 1_500f
        jolt = max(0f, jolt - seconds * 2.5f)
        bump = max(0f, bump - seconds * 1.2f)
        if (bumpIn > 0f) {
            bumpIn -= seconds
            if (bumpIn <= 0f) {
                bump = 1f
            }
        }
        joy = pick(isDone, joy + seconds, 0f)
        // It goes as far as where the bar is full, then back
        val goal = sin(time * 0.55f) * reach * 0.52f
        val before = x
        if (bump == 0f && !isDone) {
            x = near(x, goal, 2f, seconds)
        }
        walked += abs(x - before)
    }

    override fun picture() {
        val sand = low - 20f
        paint(start(-right, sand) {
            for (dune in 0 until 6) {
                val from = -right + f(dune) * right / 3f
                bend(from + right / 6f, sand + pick(dune % 2 == 0, -12f, 10f), from + right / 3f, sand)
            }
            to(right, low + 4f)
            to(-right, low + 4f)
            close()
        }, shade(0.16f))
        for (shell in 0 until 5) {
            circle(-right + 70f + f(shell * 173 % 100) / 100f * (right * 2f - 140f), low - 9f - f(shell % 3) * 3f, 3f, shade(0.3f))
        }
        for (piece in bits) {
            val half = abs(piece.size) / 2f
            at(piece.x, piece.y, piece.y / 9f) {
                box(-half, -17f, half, 17f, 6f, ground)
                box(-half, -17f, half, 17f, 6f, tint(piece.size < 0f, fill, track))
            }
        }
        bar()
        at(x, sand + 4f) { crab() }
    }

    private fun bar() {
        val to = -reach + end * reach * 2f
        val isWhole = end > 0.999f
        clip(pipe(-reach, to, isWhole)) {
            box(-reach, -17f, to, 17f, 0f, track)
            val edge = -reach + minOf(full, end) * reach * 2f
            box(-reach, -17f, edge, 17f, 0f, fill)
            if (!isDone && full < end) {
                // It pushes against nothing
                oval(edge, 0f, 7f, 17f, fill)
            }
            line(-reach + 14f, -9f, edge - 14f, -9f, faded(onFill, 0.22f), 4f)
        }
        // A knot closes the end that nothing fills
        if (isWhole && !isDone) {
            limb(start(reach - 12f, -19f) { bend(reach - 5f, 0f, reach - 12f, 19f) }, shade(0.55f), 5f, 1f)
            limb(start(reach - 2f, 2f) { bend(reach + 12f, 12f + wave(0.5f) * 3f, reach + 10f, 26f + wave(0.5f) * 3f) }, shade(0.55f), 4f, 1f)
        }
    }

    private fun pipe(from: Float, to: Float, isRound: Boolean) = start(from + 17f, -17f) {
        to(to - pick(isRound, 17f, 0f), -17f)
        if (isRound) {
            curve(to + 6f, -17f, to + 6f, 17f, to - 17f, 17f)
        } else {
            to(to, 17f)
        }
        to(from + 17f, 17f)
        curve(from - 6f, 17f, from - 6f, -17f, from + 17f, -17f)
        close()
    }

    /** From the sand under it. */
    private fun crab() {
        val shell = fill
        val step = sin(walked * 0.22f)
        val squash = bump * 0.3f
        val hop = pick(isDone, abs(sin(joy * 12f)) * 20f, jolt * abs(sin(jolt * 9f)) * 8f)
        at(0f, -hop, 0f, 1f + squash * 0.4f, 1f - squash) {
            for (side in both) {
                for (leg in 0 until 3) {
                    val lifts = max(0f, sin(walked * 0.22f + f(leg) * 2.1f)) * 7f
                    val foot = side * (46f + f(leg) * 9f)
                    limb(start(side * 24f, -24f + f(leg) * 4f) {
                        to(side * (44f + f(leg) * 8f), -34f + f(leg) * 9f - lifts)
                        to(foot + side * 4f, -2f - lifts)
                    }, shade(0.5f), 6f, 2.5f)
                }
            }
            for (side in both) {
                val stalk = side * 13f + step * 1.5f
                limb(start(side * 11f, -46f) { to(stalk, -66f + bump * 14f) }, shade(0.5f), 5f, 2f)
                circle(stalk, -70f + bump * 14f, 10.5f, ground)
                circle(stalk, -70f + bump * 14f, 8.5f, ink)
                if (bump > 0.3f) {
                    line(stalk - 4f, -74f + bump * 14f, stalk + 4f, -66f + bump * 14f, ground, 2.6f)
                    line(stalk + 4f, -74f + bump * 14f, stalk - 4f, -66f + bump * 14f, ground, 2.6f)
                } else {
                    // It looks at what is empty
                    circle(stalk + 2.5f, -73f, 3.8f, ground)
                }
            }
            part(start(-40f, -26f) {
                curve(-38f, -58f, 38f, -58f, 40f, -26f)
                curve(36f, -8f, -36f, -8f, -40f, -26f)
                close()
            }, shell)
            arc(0f, -28f, 11f, 30f, 120f, onFill, 3f)
            circle(-20f, -38f, 3f, faded(onFill, 0.4f))
            circle(20f, -40f, 3f, faded(onFill, 0.4f))
            // The small claw waves, the large one cuts
            limb(start(-34f, -30f) { bend(-56f, -34f, -58f, -50f) }, shade(0.5f), 8f, 2.5f)
            at(-58f, -54f, -16f + step * 10f) { claw(0.62f, 12f + wave(0.8f) * 8f) }
            val snips = pick(isDone, abs(sin(joy * 24f)), abs(sin(time * 3.4f)))
            limb(start(34f, -32f) { bend(62f, -34f, 62f, -58f) }, shade(0.5f), 10f, 2.5f)
            at(62f, -62f, 6f + step * 6f) { claw(1.25f, 6f + 26f * snips) }
        }
    }

    /** Two blades on a round hand, open so many degrees each. */
    private fun claw(size: Float, open: Float) {
        at(0f, 0f, 0f, size, size) {
            for (side in both) {
                at(side * 5f, -8f, side * open) {
                    part(start(side * 7f, 4f) {
                        curve(side * 13f, -14f, side * 8f, -34f, side * -3f, -44f)
                        curve(side * -3f, -28f, side * -5f, -14f, side * -6f, 4f)
                        close()
                    }, ink, 3f)
                }
            }
            part(disc(0f, 0f, 14f, 13f), fill, 3f)
        }
    }
}
