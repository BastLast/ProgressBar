package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar of [LongBrick] is the arm of a crane, and what hangs from it is the last piece of a house of four floors: its
 * lift. Once it stands in its place, the lift goes up, and the floors light up one after the other.
 */
internal class CraneSite(scene: Scene) : Chalk(scene) {
    /** The side of a room, where the house starts, and where its ground is. */
    var side = 32f
    var left = -160f
    var floor = 178f
    var gap = 7

    /** Where the arm is, and how far the piece has been let down from it. */
    var arm = -138f
    var x = 0f
    var y = -44f

    /** From 0, lying, to 1, upright; flattened by a fall, from 0 to 1; and whether it is still on its hook. */
    var up = 0f
    var squash = 0f
    var isHung = true

    /** Where it would come down: nothing is shown under 0. */
    var landing = -1f
    var isLandingUp = false

    /** How many floors the lift has been to, from 0 to 4. */
    var lit = 0f

    /** In the hard version, from 0 to 1, how soon it turns by itself. */
    var haste = 0f
    private var shown = 0f

    private val top4: Float get() = floor - 4f * side

    override fun live(seconds: Float) {
        shown += seconds
    }

    override fun picture() {
        crane()
        house()
        if (landing > 0f) {
            shadow()
        }
        cable()
        piece()
    }

    private fun crane() {
        val mast = reach * 0.84f
        val iron = shade(0.34f)
        for (edge in both) {
            line(mast + edge * 15f, arm - 4f, mast + edge * 15f, floor + 6f, iron, 5f)
        }
        val parts = 9
        val high = (floor - arm - 20f) / f(parts)
        for (part in 0 until parts) {
            val from = arm + 20f + f(part) * high
            line(mast - 15f, from, mast + 15f, from + high, iron, 3f)
            line(mast + 15f, from, mast - 15f, from + high, iron, 3f)
        }
        // The cabin, where somebody follows the piece
        box(mast - 56f, arm + 12f, mast - 12f, arm + 56f, 7f, ground)
        box(mast - 53f, arm + 14f, mast - 14f, arm + 53f, 6f, shade(0.5f))
        box(mast - 49f, arm + 19f, mast - 24f, arm + 42f, 4f, ground)
        val look = within((x - mast) / 200f, -1f, 0f)
        circle(mast - 35f, arm + 34f, 8.5f, ink)
        circle(mast - 39f + look * 1.5f, arm + 33f, 1.7f, ground)
        circle(mast - 33f + look * 1.5f, arm + 33f, 1.7f, ground)
        paint(start(mast - 45f, arm + 31f) {
            bend(mast - 44f, arm + 22f, mast - 35f, arm + 22f)
            bend(mast - 26f, arm + 22f, mast - 26f, arm + 31f)
            close()
        }, fill)
        line(-reach + 8f, arm + 12f, mast - 60f, arm + 12f, iron, 3f)
        box(mast - 30f, floor + 3f, mast + 30f, floor + 12f, 3f, shade(0.5f))
    }

    private fun house() {
        val end = left + 10f * side
        box(-right - 4f, floor + 5f, right + 4f, low + 4f, 0f, shade(0.14f))
        line(-right, floor + 5f, right, floor + 5f, shade(0.34f), 4f)
        for (row in 0 until 4) {
            val y = floor - f(row + 1) * side
            val isLit = lit > f(row) + 0.5f
            for (column in 0 until 10) {
                if (column != gap) {
                    room(left + f(column) * side, y, isLit, row * 10 + column)
                }
            }
        }
        // A wall on each side of the empty shaft, and the roof
        for (edge in 0 until 2) {
            val wall = left + f(gap + edge) * side
            line(wall, top4 - 2f, wall, floor + 2f, shade(0.5f), 3f)
        }
        line(left - 6f, top4 - 3f, left + f(gap) * side - 2f, top4 - 3f, shade(0.5f), 6f)
        line(left + f(gap + 1) * side + 2f, top4 - 3f, end + 6f, top4 - 3f, shade(0.5f), 6f)
    }

    private fun room(x: Float, y: Float, isLit: Boolean, number: Int) {
        box(x + 1f, y + 1f, x + side - 1f, y + side - 1f, 1f, shade(0.24f))
        box(x + side * 0.2f, y + side * 0.2f, x + side * 0.8f, y + side * 0.8f, 3f, tint(isLit, fill, shade(0.1f)))
        if (isLit && number % 4 == 1) {
            // Somebody is in
            clip(round(x + side * 0.2f, y + side * 0.2f, x + side * 0.8f, y + side * 0.8f, 3f)) {
                circle(x + side * 0.5f, y + side * 0.5f, side * 0.12f, onFill)
                oval(x + side * 0.5f, y + side * 0.84f, side * 0.2f, side * 0.24f, onFill)
            }
        } else {
            line(x + side * 0.5f, y + side * 0.22f, x + side * 0.5f, y + side * 0.78f, shade(0.24f), 2.4f)
        }
    }

    /** Where it would stand, or lie, if it was let go. */
    private fun shadow() {
        val wide = pick(isLandingUp, side / 2f, side * 2f) - 3f
        val high = pick(isLandingUp, side * 2f, side / 2f) - 3f
        val dashes = pick(isLandingUp, 9f, 9f)
        for (dash in 0 until whole(dashes)) {
            val part = f(dash) / dashes
            line(x - wide + 2f * wide * part, landing - high, x - wide + 2f * wide * (part + 0.06f), landing - high, shade(0.8f), 2.6f)
            line(x - wide + 2f * wide * part, landing + high, x - wide + 2f * wide * (part + 0.06f), landing + high, shade(0.8f), 2.6f)
            line(x - wide, landing - high + 2f * high * part, x - wide, landing - high + 2f * high * (part + 0.06f), shade(0.8f), 2.6f)
            line(x + wide, landing - high + 2f * high * part, x + wide, landing - high + 2f * high * (part + 0.06f), shade(0.8f), 2.6f)
        }
    }

    /** From the trolley under the arm to the hook: an empty one goes up again. */
    private fun cable() {
        box(x - 17f, arm + 7f, x + 17f, arm + 17f, 4f, shade(0.7f))
        val high = pick(up > 0.5f, side * 2f, side * 0.5f)
        val hook = pick(isHung, y - high - 3f, arm + 34f)
        line(x, arm + 16f, x, max(arm + 18f, hook - 6f), shade(0.7f), 2.6f)
        if (!isHung) {
            arc(x, hook, 6f, -60f, 240f, shade(0.7f), 3.6f)
        }
    }

    /** Four storeys of lift, with a door on each. */
    private fun piece() {
        // Left alone it tries to stand up by itself, and falls back
        val effort = pick(isHung && up < 0.1f && !calm && haste == 0f, max(0f, sin(shown * 1.8f)), 0f)
        val turns = -90f * up - 11f * effort * effort + sin(shown * 50f) * pick(haste > 0.7f && !calm, 2.4f, 0f)
        val high = pick(up > 0.5f, side * 2f, side * 0.5f)
        at(x, y + high, 0f, 1f + squash * 0.3f, 1f - squash) {
            at(0f, -high, turns) {
                box(-side * 2f - 2f, -side / 2f - 2f, side * 2f + 2f, side / 2f + 2f, 7f, ground)
                box(-side * 2f + 1f, -side / 2f + 1f, side * 2f - 1f, side / 2f - 1f, 5f, fill)
                for (storey in 0 until 4) {
                    val middle = (f(storey) - 1.5f) * side
                    val isIn = lit > 0f && abs(lit - 0.5f - f(storey)) < 0.5f
                    box(middle - side * 0.28f, -side * 0.24f, middle + side * 0.34f, side * 0.24f, 2f, tint(isIn, ground, faded(onFill, 0.34f)))
                    line(middle - side * 0.28f, 0f, middle + side * 0.34f, 0f, fill, 2f)
                }
            }
        }
    }
}
