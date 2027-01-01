package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** All that is seen of the level of the eye. */
internal fun Canvas.shutEyeScene(level: ShutEye) {
    monster(level)
    val scene = level.scene
    val outline = Path().apply { addRoundRect(-scene.reach, -8f, scene.reach, 8f, 8f, 8f, Path.Direction.CW) }
    drawPath(outline, scene.line(scene.ground, 8f))
    drawPath(outline, scene.solid(scene.ground))
    drawPath(outline, scene.solid(scene.track))
    val x = level.start + level.drawn * level.length
    if (level.drawn > 0.002f) withClip(outline) { drawRect(-scene.reach, -8f, if (level.taken > 0) scene.reach else x, 8f, scene.solid(scene.fill)) }
    paws(level)
    // Where it goes back to, once seen
    for (third in 1..2) (level.start + level.length * third / 3).let { drawLine(it, 15f, it, 24f, scene.line(scene.shade(0.6f), 4f)) }
    gem(level, x)
    withTranslation(x, -8 - 60 * sin(min(1f, level.taken * 3) * 1.6f)) { thief(level) }
}

/** Behind the bar, which it leans on. */
private fun Canvas.monster(level: ShutEye) {
    val scene = level.scene
    val skin = scene.shade(0.28f)
    val breath = sin(scene.time * 1.5f) * 2.5f * (1 - level.lid)
    for (side in listOf(-1, 1)) part(scene, from(side * 74f, -134f) { quadTo(side * 84f, -160f, side * 112f, -168f); quadTo(side * 116f, -140f, side * 100f, -112f); close() }, scene.shade(0.7f))
    val low = scene.edges.bottom + 6
    part(scene, from(-196f, low) {
        cubicTo(-196f, 60f, -140f, 30f, -132f, -50f)
        cubicTo(-128f, -176f - breath, 128f, -176f - breath, 132f, -50f)
        cubicTo(140f, 30f, 196f, 60f, 196f, low)
        close()
    }, skin, 4f)
    // Its belly, and a few spots
    drawPath(from(-112f, low) { cubicTo(-112f, 40f, 112f, 40f, 112f, low); close() }, scene.solid(scene.shade(0.42f)))
    drawText(level.worn, 0f, 166f, scene.lettering(scene.ink, 96f))
    for ((x, y, size) in listOf(Triple(-106f, -46f, 7f), Triple(-96f, -64f, 4.5f), Triple(108f, -38f, 6f), Triple(-152f, 92f, 9f), Triple(158f, 110f, 8f), Triple(146f, 82f, 5f))) drawCircle(x, y, size, scene.solid(scene.shade(0.42f)))
    withTranslation(0f, EYE - breath) { eye(level) }
    mouth(level)
}

private const val EYE = -88f
private const val ROUND = 46f

private fun Canvas.eye(level: ShutEye) {
    val scene = level.scene
    drawCircle(0f, 0f, ROUND + 5, scene.solid(scene.ground))
    val ball = Path().apply { addCircle(0f, 0f, ROUND, Path.Direction.CW) }
    drawPath(ball, scene.solid(scene.ink))
    withClip(ball) {
        // It never leaves the thief
        val look = (level.drawn - 0.5f) * 44
        drawCircle(look, 13f, 23f, scene.solid(scene.ground))
        drawCircle(look, 13f, 18f, scene.solid(scene.fill))
        drawCircle(look, 13f, 9.5f, scene.solid(scene.ground))
        drawCircle(look + 6, 6f, 4f, scene.solid(scene.ink))
        // Two lids, which meet low
        val upper = -ROUND + (ROUND + 16) * (1 - level.lid) * 1.02f
        drawPath(from(-60f, -60f) { lineTo(60f, -60f); lineTo(60f, upper); quadTo(0f, upper + 22 * (1 - level.lid), -60f, upper); close() }, scene.solid(scene.shade(0.42f)))
        drawPath(from(-60f, upper) { quadTo(0f, upper + 22 * (1 - level.lid), 60f, upper) }, scene.line(scene.ground, 4f))
        val lower = ROUND - (ROUND - 20) * (1 - level.lid)
        drawPath(from(-60f, 60f) { lineTo(-60f, lower - 6); quadTo(0f, lower + 12, 60f, lower - 6); lineTo(60f, 60f); close() }, scene.solid(scene.shade(0.42f)))
    }
    if (level.lid < 0.15f) {
        drawPath(from(-34f, 8f) { quadTo(0f, 34f, 34f, 8f) }, scene.line(scene.ground, 5f))
        for (lash in listOf(-22f, 0f, 22f)) (21f - abs(lash) * 0.25f).let { drawLine(lash, it, lash * 1.25f, it + 10, scene.line(scene.ground, 4f)) }
    }
    if (level.eye == ShutEye.Eye.ANGRY) drawPath(through(-40f, -48f, 0f, -33f, 40f, -48f, isClosed = false), scene.line(scene.ink, 9f))
    if (level.lid < 0.12f) for (letter in 0..1) {
        val gone = (scene.time / 1.7f + letter / 2f) % 1
        drawText("z", 138 + gone * 40, 2 - gone * 62, scene.lettering(scene.ink.faded(min(1f, gone * 5) * (1 - gone)), 20 + 16 * gone))
    }
}

private fun Canvas.mouth(level: ShutEye) {
    val scene = level.scene
    if (level.eye == ShutEye.Eye.ANGRY) {
        drawPath(from(-34f, -20f) { quadTo(0f, -34f, 34f, -20f) }, scene.line(scene.ground, 6f))
        for (tooth in listOf(-17f, 17f)) drawPath(through(tooth - 6, -25f, tooth + 6, -25f, tooth, -13f), scene.solid(scene.ink))
    } else if (level.lid < 0.3f) {
        val wide = 7 + 3 * sin(scene.time * 1.5f)
        drawOval(-wide, -26f - wide * 0.4f, wide, -26f + wide * 0.8f, scene.solid(scene.ground))
    } else drawLine(-15f, -24f, 15f, -24f, scene.line(scene.ground, 6f))
}

private fun Canvas.paws(level: ShutEye) {
    val scene = level.scene
    for (side in listOf(-1, 1)) for (finger in 0..2) {
        val x = side * (150f + finger * 17)
        drawLine(x, -7f, x, 10f, scene.line(scene.ground, 21f))
        drawLine(x, -7f, x, 10f, scene.line(scene.shade(0.42f), 14f))
        drawCircle(x, 13f, 3.4f, scene.solid(scene.ink))
    }
}

/** On a small cushion at the end of the bar, then over the head of the thief. */
private fun Canvas.gem(level: ShutEye, x: Float) {
    val scene = level.scene
    val end = scene.reach - 20
    if (level.taken == 0f) drawRoundRect(end - 20, -18f, end + 20, -6f, 6f, 6f, scene.solid(scene.shade(0.6f)))
    val (at, high) = if (level.taken > 0) x to -92f - 60 * sin(min(1f, level.taken * 3) * 1.6f) else end to -33f + sin(scene.time * 2.4f) * 2
    withTranslation(at, high) {
        part(scene, through(-9f, -12f, 9f, -12f, 16f, -3f, 0f, 14f, -16f, -3f), scene.fill, 3f)
        drawPath(through(-16f, -3f, -6f, -3f, 0f, -12f, 6f, -3f, 16f, -3f, isClosed = false), scene.line(scene.ground.faded(0.6f), 2.4f))
        val gleam = max(0f, sin(scene.time * 2.1f) - 0.6f) * 2.5f
        for (ray in 0..1) withRotation(ray * 90f) { drawLine(0f, -24 * gleam, 0f, 24 * gleam, scene.line(scene.ink.faded(gleam), 2f)) }
    }
}

/** On tiptoe with its bag; and behind a plant as soon as it stops. Its feet are at the origin. */
private fun Canvas.thief(level: ShutEye) {
    val scene = level.scene
    val isCaught = level.eye == ShutEye.Eye.ANGRY
    val step = sin(level.walked * 0.14f)
    val moving = 1 - level.hidden
    for (side in listOf(-1, 1)) {
        val x = side * (4 + 7 * step * moving)
        val lift = max(0f, side * step) * 7 * moving
        drawLine(side * 3f, -20f, x, -3 - lift, scene.line(scene.ground, 13f))
        drawLine(side * 3f, -20f, x, -3 - lift, scene.line(scene.shade(0.75f), 6.5f))
    }
    val crouch = 3 * level.hidden - abs(step) * 2 * moving
    withTranslation(0f, crouch) {
        withRotation(7 * moving) {
            // What was taken elsewhere
            part(scene, from(-12f, -38f) { cubicTo(-34f, -46f, -40f, -14f, -18f, -16f); close() }, scene.shade(0.6f))
            part(scene, Path().apply { addRoundRect(-10f, -42f, 10f, -14f, 8f, 8f, Path.Direction.CW) }, scene.ink)
            for (stripe in listOf(-34f, -25f)) drawLine(-9f, stripe, 9f, stripe, scene.line(scene.ground, 3.6f))
            drawCircle(1f, -53f, 17f, scene.solid(scene.ground))
            drawCircle(1f, -53f, 13f, scene.solid(scene.ink))
            drawLine(-10f, -55f, 13f, -55f, scene.line(scene.ground, 9f))
            for (eye in listOf(-1f, 8f)) drawCircle(eye, -55f, if (isCaught) 3.4f else 2.4f, scene.solid(scene.ink))
            drawPath(from(-12f, -60f) { cubicTo(-10f, -72f, 10f, -72f, 13f, -60f); close() }, scene.solid(scene.fill))
            if (isCaught || level.taken > 0) for (side in listOf(-1, 1)) drawLine(side * 9f, -36f, side * 20f, -58f, scene.line(scene.ink, 6f))
        }
    }
    if (isCaught) {
        drawLine(0f, -106f, 0f, -92f, scene.line(scene.fill, 6f))
        drawCircle(0f, -82f, 3.4f, scene.solid(scene.fill))
    }
    plant(level)
    if (level.noise > 0.15f) for (wave in 0..1) drawArc(-26f - wave * 11, -26f - wave * 11, 26f + wave * 11, 26f + wave * 11, 200f, 50f, false, scene.line(scene.ink.faded(level.noise), 4f))
}

private fun Canvas.plant(level: ShutEye) {
    val scene = level.scene
    val up = level.hidden
    if (up < 0.03f) return
    withTranslation(6f, (1 - up) * 12) {
        scale(up, up)
        for (leaf in -2..2) withRotation(leaf * 30f + sin(scene.time * 1.8f + leaf) * 2, 0f, -18f) {
            part(scene, from(0f, -16f) { quadTo(-14f, -40f, 0f, -66f + abs(leaf) * 6); quadTo(14f, -40f, 0f, -16f); close() }, scene.shade(if (leaf % 2 == 0) 0.6f else 0.48f), 2f, 2.5f)
        }
        part(scene, through(-15f, -22f, 15f, -22f, 10f, -1f, -10f, -1f), scene.fill, 4f, 3f)
    }
}
