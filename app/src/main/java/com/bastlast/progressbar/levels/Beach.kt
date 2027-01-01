package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.sin

private val DUNES = told("M -700 0 C -560 -60 -430 -50 -330 -18 C -260 4 -200 -10 -150 0 L 150 0 C 220 -36 300 -44 380 -14 C 480 20 600 -50 700 0 L 700 300 L -700 300 Z")
private val PYRAMID = told("M 176 0 L 262 -92 L 348 0 Z")
private val PYRAMID_SHADE = told("M 262 -92 L 348 0 L 284 0 Z")
private val CACTUS = told("M 0 0 L 0 -66 M 0 -26 L -20 -26 L -20 -46 M 0 -36 L 18 -36 L 18 -56")
private val CANOPY = told("M -25 0 C -24 -24 24 -24 25 0 Q 17 -5 8 0 Q 0 -5 -8 0 Q -17 -5 -25 0 Z")
private val CANOPY_STRIPE = told("M -8 0 C -8 -12 -4 -18 0 -18 C 4 -18 8 -12 8 0 Q 0 -5 -8 0 Z")

/** Far behind, under a sun that burns. */
internal fun Canvas.desert(scene: Scene) {
    val edges = scene.edges
    val floor = edges.bottom - 46
    withTranslation(-245f, 66f) {
        for (ray in 0 until 12) withRotation(ray * 30f + scene.time * 6) { drawLine(30f, 0f, 38f + sin(scene.time * 2 + ray) * 2, 0f, scene.line(scene.shade(0.2f), 5f)) }
        drawCircle(0f, 0f, 21f, scene.solid(scene.shade(0.2f)))
    }
    withTranslation(0f, floor) {
        drawPath(PYRAMID, scene.solid(scene.shade(0.17f)))
        drawPath(PYRAMID_SHADE, scene.solid(scene.shade(0.11f)))
        drawPath(DUNES, scene.solid(scene.shade(0.14f)))
        for ((x, size) in listOf(-318f to 1f, -176f to 0.7f)) withTranslation(x, 6f) {
            scale(size, size)
            drawPath(CACTUS, scene.line(scene.shade(0.26f), 11f))
        }
    }
}

/** Two boards and two posts of turned wood. */
internal fun Canvas.frame(scene: Scene) {
    val wood = scene.shade(0.42f)
    for (side in listOf(-1, 1)) {
        drawLine(side * 84f, -80f, side * 84f, 80f, scene.line(wood, 7f))
        for (knob in listOf(-52f, 0f, 52f)) drawCircle(side * 84f, knob, 7f, scene.solid(wood))
        drawRoundRect(-100f, side * 91f - 8, 100f, side * 91f + 8, 7f, 7f, scene.solid(scene.ground))
        drawRoundRect(-98f, side * 91f - 6, 98f, side * 91f + 6, 6f, 6f, scene.solid(scene.shade(0.55f)))
    }
}

private fun Canvas.parasol(scene: Scene, lean: Float, high: Float = 31f) = withRotation(lean) {
    drawLine(0f, 2f, 0f, -high - 3, scene.line(scene.ground, 6f))
    drawLine(0f, 2f, 0f, -high - 3, scene.line(scene.shade(0.6f), 3f))
    withTranslation(0f, -high) {
        drawPath(CANOPY, scene.line(scene.ground, 5f))
        drawPath(CANOPY, scene.solid(scene.ink))
        drawPath(CANOPY_STRIPE, scene.solid(scene.shade(0.45f)))
        drawCircle(0f, -19f, 2.5f, scene.solid(scene.ink))
    }
}

private fun Canvas.head(scene: Scene, x: Float, y: Float, isScared: Boolean) {
    drawCircle(x, y, 9.5f, scene.solid(scene.ground))
    drawCircle(x, y, 7.5f, scene.solid(scene.ink))
    if (isScared) {
        for (side in listOf(-3f, 3f)) drawCircle(x + side, y - 1.5f, 1.5f, scene.solid(scene.ground))
        drawCircle(x, y + 3.5f, 1.8f, scene.solid(scene.ground))
    } else {
        // Sunglasses
        drawLine(x - 5, y - 1.5f, x + 5, y - 1.5f, scene.line(scene.ground, 4f))
        drawLine(x - 2, y + 3.5f, x + 2, y + 3.5f, scene.line(scene.ground, 1.8f))
    }
}

/** Lying in the shade, one foot beating time; the more the glass is turned, the less at ease. */
internal fun Canvas.resting(scene: Scene, upset: Float) {
    withTranslation(13f, 0f) { parasol(scene, 10 + sin(scene.time * 1.3f) * 3 + upset * 16, high = 23f) }
    val foot = sin(scene.time * 5) * 2
    for ((colour, wide) in listOf(scene.ground to 11f, scene.ink to 6f)) {
        drawLine(4f, -6f, -12f, -5f, scene.line(colour, wide))
        drawLine(-12f, -5f, -19f, -13f, scene.line(colour, wide))
        drawLine(-19f, -13f, -28f, -6f + foot, scene.line(colour, wide))
    }
    drawLine(-4f, -5.5f, -11f, -5f, scene.line(scene.shade(0.45f), 7f))
    head(scene, 11f, -10f, isScared = upset > 0.3f)
}

/** Hung from the parasol, which will do for a parachute. */
internal fun Canvas.floating(scene: Scene) {
    val kick = sin(scene.time * 8) * 4
    withTranslation(0f, -16f) { parasol(scene, 0f) }
    for ((colour, wide) in listOf(scene.ground to 10f, scene.ink to 5.5f)) {
        drawLine(0f, -18f, 0f, -6f, scene.line(colour, wide))
        drawLine(0f, -6f, -5 + kick, 4f, scene.line(colour, wide))
        drawLine(0f, -6f, 5 + kick, 4f, scene.line(colour, wide))
        drawLine(0f, -16f, 4f, -32f, scene.line(colour, wide - 1))
    }
    head(scene, -3f, -25f, isScared = true)
}

/** In the neck up to the waist, legs in the void. */
internal fun Canvas.stuck(scene: Scene) {
    val kick = sin(scene.time * 17) * 7
    for ((colour, wide) in listOf(scene.ground to 11f, scene.ink to 6f)) {
        drawLine(0f, -14f, 0f, 2f, scene.line(colour, wide))
        drawLine(0f, 2f, -4 + kick, 20f, scene.line(colour, wide))
        drawLine(0f, 2f, 4 - kick, 20f, scene.line(colour, wide))
        for (side in listOf(-1, 1)) drawLine(0f, -14f, side * 17f, -24f - abs(kick), scene.line(colour, wide - 1))
    }
    head(scene, 0f, -23f, isScared = true)
}
