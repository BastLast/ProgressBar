package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.sin

private val SHOULDERS = told("M -62 6 C -60 -34 -40 -46 -18 -48 L 18 -48 C 40 -46 60 -34 62 6 Z")
private val SHIRT = told("M -16 -52 L 16 -52 L 0 -14 Z")
private val TIE = told("M 0 -44 L 15 -54 L 15 -33 Z M 0 -44 L -15 -54 L -15 -33 Z")
private val FACE = told("M -25 -106 C -28 -70 -18 -52 0 -52 C 18 -52 28 -70 25 -106 Z")
private val QUIFF = told("M -28 -92 C -36 -124 -8 -134 12 -130 C 34 -128 36 -110 27 -94 C 24 -108 8 -112 -8 -110 C -20 -110 -26 -102 -28 -92 Z")
private val GRIN = told("M -15 -75 Q 0 -70 15 -75 Q 12 -58 0 -58 Q -12 -58 -15 -75 Z")
private val GLOVE = told("M 0 -9 L 22 -8 Q 28 -5 22 -1 L 12 0 Q 16 4 12 7 L 0 10 Z")

/** Printed in two colours: he points at the button, and has all his teeth. */
internal fun Canvas.salesman(scene: Scene, x: Float, low: Float, isWorried: Boolean, isGlad: Boolean) = withTranslation(x, low - 14) {
    val dark = scene.ground
    drawPath(SHOULDERS, scene.solid(scene.shade(0.42f)))
    drawPath(SHIRT, scene.solid(scene.ink))
    drawPath(TIE, scene.solid(scene.fill))
    drawPath(FACE, scene.line(dark, 4f))
    drawPath(FACE, scene.solid(scene.ink))
    drawPath(QUIFF, scene.solid(dark))
    for (side in listOf(-1f, 1f)) {
        if (isGlad) drawPath(from(side * 10 - 6, -90f) { quadTo(side * 10, -98f, side * 10 + 6, -90f) }, scene.line(dark, 3.5f))
        else drawCircle(side * 10 + if (isWorried) 2 else 1, -91f, if (isWorried) 4f else 3.2f, scene.solid(dark))
        drawLine(side * 10 - 5, if (isWorried) -101f - side * 2 else -99f, side * 10 + 5, if (isWorried) -101f + side * 2 else -99f, scene.line(dark, 3f))
    }
    if (isWorried) {
        drawPath(from(-9f, -64f) { quadTo(-4f, -70f, 0f, -65f); quadTo(4f, -60f, 9f, -66f) }, scene.line(dark, 3.5f))
    } else {
        drawPath(GRIN, scene.solid(dark))
        drawPath(from(-12f, -73f) { quadTo(0f, -69f, 12f, -73f); lineTo(11f, -67f); quadTo(0f, -64f, -11f, -67f); close() }, scene.solid(scene.ink))
    }
    // The sleeve, then the finger
    val up = if (isGlad) abs(sin(scene.time * 12)) * 6 else 0f
    drawLine(44f, -24f, 82f, -42f - up, scene.line(dark, 27f))
    drawLine(44f, -24f, 82f, -42f - up, scene.line(scene.shade(0.42f), 22f))
    withTranslation(90f, -46f - up) {
        rotate(-16f)
        scale(1.35f, 1.35f)
        drawPath(GLOVE, scene.line(dark, 4f))
        drawPath(GLOVE, scene.solid(scene.ink))
    }
}

/** What the poster was hiding: bricks, and the bar as a sign of light. */
internal fun Canvas.wallOfBricks(scene: Scene) {
    val edges = scene.edges
    drawRect(edges, scene.solid(scene.shade(0.17f)))
    var y = edges.top - 6
    var row = 0
    while (y < edges.bottom) {
        drawLine(edges.left, y, edges.right, y, scene.line(scene.shade(0.07f), 3f))
        var x = edges.left - 30 + row % 2 * 30
        while (x < edges.right) {
            drawLine(x, y, x, y + 25, scene.line(scene.shade(0.07f), 3f))
            x += 60
        }
        y += 25
        row++
    }
    for (halo in 1..4) drawLine(-scene.reach, 0f, scene.reach, 0f, scene.line(scene.fill.faded(0.13f), 18f + halo * 13))
}
