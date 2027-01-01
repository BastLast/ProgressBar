package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Shader
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.sin

/** Where the bats hang from the bar, how big they are, and when they blink. */
private val BATS = listOf(-246f to 1f, -190f to 0.78f, -128f to 1.08f, -72f to 0.8f, 74f to 0.9f, 132f to 1.1f, 192f to 0.76f, 250f to 1f)
private const val LENS = 62f

/** From a colour to another, both opaque. */
internal fun Int.towards(other: Int, share: Float) = ColorUtils.blendARGB(this, other, share.coerceIn(0f, 1f))

/** The rock, which is hardly told from the night as long as nothing is lit. */
internal fun Canvas.cave(scene: Scene, night: Int, day: Int, light: Float) {
    val edges = scene.edges
    val rock = night.towards(day, 0.07f + 0.13f * light)
    val near = night.towards(day, 0.11f + 0.2f * light)
    // Teeth from above and from below, not over the number
    for ((index, at) in listOf(-0.99f to 92f, -0.86f to 50f, -0.72f to 76f, -0.56f to 40f, -0.42f to 24f, 0.42f to 28f, 0.55f to 62f, 0.68f to 36f, 0.97f to 84f).withIndex()) {
        val x = at.first * edges.right
        val wide = 24f + index % 3 * 7
        drawPath(through(x - wide, edges.top - 4, x + wide, edges.top - 4, x + 3, edges.top + at.second), scene.solid(rock))
    }
    for ((index, at) in listOf(-0.94f to 76f, -0.8f to 44f, -0.5f to 30f, 0.46f to 26f, 0.78f to 52f, 0.93f to 88f).withIndex()) {
        val x = at.first * edges.right
        val wide = 30f + index % 2 * 9
        drawPath(through(x - wide, edges.bottom + 4, x + wide, edges.bottom + 4, x - 4, edges.bottom - at.second), scene.solid(rock))
    }
    drawPath(from(edges.left - 4, edges.bottom + 4) {
        lineTo(edges.left - 4, edges.bottom - 26)
        quadTo(edges.left / 2, edges.bottom - 6, 0f, edges.bottom - 16)
        quadTo(edges.right / 2, edges.bottom - 26, edges.right + 4, edges.bottom - 20)
        lineTo(edges.right + 4, edges.bottom + 4)
        close()
    }, scene.solid(near))
}

/** It stands on the ground, and only its outline is seen before it is lit. */
internal fun Canvas.torch(scene: Scene, night: Int, day: Int, seen: Float, light: Float) {
    val low = scene.edges.bottom - 14
    if (light > 0) {
        val beam = scene.solid(scene.fill)
        beam.shader = LinearGradient(0f, LENS, 0f, scene.edges.top, scene.fill.faded(light * 0.75f), scene.fill.faded(light * 0.12f), Shader.TileMode.CLAMP)
        drawPath(through(-24f, LENS, -270f, scene.edges.top, 270f, scene.edges.top, 24f, LENS), beam)
        beam.shader = null
    }
    val lamp = from(-26f, LENS) {
        lineTo(26f, LENS)
        lineTo(26f, LENS + 20)
        quadTo(25f, LENS + 31, 15f, LENS + 38)
        lineTo(15f, low)
        lineTo(-15f, low)
        lineTo(-15f, LENS + 38)
        quadTo(-25f, LENS + 31, -26f, LENS + 20)
        close()
    }
    val ink = night.towards(day, seen)
    drawPath(lamp, scene.solid(night))
    if (light > 0) drawPath(lamp, scene.solid(day.faded(light * 0.35f)))
    drawPath(lamp, scene.line(ink, 4.5f))
    drawLine(-26f, LENS + 16, 26f, LENS + 16, scene.line(ink, 4.5f))
    drawLine(0f, LENS + 50, 0f, LENS + 58, scene.line(if (light > 0) scene.fill else ink, 8f))
    for (ring in 0..2) drawLine(-7f, low - 10 - ring * 8, 7f, low - 10 - ring * 8, scene.line(ink, 3f))
}

/** Hung by their feet, asleep but for an eye, until something happens. */
internal fun Canvas.bats(scene: Scene, night: Int, day: Int, light: Float, surprise: Float, glimpse: Float) {
    for ((index, bat) in BATS.withIndex()) {
        val (x, size) = bat
        val swing = sin(scene.time * 1.3f + index * 1.9f) * 3 + sin(scene.time * 34 + index) * surprise * 3
        // Each blinks when it likes
        val beat = (scene.time * 0.42f + index * 0.37f) % 1
        val open = if (surprise > 0.05f || glimpse > 0) 1f else (abs(beat - 0.5f) * 16).coerceIn(0.06f, 1f)
        withTranslation(x, scene.dp(8)) {
            withRotation(swing) {
                scale(size, size)
                bat(scene, night, day, light, surprise, open, index)
            }
        }
    }
}

private fun Canvas.bat(scene: Scene, night: Int, day: Int, light: Float, surprise: Float, open: Float, index: Int) {
    val fur = night.towards(day, 0.09f + 0.76f * light)
    val skin = night.towards(if (index % 3 == 0) scene.fill else day, 0.07f + 0.48f * light)
    val dark = night.towards(day, 0.02f)
    for (side in listOf(-1f, 1f)) drawLine(side * 5, -3f, side * 4, 12f, scene.line(fur, 3.5f))
    val wide = surprise * 30
    for (side in listOf(-1f, 1f)) {
        // Folded around it, or thrown open
        val wing = from(side * 3, 16f) {
            quadTo(side * (20 + wide * 0.7f), 14f - surprise * 8, side * (18 + wide), 34f - surprise * 24)
            quadTo(side * (19 + wide * 0.8f), 46f - surprise * 8, side * (13 + wide * 0.7f), 44f)
            quadTo(side * (12 + wide * 0.4f), 46f, side * (9 + wide * 0.3f), 54f)
            lineTo(side * 2, 50f)
            close()
        }
        drawPath(wing, scene.line(dark, 5f))
        drawPath(wing, scene.solid(skin))
    }
    drawOval(-10f, 10f, 10f, 52f, scene.solid(fur))
    // Its head is the wrong way up
    withTranslation(0f, 58f) {
        for (side in listOf(-1f, 1f)) drawPath(through(side * 3, 9f, side * 13, 3f, side * 12, 21f), scene.solid(fur))
        drawCircle(0f, 0f, 15f, scene.solid(dark))
        drawCircle(0f, 0f, 13f, scene.solid(fur))
        // In the dark, its eyes are all there is
        val eye = night.towards(day, 0.95f)
        for (side in listOf(-1f, 1f)) {
            val round = 4.6f + surprise * 1.4f
            drawOval(side * 5.5f - round - 1, -2 - (round + 1) * open, side * 5.5f + round + 1, -2 + (round + 1) * open, scene.solid(dark))
            drawOval(side * 5.5f - round, -2 - round * open, side * 5.5f + round, -2 + round * open, scene.solid(eye))
            if (open > 0.5f) drawCircle(side * 5.5f, -1f, 2f, scene.solid(dark))
        }
        if (surprise > 0.05f) drawOval(-3f, -11f, 3f, -6f, scene.solid(dark))
    }
}

/** Far away, beyond the mouth of the cave. Its light is seen as well from the corner of an eye. */
internal fun Canvas.lighthouse(scene: Scene, night: Int, day: Int, shine: Float) {
    val sky = night.towards(day, 0.2f + 0.12f * shine)
    withTranslation(scene.edges.left * 0.66f, -98f) {
        val mouth = from(-62f, 46f) { cubicTo(-76f, -8f, -44f, -52f, -4f, -48f); cubicTo(44f, -52f, 72f, -6f, 60f, 46f); quadTo(0f, 56f, -62f, 46f); close() }
        drawPath(mouth, scene.solid(sky))
        save()
        clipPath(mouth)
        drawRect(-80f, 26f, 80f, 60f, scene.solid(night.towards(day, 0.1f)))
        for (wave in -2..2) drawLine(wave * 26f - 7, 35f + abs(wave) * 3, wave * 26f + 7, 35f + abs(wave) * 3, scene.line(sky, 2.5f))
        if (shine > 0) for (side in listOf(-1f, 1f)) {
            drawPath(through(8f, -22f, side * 90 + 8, -52f, side * 90 + 8, 8f), scene.solid(scene.fill.faded(0.6f * shine)))
        }
        drawPath(through(0f, -14f, 16f, -14f, 20f, 30f, -4f, 30f), scene.solid(night.towards(day, 0.85f)))
        for (stripe in 0..1) drawPath(through(-1f - stripe, 0f + stripe * 15, 17f + stripe, 0f + stripe * 15, 18f + stripe, 7f + stripe * 15, -2f - stripe, 7f + stripe * 15), scene.solid(scene.fill))
        drawRect(2f, -27f, 14f, -14f, scene.solid(night.towards(day, 0.35f)))
        drawPath(through(-1f, -27f, 17f, -27f, 8f, -37f), scene.solid(night.towards(day, 0.85f)))
        drawCircle(8f, -20f, 3.5f + 7 * shine, scene.solid(if (shine > 0) scene.fill else night))
        restore()
    }
    if (shine > 0) drawRect(scene.edges, scene.solid(scene.fill.faded(0.07f * shine)))
}
