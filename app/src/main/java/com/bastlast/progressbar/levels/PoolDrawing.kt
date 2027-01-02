package com.bastlast.progressbar.levels

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The pool of SwappedDigits, whose water is the bar, and its bathers. Drawn the same on iPhone, in PoolDrawing.swift.

/** What does not move: the tiles of the floor, the parasol, the towel, and the tower the digits dive from, whose [board] is that high. */
internal fun Crayon.poolside(edge: Float, low: Float, board: Float) {
    box(-edge, 150f, edge, low + 4, 0f, shade(0.09f))
    line(-edge, 150f, edge, 150f, shade(0.24f), 3f)
    line(-edge, 184f, edge, 184f, shade(0.16f), 2f)
    each(13) { tile ->
        val x = (tile - 6) * 78
        line(x * 0.9f, 152f, x, 183f, shade(0.16f), 2f)
        line(x + 42, 185f, x * 1.2f + 48, low, shade(0.16f), 2f)
    }
    // The parasol, in the back
    line(238f, -104f, 238f, 150f, shade(0.34f), 5f)
    each(5) { part ->
        val x = 178 + part * 24
        fill(from(238f, -116f) {
            bend(x + 4 - (2 - part) * 8, -106f, x, -70f)
            bend(x + 12, -62f, x + 24, -70f)
            bend(x + 20 - (2 - part) * 8, -106f, 238f, -116f)
            close()
        }, pick(mod(part, 2f) == 0f, fill, shade(0.8f)))
    }
    disc(238f, -117f, 4f, shade(0.5f))
    // The tower, its board and its steps
    for (side in floatArrayOf(-1f, 1f)) { line(side * 66, board + 5, side * 66, 150f, shade(0.4f), 7f) }
    line(96f, board + 5, 96f, 150f, shade(0.4f), 5f)
    each(14) { rung -> if (146 - rung * 20 > board + 12) { line(66f, 146 - rung * 20, 96f, 146 - rung * 20, shade(0.4f), 4f) } }
    box(-108f, board, 108f, board + 9, 4f, shade(0.62f))
    // A towel, and slippers that wait
    fill(through(-262f, 176f, -168f, 176f, -184f, 206f, -282f, 206f), shade(0.3f))
    each(3) { stripe -> fill(through(-250 + stripe * 30, 176f, -240 + stripe * 30, 176f, -258 + stripe * 31, 206f, -269 + stripe * 31, 206f), shade(0.5f)) }
    each(4) { shoe ->
        val x = 130 + shoe * 15 + either(shoe > 1, 14f, 0f)
        val y = 178 + 3 * sin(shoe * 2.3f)
        oval(x - 5, y, x + 5, y + 19, pick(shoe > 1, fill, shade(0.75f)))
        line(x - 4, y + 8, x, y + 4, ground, 2.5f)
        line(x + 4, y + 8, x, y + 4, ground, 2.5f)
    }
}

/** He sees to it that all goes well; he is asleep. */
internal fun Crayon.lifeguard(x: Float) {
    val breath = sin(time * 1.7f)
    for (side in floatArrayOf(-1f, 1f)) { line(x + side * 17, -44f, x + side * 27, 150f, shade(0.4f), 5f) }
    each(4) { rung -> line(x - 20 - rung * 2, -24 + rung * 40, x + 20 + rung * 2, -24 + rung * 40, shade(0.4f), 4f) }
    box(x - 28, -50f, x + 28, -42f, 3f, shade(0.55f))
    line(x - 24, -50f, x - 26, -84f, shade(0.55f), 5f)
    // His legs hang, his arms are crossed, his head nods
    for (side in floatArrayOf(-1f, 1f)) {
        trace(from(x + 2 + side * 6, -54f) { bend(x + 24 + side * 5, -58f, x + 22 + side * 6, -30f) }, ground, 11f)
        trace(from(x + 2 + side * 6, -54f) { bend(x + 24 + side * 5, -58f, x + 22 + side * 6, -30f) }, shade(0.8f), 7f)
    }
    fill(from(x - 17, -50f) {
        curve(x - 21, -92 - breath, x + 15, -92 - breath, x + 13, -50f)
        close()
    }, fill)
    line(x - 8, -70f, x + 10, -66f, ground, 11f)
    line(x - 8, -70f, x + 10, -66f, shade(0.8f), 7f)
    at(x + 2, -90 - breath, turn = 12 + 5 * breath) {
        disc(0f, 0f, 15f, ground)
        disc(0f, 0f, 12f, shade(0.88f))
        box(1f, -4f, 6f, 1.5f, 2f, ground)
        box(7.5f, -4f, 12.5f, 1.5f, 2f, ground)
        line(-10f, -3f, 8f, -3f, ground, 2f)
        oval(6f, 4f, 9 + breath, 7 + breath, ground)
        fill(from(-13f, -5f) { curve(-13f, -19f, 11f, -19f, 12f, -7f); close() }, ink)
        line(4f, -7f, 19f, -6f, ink, 4f)
    }
}

/** Where the water ends, and how steep it is there: a pool that is full has a wall instead. */
private fun Crayon.slant(full: Float): Float = 34 * min(1f, (1 - full) * 7)

/** Seen from the side. Of what moves, [rolled] is how far it has gone, on wheels if it has some. */
internal fun Crayon.pool(reach: Float, rolled: Float, isOnWheels: Boolean) {
    if (isOnWheels) {
        each(4) { wheel ->
            val x = (wheel - 1.5f) * reach * 0.56f
            fill(through(x - 16, 82f, x + 16, 82f, x + 5, 132f, x - 5, 132f), shade(0.34f))
            at(x, 132f, turn = rolled / 17 * 57.3f) {
                disc(0f, 0f, 17f, shade(0.55f))
                disc(0f, 0f, 11f, shade(0.16f))
                line(-10f, 0f, 10f, 0f, shade(0.55f), 4f)
                line(0f, -10f, 0f, 10f, shade(0.55f), 4f)
            }
        }
    } else {
        each(6) { foot -> box((foot - 2.5f) * reach * 0.36f - 7, 80f, (foot - 2.5f) * reach * 0.36f + 7, 150f, 2f, shade(0.28f)) }
    }
    box(-reach - 15, 0f, reach + 15, 88f, 12f, shade(0.34f))
    for (side in floatArrayOf(-1f, 1f)) { box(side * (reach + 10) - 5, -18f, side * (reach + 10) + 5, 40f, 5f, shade(0.34f)) }
    box(-reach - 5, -2f, reach + 5, 78f, 6f, shade(0.16f))
    each(3) { row -> line(-reach - 4, 24 + row * 18, reach + 4, 24 + row * 18, ground.faded(0.5f), 2f) }
    each(25) { tile -> line((tile - 12) * reach / 12.3f, 9f, (tile - 12) * reach / 12.3f, 77f, ground.faded(0.5f), 2f) }
}

/** Over who is in it, up to where it stands; its front rolls over, in [foam]. */
internal fun Crayon.water(reach: Float, full: Float, foam: Int) {
    val front = -reach + 2 * reach * full
    val slant = slant(full)
    val swell = 3 * sin(time * 2.4f) * min(1f, slant / 20)
    val body = from(-reach - 5, 0f) {
        to(front + 5 - min(5f, slant), 0f)
        curve(front + 5 - slant * 0.1f, 26f, front + 5 - slant * 0.8f + swell, 34f, front + 5 - slant + swell, 76f)
        to(-reach - 5, 76f)
        close()
    }
    fill(body, fill.faded(0.46f))
    // Small waves, seen through it
    each(7) { ray ->
        val x = -reach + 40 + mod(ray * 109 + time * 7, 2 * reach - 60)
        if (x < front - 50) { line(x, 62 - mod(ray, 3f) * 13, x + 22, 62 - mod(ray, 3f) * 13, ink.faded(0.28f), 2.5f) }
    }
    if (slant > 4) {
        each(8) { drop ->
            val along = drop / 7
            disc(front + 4 - slant * power(along, 0.8f) + swell * along, 12 + along * 59, 6 - mod(drop, 3f) * 1.4f + 0.9f * sin(time * 5 + drop * 2), foam)
        }
    }
}

/** Somebody in the water, which is over the chin: [kind] is how they enjoy it, [seen] how much of them is out, [up] how far they jump. */
internal fun Crayon.swimmer(x: Float, kind: Float, seen: Float, up: Float) {
    val bob = 1.8f * sin(time * 2.6f + kind * 1.9f) + (1 - seen) * 34 - up
    val kick = sin(time * 7 + kind * 2)
    val skin = shade(0.72f + 0.1f * mod(kind, 3f))
    if (mod(kind, 5f) == 2f) {
        // Upside down
        for (side in floatArrayOf(-1f, 1f)) {
            line(x + side * 5, 14 + bob, x + side * (7 + kick * 2), -18 + bob, ground, 12f)
            line(x + side * 5, 14 + bob, x + side * (7 + kick * 2), -18 + bob, skin, 8f)
            oval(x + side * (10 + kick * 2) - 7, -24 + bob, x + side * (10 + kick * 2) + 7, -16 + bob, skin)
        }
        box(x - 9, 12 + bob, x + 9, 42 + bob, 6f, skin)
        box(x - 10, 11 + bob, x + 10, 24 + bob, 4f, ink)
        line(x - 8, 38 + bob, x - 17, 54 + bob, skin, 6f)
        line(x + 8, 38 + bob, x + 17, 54 + bob, skin, 6f)
        disc(x, 50 + bob, 8f, skin)
        return
    }
    for (side in floatArrayOf(-1f, 1f)) {
        line(x + side * 4, 36 + bob, x + side * 6 + kick * side * 4, 57 + bob, skin, 7f)
        trace(from(x + side * 8, 12 + bob) { bend(x + side * 20, 12 + bob, x + side * 17, 5 + bob - kick * side * 3) }, skin, 6f)
    }
    box(x - 9, 8 + bob, x + 9, 32 + bob, 6f, skin)
    box(x - 9, 24 + bob, x + 9, 38 + bob, 4f, pick(mod(kind, 2f) == 0f, ink, shade(0.4f)))
    disc(x, -14 + bob, 14f, ground)
    disc(x, -14 + bob, 11f, skin)
    fill(from(x - 12, -16 + bob) { curve(x - 12, -32 + bob, x + 12, -32 + bob, x + 12, -16 + bob); close() }, pick(mod(kind, 3f) == 0f, fill, pick(mod(kind, 3f) == 1f, ink, shade(0.45f))))
    for (side in floatArrayOf(-1f, 1f)) { disc(x + side * 4, -12 + bob, 1.9f, ground) }
    if (mod(kind, 5f) == 3f) { trace(from(x + 7, -2 + bob) { bend(x + 17, 0 + bob, x + 16, -26 + bob) }, fill, 4f) }
}

/** A rubber duck, its beak on the bottom until the water comes. */
internal fun Crayon.duck(x: Float, afloat: Float, up: Float) {
    at(x, 61 - 67 * afloat - up + 1.8f * sin(time * 2.3f) * afloat, turn = 27 * (1 - afloat) + 7 * sin(time * 1.7f) * afloat) {
        fill(through(-19f, 2f, -27f, -13f, -8f, -6f), fill)
        oval(-20f, -8f, 19f, 12f, fill)
        disc(10f, -14f, 11f, fill)
        fill(through(19f, -17f, 29f, -12f, 19f, -9f), ink)
        disc(13f, -17f, 2.2f, ground)
        arc(-2f, 1f, 7f, 10f, 150f, ground.faded(0.5f), 2.5f)
    }
}

/** The one free place: a rubber ring, which lies on the bottom until the water comes. */
internal fun Crayon.rubberRing(x: Float, afloat: Float, isBehind: Boolean) {
    val y = -4 + (1 - afloat) * 66 + 1.5f * sin(time * 2.6f) * afloat
    at(x, y, turn = 4 * sin(time * 1.9f) * afloat) {
        if (isBehind) {
            oval(-23f, -13f, 23f, 5f, ground)
            oval(-20f, -10f, 20f, 2f, shade(0.7f))
            oval(-11f, -7f, 11f, -1f, ground)
        } else {
            val front = from(-20f, -4f) {
                curve(-20f, 13f, 20f, 13f, 20f, -4f)
                curve(16f, 3f, -16f, 3f, -20f, -4f)
                close()
            }
            trace(front, ground, 5f)
            fill(front, ink)
            clip(-5f, -3f, 5f, 12f) { fill(front, fill) }
        }
    }
}

/**
 * A digit that came to bathe, in its cap and its goggles: it looks at the other one, [look] being from -1 to 1. Its feet
 * hang as it is [held].
 */
internal fun Crayon.bather(digit: String, look: Float, down: Float, held: Float, body: Int, cap: Int) {
    val shiver = sin(time * 19) * max(0f, sin(time * 0.9f + look)) * 0.7f * (1 - held)
    val tap = max(0f, sin(time * 6 - look)) * max(0f, sin(time * 1.1f + look * 1.6f)) * (1 - held)
    for (side in floatArrayOf(-1f, 1f)) {
        val swing = sin(time * 11 + side) * 7 * held
        val lift = either(side * look > 0, tap * 4, 0f)
        line(side * 11, 32f, side * 12 + swing, 44 - lift + held * 8, body, 6f)
        oval(side * 15 - 9 + swing, 41 - lift + held * 8, side * 15 + 9 + swing, 49 - lift + held * 8, body)
    }
    at(shiver, 0f, turn = look * 3 * sin(time * 1.3f)) {
        write(digit, 0f, 0f, 100f, body)
        val hood = from(-25f, -29f) { curve(-27f, -60f, 27f, -60f, 25f, -29f); bend(0f, -37f, -25f, -29f); close() }
        trace(hood, ground, 6f)
        fill(hood, cap)
        line(-15f, -43f, 15f, -43f, ground.faded(0.35f), 3f)
        val isShut = mod(time + look * 1.3f, 3.7f) < 0.13f
        line(-23f, -26f, 23f, -26f, ground, 5f)
        for (side in floatArrayOf(-1f, 1f)) {
            disc(side * 10.5f, -26f, 11f, ground)
            disc(side * 10.5f, -26f, 8.7f, cap)
            disc(side * 10.5f, -26f, 6.3f, pick(isShut, shade(0.55f), shade(1f)))
            if (!isShut) { disc(side * 10.5f + look * 2.6f, -26 + down * 2.6f, 3.2f, ground) }
        }
    }
}

/** What a dive throws up, [age] seconds ago. */
internal fun Crayon.splash(x: Float, age: Float, foam: Int) {
    val left = 1 - age / 0.8f
    if (left <= 0) { return }
    each(3) { jet ->
        val lean = (jet - 1) * 24
        val high = (92 - 30 * abs(jet - 1)) * sin(min(1f, age * 2.2f) * 3.14f)
        fill(from(x - 15 + lean * 0.5f, -4f) {
            bend(x + lean * 0.6f, -high * 0.5f, x + lean * 1.5f, -6 - high)
            bend(x + lean * 0.9f + 6, -high * 0.5f, x + 15 + lean * 0.5f, -4f)
            close()
        }, pick(jet == 1f, foam, fill))
    }
    each(14) { drop ->
        val way = (drop - 6.5f) * 21
        disc(x + way * age * 1.7f, -8 - age * (330 - abs(way) * 1.2f - mod(drop, 3f) * 50) + 520 * age * age, 5.5f - mod(drop, 3f) * 1.3f, pick(mod(drop, 2f) == 0f, foam, fill))
    }
}
