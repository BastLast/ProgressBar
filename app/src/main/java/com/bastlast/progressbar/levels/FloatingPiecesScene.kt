package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.sin

/** Where the wall of the museum meets its floor, from the place of a bar. */
internal const val GALLERY_FLOOR = 176f
private const val WORK = 252f
private const val PLACE = 62f

/** The room, which moves a little with the eye, its lamps, and the place the work leaves for a bar. */
internal fun Canvas.gallery(scene: Scene, hope: Float, away: PointF) {
    val edges = scene.edges
    val shift = (away.x * 0.9f).coerceIn(-30f, 30f)
    drawRect(edges.left - 4, GALLERY_FLOOR, edges.right + 4, edges.bottom + 4, scene.solid(scene.shade(0.13f)))
    drawLine(edges.left - 4, GALLERY_FLOOR, edges.right + 4, GALLERY_FLOOR, scene.line(scene.shade(0.3f), 4f))
    for (plank in -7..7) drawLine(plank * 62f + shift * 0.5f, GALLERY_FLOOR + 2, plank * 92f - shift, edges.bottom + 4, scene.line(scene.ground.faded(0.5f), 2f))
    // The warmer, the brighter
    for (side in listOf(-1, 1)) {
        val x = side * 190f
        drawPath(through(x - 9, edges.top + 22, x + 9, edges.top + 22, side * 60f + 150, PLACE + 44, side * 60f - 150, PLACE + 44), scene.solid(scene.fill.faded(0.04f + 0.1f * hope)))
        drawLine(x, edges.top - 2, x, edges.top + 10, scene.line(scene.shade(0.45f), 4f))
        drawPath(through(x - 9, edges.top + 9, x + 9, edges.top + 9, x + 15, edges.top + 24, x - 15, edges.top + 24), scene.solid(scene.shade(0.45f)))
    }
    drawRoundRect(-WORK, PLACE - 12, WORK, PLACE + 12, 12f, 12f, scene.solid(scene.ground))
    drawRoundRect(-WORK, PLACE - 12, WORK, PLACE + 12, 12f, 12f, scene.solid(scene.track))
    // Its label, which says nothing of use
    withTranslation(WORK + 54, PLACE + 34) {
        drawRoundRect(-22f, -15f, 22f, 15f, 3f, 3f, scene.solid(scene.shade(0.6f)))
        for (line in 0..2) drawLine(-15f, -7f + line * 7, if (line == 2) 2f else 15f, -7f + line * 7, scene.line(scene.ground, 2.4f))
    }
    rope(scene, shift)
}

/** Nobody is to touch the work. */
private fun Canvas.rope(scene: Scene, shift: Float) {
    val posts = listOf(-118f, 62f, 242f)
    for ((from, to) in posts.zipWithNext()) drawPath(from(from - shift * 0.4f, 166f) { quadTo((from + to) / 2 - shift * 0.4f, 196f, to - shift * 0.4f, 166f) }, scene.line(scene.fill, 5f))
    for (post in posts) withTranslation(post - shift * 0.4f, 0f) {
        drawLine(0f, 166f, 0f, 205f, scene.line(scene.shade(0.6f), 5f))
        drawCircle(0f, 162f, 6.5f, scene.solid(scene.shade(0.75f)))
        drawOval(-16f, 201f, 16f, 210f, scene.solid(scene.shade(0.6f)))
    }
}

/** With a beret, and a hand on their chin as long as they see nothing. Their feet are at the origin. */
internal fun Canvas.visitor(scene: Scene, lean: Float, hope: Float, isSeen: Boolean) {
    val leap = if (isSeen) abs(sin(scene.time * 11)) * 14 else 0f
    drawOval(-30f, -5f, 30f, 6f, scene.solid(scene.ground.faded(0.45f)))
    withTranslation(0f, -leap) {
        withRotation(lean * 0.45f) {
            for (side in listOf(-1, 1)) {
                drawLine(side * 7f, -36f, side * 8f, -5f, scene.line(scene.shade(0.5f), 10f))
                drawLine(side * 8f, -3f, side * 8f + 7, -3f, scene.line(scene.ink, 7f))
            }
            part(scene, from(-13f, -86f) { lineTo(13f, -86f); cubicTo(20f, -66f, 23f, -44f, 22f, -27f); lineTo(-22f, -27f); cubicTo(-23f, -44f, -20f, -66f, -13f, -86f); close() }, scene.fill, 5f)
            // A striped scarf, and the catalogue under an arm
            drawLine(-11f, -84f, 12f, -84f, scene.line(scene.ground, 14f))
            drawLine(-11f, -84f, 12f, -84f, scene.line(scene.shade(0.8f), 8f))
            val arms = if (isSeen) listOf(from(-16f, -76f) { quadTo(-34f, -92f, -28f, -118f) }, from(16f, -76f) { quadTo(34f, -92f, 28f, -118f) })
            else listOf(from(-17f, -74f) { quadTo(-31f, -52f, -14f, -47f) }, from(17f, -74f) { quadTo(33f, -60f, 15f - hope * 6, -84f + hope * 24) })
            for (arm in arms) { drawPath(arm, scene.line(scene.ground, 15f)); drawPath(arm, scene.line(scene.fill, 9f)) }
            withRotation(lean, 0f, -92f) {
                drawCircle(0f, -106f, 22f, scene.solid(scene.ground))
                drawCircle(0f, -106f, 18f, scene.solid(scene.ink))
                part(scene, from(-21f, -114f) { cubicTo(-22f, -134f, 16f, -138f, 23f, -118f); quadTo(4f, -117f, -21f, -114f); close() }, scene.shade(0.55f), 3f, 2.5f)
                drawLine(1f, -131f, 2f, -136f, scene.line(scene.shade(0.55f), 4f))
                // Round glasses, which look up at it
                for (eye in listOf(0f, 13f)) {
                    drawCircle(eye, -106f, 5.6f, scene.line(scene.ground, 2.6f))
                    drawCircle(eye + 1.6f, -107.6f, 2.2f, scene.solid(scene.ground))
                }
                if (isSeen) drawOval(1f, -99f, 11f, -91f, scene.solid(scene.ground))
                else drawPath(from(1f, -95f) { quadTo(6f, -97f + 7 * hope, 11f, -95f) }, scene.line(scene.ground, 2.8f))
            }
            if (isSeen) drawCircle(21f, -104f, 6f, scene.solid(scene.ink))
        }
    }
    thought(scene, hope, isSeen)
}

/** A question, which shrinks as they begin to see. */
private fun Canvas.thought(scene: Scene, hope: Float, isSeen: Boolean) {
    if (isSeen) return
    val size = 1 - 0.85f * hope
    withTranslation(44f, -132f + sin(scene.time * 2) * 3) {
        scale(size, size)
        val mark = Path().apply { moveTo(-8f, -9f); cubicTo(-8f, -23f, 12f, -22f, 9f, -8f); cubicTo(7f, -1f, 0f, -1f, 0f, 7f) }
        drawPath(mark, scene.line(scene.ink, 5f))
        drawCircle(0f, 16f, 3.2f, scene.solid(scene.ink))
    }
}
