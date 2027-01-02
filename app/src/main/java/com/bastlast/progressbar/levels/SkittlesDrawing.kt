package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

// The skittles of RollingBall, who play table tennis in PingPong. Drawn the same on iPhone, in SkittlesDrawing.swift.

/** One of them, from its feet: it looks at the ball, and opens its eyes wide when it is afraid. */
internal fun Crayon.skittle(x: Float, y: Float, size: Float, turn: Float, look: Float, fear: Float, seen: Float) {
    at(x, y, turn = turn, wide = size, high = size) {
        fill(from(-9f, 0f) {
            curve(-20f, -22f, -15f, -36f, -7f, -48f)
            curve(-5f, -54f, -11f, -58f, -10f, -66f)
            curve(-8f, -78f, 8f, -78f, 10f, -66f)
            curve(11f, -58f, 5f, -54f, 7f, -48f)
            curve(15f, -36f, 20f, -22f, 9f, 0f)
            close()
        }, ink.faded(seen))
        line(-6f, -48f, 6f, -48f, fill.faded(seen), 5f)
        for (side in floatArrayOf(-1f, 1f)) {
            disc(side * 4 + look * 2.5f, -66f, 1.8f + fear, ground.faded(seen))
        }
    }
}

/** The lane, which is the bar on its beam, and its arrows, that way. */
internal fun Crayon.lane(reach: Float, y: Float, way: Float) {
    box(-reach - 10, y + 2, reach + 10, y + 30, 8f, shade(0.24f))
    for (side in floatArrayOf(-1f, 1f)) { line(side * (reach - 40), y + 30, side * (reach - 30), y + 66, shade(0.24f), 8f) }
    each(3) { mark ->
        val x = (mark - 1) * 26
        trace(through(x - way * 5, y + 14, x + way * 3, y + 19.5f, x - way * 5, y + 25, isClosed = false), shade(0.6f), 3f)
    }
}

/** A bowling ball, turned by what it has rolled. */
internal fun Crayon.bowl(x: Float, y: Float, radius: Float, turn: Float) {
    at(x, y, turn = turn) {
        disc(0f, 0f, radius, fill)
        arc(0f, 0f, radius - 6, 200f, 50f, ink.faded(0.5f), 3f)
        disc(-4f, -6f, 2.8f, onFill)
        disc(5f, -7f, 2.8f, onFill)
        disc(1f, 2f, 2.8f, onFill)
    }
}

/** What flies from a shock. */
internal fun Crayon.shock(x: Float, y: Float, age: Float) {
    each(6) { ray ->
        val way = ray * PI.toFloat() / 3 + 0.4f
        val (near, far) = 14 + age * 90 to 24 + age * 150
        line(x + near * cos(way), y + near * sin(way), x + far * cos(way), y + far * sin(way), ink.faded(1 - age * 4), 3.5f)
    }
}

/** The table, which is the bar, with its net. */
internal fun Crayon.tennisTable(reach: Float, y: Float, floor: Float) {
    line(-reach - 90, floor, reach + 90, floor, shade(0.3f), 3f)
    for (side in floatArrayOf(-1f, 1f)) { line(side * (reach - 46), y + 12, side * (reach - 30), floor - 3, shade(0.3f), 8f) }
    line(-reach + 40, y + 46, reach - 40, y + 46, shade(0.2f), 4f)
    box(-reach - 6, y - 2, reach + 6, y + 16, 6f, shade(0.3f))
    // The net
    each(4) { row -> line(-9f, y - 12 - row * 7, 9f, y - 12 - row * 7, shade(0.45f), 1.6f) }
    each(3) { column -> line(-8 + column * 8, y - 8, -8 + column * 8, y - 34, shade(0.45f), 1.6f) }
    line(-10f, y - 36, 10f, y - 36, shade(0.8f), 4f)
}

/** One who plays, on that side of the table: it holds its bat there, and swings it; it jumps for joy at the end. */
internal fun Crayon.player(side: Float, x: Float, floor: Float, batX: Float, batY: Float, swing: Float, look: Float, lit: Float, glad: Float) {
    val jump = glad * abs(sin(time * 11 + side)) * 16
    skittle(x, floor - 2 - jump, 1.75f, side * 3 + sin(time * 2.2f + side) * 1.5f - side * swing * 9, look, 0f, 1f)
    val (handX, handY) = batX + side * 12 to batY + 14 - jump - glad * 40
    line(x - side * 12, floor - 66 - jump, handX, handY, ground, 10f)
    line(x - side * 12, floor - 66 - jump, handX, handY, shade(0.75f), 5.5f)
    at(batX, batY - jump - glad * 40, turn = -side * (28 + 62 * swing)) {
        line(0f, 12f, 0f, 26f, shade(0.5f), 6f)
        if (lit > 0) ring(0f, 0f, 20 + 3 * sin(time * 20), ink.faded(lit), 3f)
        oval(-14f, -15f, 14f, 15f, fill)
        line(-9f, 12f, 9f, 12f, onFill.faded(0.4f), 3f)
    }
}

/** Where the ball is between two bats: over the net, once on the table, and up again. */
internal fun Crayon.tennisBall(fromX: Float, toX: Float, high: Float, table: Float, way: Float) {
    val bounce = 0.66f
    val first = min(1f, way / bounce)
    val second = max(0f, (way - bounce) / (1 - bounce))
    val deep = table - 16 - high
    val falling = high + deep * first - 62 * sin(first * PI.toFloat())
    val rising = high + deep * (1 - second) - 22 * sin(second * PI.toFloat())
    val y = either(second > 0, rising, falling)
    val x = fromX + (toX - fromX) * way
    if (second > 0 && second < 0.5f) ring(fromX + (toX - fromX) * bounce, table - 9, 6 + 40 * second, ink.faded(0.6f - second), 2f)
    each(4) { trail -> disc(x - (toX - fromX) * 0.018f * (trail + 1), y, 7 - trail * 1.3f, ink.faded(0.3f - trail * 0.07f)) }
    disc(x, y, 8.5f, ink)
}
