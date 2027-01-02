package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The mule of WrongOnPurpose, whose road is the bar, and the farmer who gives it orders. Drawn the same on iPhone, in MuleDrawing.swift.

/** What does not move: hills, a fence, the stable the mule comes from, the crate of carrots it goes to, and the field under the road. */
internal fun Crayon.countryside(edge: Float, reach: Float, low: Float) {
    fill(from(-edge, 8f) {
        to(-edge, -42f)
        curve(-edge * 0.6f, -98f, -edge * 0.3f, -66f, -edge * 0.1f, -40f)
        curve(edge * 0.25f, -112f, edge * 0.55f, -92f, edge * 0.72f, -46f)
        curve(edge * 0.82f, -66f, edge * 0.93f, -68f, edge, -58f)
        to(edge, 8f)
        close()
    }, shade(0.1f))
    // A mill on the hill, and a few trees
    fill(through(reach * 0.5f - 12, -72f, reach * 0.5f + 12, -72f, reach * 0.5f + 8, -112f, reach * 0.5f - 8, -112f), shade(0.24f))
    fill(through(reach * 0.5f - 11, -110f, reach * 0.5f, -124f, reach * 0.5f + 11, -110f), shade(0.36f))
    each(4) { tree ->
        val x = -reach * 0.56f + tree * 31
        val y = -62 + 7 * sin(tree * 2)
        line(x, y + 14, x, y, shade(0.26f), 4f)
        disc(x, y - 8, 11 - mod(tree, 2f) * 3, shade(0.22f))
    }
    // The fence
    for (rail in floatArrayOf(-36f, -22f)) { line(-reach + 70, rail, reach - 30, rail, shade(0.2f), 4f) }
    each(12) { post ->
        val x = -reach + 84 + post * (2 * reach - 128) / 11
        box(x - 4, -46f, x + 4, -4f, 2f, shade(0.27f))
    }
    // The stable
    box(-reach + 2, -48f, -reach + 64, -6f, 0f, shade(0.3f))
    fill(through(-reach - 6, -46f, -reach + 33, -76f, -reach + 72, -46f), shade(0.46f))
    box(-reach + 18, -38f, -reach + 48, -6f, 0f, ground)
    box(-reach + 18, -24f, -reach + 48, -6f, 0f, shade(0.42f))
    line(-reach + 20, -22f, -reach + 46, -8f, shade(0.3f), 3f)
    // The carrots
    each(3) { one -> carrot(reach - 41 + one * 13, -28 - mod(one, 2f) * 4, -10 + one * 10, 1f) }
    box(reach - 53, -30f, reach - 3, -6f, 2f, ground)
    for (plank in floatArrayOf(-27f, -15f)) { box(reach - 50, plank, reach - 6, plank + 9, 2f, shade(0.52f)) }
    // The field, its stones and its cabbages
    box(-edge, 14f, edge, low + 4, 0f, shade(0.07f))
    each(16) { stone ->
        val x = (mod(stone * 0.618f, 1f) * 2 - 1) * edge
        val y = 30 + mod(stone * 0.37f, 1f) * (low - 70)
        oval(x - 7 - mod(stone, 3f) * 3, y - 4, x + 7 + mod(stone, 3f) * 3, y + 4, shade(0.13f))
    }
    each(17) { one ->
        val x = (one - 8) * edge / 8
        disc(x - 11, low - 3, 15f, shade(0.16f))
        disc(x + 11, low - 3, 15f, shade(0.16f))
        disc(x, low - 7, 16f, shade(0.25f))
        arc(x, low - 7, 9f, 200f, 130f, shade(0.14f), 2.5f)
    }
}

/** Its wings turn slowly. */
internal fun Crayon.wings(x: Float) {
    each(4) { wing ->
        at(x, -114f, turn = time * 24 + wing * 90) {
            line(0f, 0f, 0f, -34f, shade(0.45f), 2.5f)
            box(1f, -33f, 9f, -9f, 1f, shade(0.34f))
        }
    }
    disc(x, -114f, 3.5f, shade(0.55f))
}

/** Its point is there, and its leaves that way. */
internal fun Crayon.carrot(x: Float, y: Float, turn: Float, size: Float) {
    at(x, y, turn = turn, wide = size, high = size) {
        each(3) { leaf -> line(0f, -15f, (leaf - 1) * 7, -26 + 2 * abs(leaf - 1), shade(0.6f), 4f) }
        val root = from(-6.5f, -14f) { curve(-6f, -4f, -2f, 8f, 0f, 13f); curve(2f, 8f, 6f, -4f, 6.5f, -14f); bend(0f, -20f, -6.5f, -14f); close() }
        trace(root, ground, 5f)
        fill(root, fill)
        line(-4f, -8f, 1f, -8f, ground.faded(0.4f), 2f)
        line(0f, -2f, 4f, -2f, ground.faded(0.4f), 2f)
    }
}

/**
 * It looks to the right, its feet on the road. [walked] is how far it went, [pace] how fast, below 0 when it goes back; [no] is how hard
 * it shakes its head, [cross] how much it was teased, and [eats] whether it has got there.
 */
internal fun Crayon.mule(x: Float, walked: Float, pace: Float, no: Float, cross: Float, eats: Boolean) {
    val hurry = min(1f, abs(pace))
    val back = min(1f, max(0f, -pace))
    val coat = shade(0.58f)
    val dark = shade(0.3f)
    val breath = sin(time * 2)
    val trot = abs(sin(walked * 0.11f)) * 5 * hurry
    val kick = cross * abs(sin(cross * 12))
    at(x, -8 - trot * 0.88f, wide = 0.88f, high = 0.88f) {
        // Its tail chases a fly
        val swish = 10 * sin(time * 3.1f) * max(0.25f, sin(time * 0.7f)) + 16 * back
        trace(from(-47f, -62f) { bend(-64f, -64f, -66 - swish * 0.4f, -40 + back * 10) }, coat, 6f)
        oval(-73 - swish * 0.5f, -44 + back * 10, -60 - swish * 0.5f, -18 + back * 10, dark)
        // The legs of the other side, then those of this one
        each(4) { leg ->
            val isNear = leg > 1.5f
            val isFront = mod(leg, 2f) == 1f
            val hip = either(isFront, 29f, -36f) + either(isNear, 5f, -4f)
            val swing = sin(walked * 0.11f + leg * 1.7f) * 13 * hurry
            val foot = hip + swing + back * 9 - either(isFront, 0f, kick * 30)
            val lift = max(0f, cos(walked * 0.11f + leg * 1.7f)) * 7 * hurry + either(isFront, 0f, kick * 20)
            val skin = pick(isNear, coat, shade(0.4f))
            trace(from(hip, -44f) { bend(hip + 3, -22f, foot, -5 - lift + trot) }, pick(isNear, ground, skin), either(isNear, 17f, 10f))
            trace(from(hip, -44f) { bend(hip + 3, -22f, foot, -5 - lift + trot) }, skin, 10f)
            box(foot - 7, -8 - lift + trot, foot + 7, -lift + trot, 3f, dark)
        }
        at(0f, -44f, turn = -5 * back + 3 * kick) {
            at(0f, 44f) {
                val trunk = from(-50f, -58f) {
                    curve(-46f, -86f, -14f, -72f, 8f, -74f)
                    curve(26f, -78f, 48f, -84f, 47f, -58f)
                    curve(46f, -36f, 20f, -28 - breath, -8f, -29 - breath)
                    curve(-36f, -30f, -54f, -36f, -50f, -58f)
                    close()
                }
                trace(trunk, ground, 7f)
                fill(trunk, coat)
                // What it carries: a blanket, and its fringe
                val blanket = from(-24f, -75f) { bend(-4f, -71f, 15f, -75f); to(17f, -46f); bend(-4f, -41f, -26f, -46f); close() }
                fill(blanket, fill)
                line(-22f, -66f, 14f, -66f, ground.faded(0.45f), 3f)
                line(-23f, -56f, 15f, -56f, ground.faded(0.45f), 3f)
                each(6) { thread -> line(-23 + thread * 7.6f, -44f, -23 + thread * 7.6f, -39f, fill, 3f) }
                // Its neck and its mane
                each(6) { tuft ->
                    val up = tuft / 5
                    disc(23 + up * 24, -80 - up * 38, 8f, dark)
                }
                val neck = from(22f, -66f) {
                    curve(32f, -82f, 40f, -100f, 48f, -122f)
                    to(70f, -106f)
                    curve(64f, -88f, 58f, -64f, 45f, -48f)
                    close()
                }
                fill(neck, coat)
                val chew = either(eats, 6 * sin(time * 15), 0f)
                at(58f, -113f, turn = 14 - 20 * back - 16 * cross + 11 * sin(time * 26) * no + either(eats, 42 + chew, 2 * breath)) { muleHead(back, no, cross, chew) }
            }
        }
    }
}

/** Around the top of its neck. It closes its eyes when it does not want to. */
private fun Crayon.muleHead(back: Float, no: Float, cross: Float, chew: Float) {
    val shout = max(back * 0.8f, cross)
    val dark = shade(0.3f)
    val pale = shade(0.9f)
    val twitch = 9 * sin(time * 21) * max(0f, sin(time * 1.3f) - 0.9f) * 10
    for (side in floatArrayOf(1f, 0f)) {
        at(-4 - side * -9, -15f, turn = -14 + side * 24 - 46 * max(back, cross) + twitch * side) {
            oval(-9f, -48f, 9f, 6f, ground)
            oval(-6f, -45f, 6f, 4f, pick(side == 1f, shade(0.42f), shade(0.58f)))
            oval(-3f, -38f, 3f, -6f, pick(side == 1f, dark, fill))
        }
    }
    // Its lower jaw, and its teeth
    at(14f, 10f, turn = 20 * shout + abs(chew) * 1.4f) {
        fill(from(-8f, -4f) { curve(0f, 12f, 26f, 16f, 36f, 10f); curve(40f, 4f, 34f, -2f, 26f, -2f); close() }, shade(0.75f))
        if (shout > 0.15f) { box(16f, -5f, 34f, 2f, 2f, ink) }
    }
    val skull = from(-15f, -8f) {
        curve(-10f, -22f, 12f, -20f, 24f, -10f)
        curve(36f, -3f, 52f, -2f, 54f, 8f)
        curve(55f, 18f, 42f, 20f, 30f, 17f)
        curve(14f, 15f, -4f, 20f, -14f, 8f)
        close()
    }
    trace(skull, ground, 6f)
    fill(skull, shade(0.58f))
    clip(29f, -30f, 60f, 30f) { fill(skull, pale) }
    disc(46f, 5f, 2.4f, dark)
    if (shout > 0.15f) { box(30f, 14f, 50f, 19f, 2f, ink) } else { trace(from(34f, 13f) { bend(42f, 16f, 50f, 12f) }, dark, 2.5f) }
    // A heavy eye under a stubborn brow
    disc(12f, -6f, 7.5f, ink)
    disc(14 + cross * 2, -5f, 3.4f, ground)
    val lid = -14 + 7 * max(no, 0.45f) + either(mod(time, 4.1f) < 0.14f, 8f, 0f) + 5 * no
    clip(3f, -15f, 21f, lid) { disc(12f, -6f, 8f, shade(0.42f)) }
    line(4f, lid, 20f, lid + 2, ground, 2.5f)
    // Its fringe
    each(3) { lock -> line(-4 + lock * 4, -18f, 3 + lock * 6, -12 + lock, dark, 5f) }
}

/** The dust it raises as it digs its heels in. */
internal fun Crayon.muleDust(x: Float, back: Float) {
    if (back < 0.05f) { return }
    each(5) { puff ->
        val way = mod(time * 2.3f + puff * 0.2f, 1f)
        disc(x + 44 + way * 34 - puff * 17, -12 - way * 15, 4 + way * 7, ink.faded(0.35f * back * (1 - way)))
    }
}

/**
 * The farmer, seen down to his belt; the middle of his head is at 0. He holds up what the keys say, [isMinusLeft] telling the side;
 * [turned] is what is left of the time he takes to turn them over, [shaky] how near he is to do it again.
 */
internal fun Crayon.farmer(low: Float, isMinusLeft: Boolean, turned: Float, shaky: Float, shout: Float, hop: Float, isLost: Boolean) {
    val breath = sin(time * 2.1f)
    // Shirt, then dungarees
    fill(from(-44f, low) { curve(-44f, 46f, -34f, 28 - breath, 0f, 28 - breath); curve(34f, 28 - breath, 44f, 46f, 44f, low); close() }, shade(0.48f))
    for (side in floatArrayOf(-1f, 1f)) {
        line(side * 20, 32f, side * 17, 62f, fill, 9f)
        val hand = 24 + 3 * sin(time * 2.1f + side) - 9 * shout
        val tremble = 5 * sin(time * 41 + side) * shaky
        trace(from(side * 37, 50f) { bend(side * 76, 66f, side * 80, hand) }, ground, 22f)
        trace(from(side * 37, 50f) { bend(side * 76, 66f, side * 80, hand) }, shade(0.48f), 15f)
        val isMinus = (side < 0) == isMinusLeft
        at(side * 80, hand, turn = side * 7 + tremble) {
            line(0f, 4f, 0f, -24f, shade(0.66f), 5f)
            at(0f, -42f, wide = abs(cos(turned * 3.1416f))) {
                disc(0f, 0f, 25f, ground)
                disc(0f, 0f, 21f, shade(0.92f))
                line(-9f, 0f, 9f, 0f, ground, 6f)
                if (!isMinus) { line(0f, -9f, 0f, 9f, ground, 6f) }
            }
            disc(0f, 3f, 9f, shade(0.82f))
        }
    }
    box(-25f, 54f, 25f, low, 5f, fill)
    box(-10f, 66f, 10f, 80f, 3f, ground.faded(0.3f))
    for (side in floatArrayOf(-1f, 1f)) { disc(side * 17, 61f, 3f, ground) }
    // His head, which looks from one sign to the other when it is too much
    at(either(isLost, 3 * sin(time * 5), 0f), -2 * shout, turn = either(isLost, 6 * sin(time * 5), 2 * breath)) {
        disc(0f, 2f, 30f, ground)
        for (side in floatArrayOf(-1f, 1f)) { disc(side * 25, 3f, 6f, shade(0.72f)) }
        disc(0f, 2f, 25f, shade(0.84f))
        for (side in floatArrayOf(-1f, 1f)) {
            disc(side * 9, -2f, 2.8f, ground)
            line(side * 14, -9 - 3 * shout, side * 5, -8 + 2 * shout, shade(0.4f), 3.5f)
        }
        oval(-7f, 16 - 2 * shout, 7f, 19 + 9 * shout, ground)
        fill(from(0f, 9f) {
            curve(8f, 7f, 20f, 10f, 23f, 19f)
            curve(14f, 21f, 5f, 19f, 0f, 14f)
            curve(-5f, 19f, -14f, 21f, -23f, 19f)
            curve(-20f, 10f, -8f, 7f, 0f, 9f)
            close()
        }, shade(0.4f))
        disc(0f, 7f, 6.5f, shade(0.68f))
        // His straw hat, which jumps
        at(0f, -12 - hop * 20, turn = 14 * sin(hop * 9) * hop) {
            oval(-44f, -7f, 44f, 8f, ground)
            oval(-41f, -5f, 41f, 6f, shade(0.72f))
            fill(from(-23f, -1f) { curve(-24f, -32f, 24f, -32f, 23f, -1f); close() }, shade(0.72f))
            line(-21f, -4f, 21f, -4f, fill, 6f)
        }
        if (isLost) {
            for (side in floatArrayOf(-1f, 1f)) {
                val way = mod(time * 1.4f + side * 0.25f, 1f)
                disc(side * (32 + way * 14), -14 - 14 * sin(way * 3.1416f) + way * 20, 4 * (1 - way * 0.5f), fill.faded(1 - way))
            }
        }
    }
}

/** The order on its way to an ear. */
internal fun Crayon.order(x: Float, y: Float, isMinus: Boolean, size: Float) {
    each(2) { coat ->
        val colour = pick(coat == 0f, ground, ink)
        val wide = (13 - coat * 6) * size
        line(x - 10 * size, y, x + 10 * size, y, colour, wide)
        if (!isMinus) { line(x, y - 10 * size, x, y + 10 * size, colour, wide) }
    }
}
