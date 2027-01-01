package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.RectF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

private val SHIRT = told("M -14 0 L 14 0 L 30 12 L 22 24 L 15 18 L 15 52 L -15 52 L -15 18 L -22 24 L -30 12 Z")
private val TROUSERS = told("M -15 0 L 15 0 L 19 58 L 5 58 L 0 20 L -5 58 L -19 58 Z")
private val LOST_SOCK = told("M -6 0 L 7 0 L 7 24 Q 8 32 16 33 Q 24 36 18 42 L 2 42 Q -6 40 -6 30 Z")

/** The line, and a tiled floor. */
internal fun Canvas.laundry(scene: Scene) {
    val edges = scene.edges
    val far = scene.shade(0.16f)
    drawPath(from(-170f, edges.top + 6) { quadTo(130f, edges.top + 52, edges.right, edges.top + 2) }, scene.line(far, 3f))
    drawRect(edges.left, FLOOR, edges.right, edges.bottom, scene.solid(scene.shade(0.1f)))
    var x = edges.left
    while (x < edges.right) {
        drawLine(x, FLOOR, x * 1.25f, edges.bottom, scene.line(scene.ground, 2.5f))
        x += 58
    }
}

private const val FLOOR = 158f

/** What moves a little on the line. */
internal fun Canvas.drying(scene: Scene) {
    val edges = scene.edges
    val far = scene.shade(0.16f)
    for ((index, hung) in listOf(Triple(SHIRT, 98f, 29f), Triple(TROUSERS, 190f, 27f), Triple(LOST_SOCK, 268f, 20f), Triple(SHIRT, 340f, 12f)).withIndex()) {
        val (shape, x, y) = hung
        withTranslation(x, edges.top + y) {
            rotate(sin(scene.time * 1.3f + index) * 4)
            drawPath(shape, scene.solid(far))
            for (side in listOf(-1, 1)) drawLine(side * 9f, -5f, side * 9f, 5f, scene.line(scene.shade(0.3f), 4f))
        }
    }
}

/** Open on the right, where its door hangs; one of its lamps is lit for each sock that is in. */
internal fun Canvas.machine(scene: Scene, box: RectF, gateTop: Float, gateBottom: Float, x: Float, y: Float, washing: Float, home: Int, count: Int) {
    val body = scene.shade(0.34f)
    drawRoundRect(box.left - 4, box.top - 4, box.right + 4, box.bottom + 4, 16f, 16f, scene.solid(scene.ground))
    drawRoundRect(box, 14f, 14f, scene.solid(body))
    for (side in listOf(box.left + 22, box.right - 22)) drawRoundRect(side - 13, box.bottom - 2, side + 13, box.bottom + 9, 4f, 4f, scene.solid(scene.shade(0.22f)))
    // The drum, and the way in
    drawCircle(x, y, 88f, scene.solid(scene.shade(0.62f)))
    drawCircle(x, y, 80f, scene.solid(scene.ground))
    if (washing == 0f) {
        drawRect(x + 40, gateTop, box.right + 6, gateBottom, scene.solid(scene.ground))
        for (edge in listOf(gateTop, gateBottom)) drawLine(x + 52, edge, box.right, edge, scene.line(scene.shade(0.62f), 8f))
    }
    drawCircle(x, y, 78f, scene.solid(scene.shade(0.1f)))
    withRotation(washing.coerceAtLeast(0f) * 300, x, y) {
        for (ring in 1..2) for (hole in 0 until ring * 7) {
            val turn = hole * 2 * PI.toFloat() / (ring * 7)
            drawCircle(x + ring * 31 * cos(turn), y + ring * 31 * sin(turn), 3f, scene.solid(scene.shade(0.22f)))
        }
    }
    if (washing > 0) {
        drawCircle(x, y, 84f, scene.line(scene.shade(0.8f), 7f))
    } else {
        // The door, seen almost from its edge
        drawOval(box.right + 2, gateTop - 76, box.right + 26, gateTop + 6, scene.solid(scene.ground))
        drawOval(box.right + 5, gateTop - 72, box.right + 23, gateTop + 2, scene.solid(scene.shade(0.25f)))
        drawOval(box.right + 5, gateTop - 72, box.right + 23, gateTop + 2, scene.line(scene.shade(0.8f), 5f))
    }
    drawCircle(box.left + 24, box.top + 20, 11f, scene.solid(scene.shade(0.8f)))
    withRotation(-60 + home * 50f + washing * 200, box.left + 24, box.top + 20) { drawLine(box.left + 24, box.top + 20, box.left + 24, box.top + 12, scene.line(scene.ground, 3.5f)) }
    for (lamp in 0 until count) drawCircle(box.right - 20 - (count - 1 - lamp) * 17f, box.top + 20, 5f, scene.solid(if (lamp < home) scene.fill else scene.shade(0.16f)))
}

/** Half way up the drum, with foam. */
internal fun Canvas.water(scene: Scene, x: Float, y: Float, washing: Float) {
    val high = (washing * 4).coerceAtMost(1f) * 90
    withTranslation(x, y) {
        val wave = from(-76f, 78 - high) { for (step in 1..8) quadTo(-76f + step * 19 - 9.5f, 78 - high + (if (step % 2 == 0) 9 else -9) * sin(scene.time * 9), -76f + step * 19, 78 - high); lineTo(76f, 90f); lineTo(-76f, 90f); close() }
        save()
        clipPath(Path().apply { addCircle(0f, 0f, 78f, Path.Direction.CW) })
        drawPath(wave, scene.solid(scene.fill.faded(0.55f)))
        for (bubble in 0..8) drawCircle(sin(bubble * 2.4f + scene.time) * 62, 74 - high + sin(bubble * 1.7f + scene.time * 3) * 12, 4f + bubble % 3 * 2, scene.solid(scene.ink.faded(0.8f)))
        restore()
    }
}

/** Two of a kind, one rolled into the other: with stripes, dots or a heel of its own, it rolls as it goes. */
internal fun Canvas.sock(scene: Scene, x: Float, y: Float, radius: Float, colour: Int, kind: Int, turn: Float) {
    drawCircle(x, y, radius, scene.solid(colour))
    val mark = if (colour == scene.ink) scene.shade(0.55f) else scene.onFill
    withRotation(turn * 57.3f, x, y) {
        when (kind % 3) {
            0 -> for (bow in listOf(-11f, 11f)) drawPath(from(x - 16, y + bow) { quadTo(x, y + bow * 1.5f, x + 16, y + bow) }, scene.line(mark, 3.5f))
            1 -> for (dot in 0..4) drawCircle(x + 14 * cos(dot * 1.257f), y + 14 * sin(dot * 1.257f), 2.8f, scene.solid(mark))
            else -> for (bow in listOf(-9f, 0f, 9f)) drawLine(x - 17, y + bow, x + 17, y + bow, scene.line(mark, 2.5f))
        }
        // The one that holds the other
        drawPath(from(x - 9, y - radius + 2) { quadTo(x, y - radius - 9, x + 9, y - radius + 2) }, scene.line(scene.ground, 9f))
        drawPath(from(x - 9, y - radius + 2) { quadTo(x, y - radius - 9, x + 9, y - radius + 2) }, scene.line(colour, 5f))
    }
    // A face that stays the right way up
    drawOval(x - 14.5f, y - 11, x + 14.5f, y + 8, scene.solid(colour))
}
