package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.sin

/** What stands on the bar beside the telephone, and would like somebody to answer it. The origin is the foot of the telephone. */
internal fun Canvas.company(scene: Scene, noise: Float, laugh: Float) {
    shelf(scene)
    withTranslation(-scene.reach * 0.55f, 0f) { parrot(scene, noise, laugh) }
    withTranslation(scene.reach * 0.55f + sin(scene.time * 61) * 2.2f * noise, 0f) { vase(scene, noise) }
}

private fun Canvas.shelf(scene: Scene) {
    for (side in listOf(-1, 1)) {
        val x = side * (scene.reach - 70)
        drawPath(from(x, 18f) { lineTo(x, 48f); moveTo(x, 42f); lineTo(x - side * 28, 18f) }, scene.line(scene.shade(0.45f), 7f))
    }
}

/** It hates the noise, and covers its ears; then it looks at who does nothing. */
private fun Canvas.parrot(scene: Scene, noise: Float, laugh: Float) {
    val metal = scene.shade(0.5f)
    drawLine(0f, -4f, 0f, -74f, scene.line(metal, 6f))
    drawRoundRect(-26f, -8f, 26f, 0f, 4f, 4f, scene.solid(metal))
    val jolt = sin(scene.time * 52) * 2 * noise + sin(scene.time * 24) * 3 * laugh
    withTranslation(jolt, -76 - 4 * noise) {
        // Its tail hangs behind the perch
        for (feather in 0..2) withRotation(14f - feather * 7 + sin(scene.time * 2) * 2) {
            part(scene, from(-7f, -8f) { lineTo(-9f, 40f - feather * 6); quadTo(-4f, 52f - feather * 6, 2f, 40f - feather * 6); lineTo(5f, -8f); close() }, if (feather == 1) scene.shade(0.6f) else scene.fill, 2f, 2.5f)
        }
        part(scene, from(-23f, -36f) {
            cubicTo(-24f, -78f, 22f, -78f, 24f, -38f)
            cubicTo(25f, -14f, 14f, 2f, 0f, 2f)
            cubicTo(-14f, 2f, -24f, -12f, -23f, -36f)
            close()
        }, scene.fill)
        drawPath(from(-9f, -30f) { cubicTo(-8f, -50f, 18f, -50f, 18f, -28f); cubicTo(18f, -10f, 8f, -3f, 1f, -3f); cubicTo(-5f, -4f, -10f, -14f, -9f, -30f); close() }, scene.solid(scene.ground.faded(0.28f)))
        withRotation(if (noise > 0.5f) -4f else sin(scene.time * 0.9f) * 5, 0f, -50f) { head(scene, noise, laugh) }
        for (side in listOf(-1, 1)) wing(scene, side, noise)
    }
    drawLine(-36f, -72f, 36f, -72f, scene.line(scene.ground, 13f))
    drawLine(-36f, -72f, 36f, -72f, scene.line(metal, 7f))
    for (foot in listOf(-8f, 8f)) drawLine(foot + jolt, -76f, foot + jolt, -70f, scene.line(scene.shade(0.75f), 9f))
}

private fun Canvas.head(scene: Scene, noise: Float, laugh: Float) {
    // Its crest stands up when it is startled
    for (feather in 0..2) withRotation(-34f + feather * 20 + 16 * noise, 0f, -76f) {
        part(scene, from(-4f, -84f) { quadTo(-7f, -100f - 8 * noise, 2f, -108f - 10 * noise); quadTo(7f, -98f, 4f, -84f); close() }, scene.shade(0.6f), 2f, 2f)
    }
    part(scene, Path().apply { addCircle(1f, -72f, 20f, Path.Direction.CW) }, scene.fill)
    drawCircle(9f, -74f, 9.5f, scene.solid(scene.ink))
    if (noise > 0.5f) drawPath(through(4f, -79f, 13f, -74f, 4f, -69f, isClosed = false), scene.line(scene.ground, 3.4f))
    else if (laugh > 0.2f) drawPath(from(4f, -72f) { quadTo(9f, -80f, 14f, -72f) }, scene.line(scene.ground, 3.4f))
    else if (scene.time % 3.1f > 0.14f) drawCircle(if (scene.time % 6 < 3.4f) 12f else 8f, -73.5f, 3.8f, scene.solid(scene.ground))
    val open = (if (noise > 0.5f) 7f else 0f) + 5 * laugh * (0.5f + 0.5f * sin(scene.time * 24))
    part(scene, from(17f, -82f) { cubicTo(34f, -84f, 38f, -68f, 30f, -58f); cubicTo(28f, -66f, 22f, -68f, 16f, -68f); close() }, scene.shade(0.8f), 2f, 2.5f)
    part(scene, from(16f, -66f + open * 0.4f) { quadTo(26f, -64f + open, 25f, -56f + open); quadTo(17f, -57f + open, 15f, -62f + open * 0.4f); close() }, scene.shade(0.55f), 2f, 2f)
}

/** At its side, or over its ears. */
private fun Canvas.wing(scene: Scene, side: Int, noise: Float) = withTranslation(side * 19f, -46f) {
    withRotation(side * (-158f * noise + 6)) {
        part(scene, from(-8f, -7f) { cubicTo(-14f, 18f, -8f, 34f, 0f, 42f); cubicTo(11f, 30f, 14f, 12f, 8f, -7f); close() }, scene.shade(0.6f), 3f, 3f)
        for (line in listOf(12f, 22f)) drawPath(from(-6f, line) { quadTo(0f, line + 6, 7f, line) }, scene.line(scene.ground.faded(0.5f), 2.6f))
    }
}

/** With a flower that droops between two calls. */
private fun Canvas.vase(scene: Scene, noise: Float) {
    withRotation(sin(scene.time * 47) * 4 * noise) {
        val lean = 10 * (1 - noise) + sin(scene.time * 1.3f) * 2
        drawPath(from(0f, -44f) { cubicTo(0f, -70f, lean * 0.4f, -92f, lean, -112f) }, scene.line(scene.shade(0.55f), 5f))
        part(scene, from(1f, -66f) { quadTo(22f, -90f, 34f, -86f); quadTo(28f, -62f, 1f, -58f); close() }, scene.shade(0.55f), 2f, 2f)
        withTranslation(lean, -114f) {
            withRotation(lean * 1.5f) {
                for (petal in listOf(-28f, 28f, 0f)) withRotation(petal) { part(scene, from(0f, 6f) { cubicTo(-15f, -4f, -11f, -24f, 0f, -33f); cubicTo(11f, -24f, 15f, -4f, 0f, 6f); close() }, scene.fill, 2f, 2f) }
            }
        }
        part(scene, from(-15f, -50f) { lineTo(15f, -50f); cubicTo(8f, -38f, 30f, -30f, 24f, -8f); quadTo(22f, 0f, 14f, 0f); lineTo(-14f, 0f); quadTo(-22f, 0f, -24f, -8f); cubicTo(-30f, -30f, -8f, -38f, -15f, -50f); close() }, scene.shade(0.4f), 4f)
        drawPath(from(-22f, -20f) { quadTo(0f, -10f, 22f, -20f) }, scene.line(scene.shade(0.6f), 5f))
    }
}
