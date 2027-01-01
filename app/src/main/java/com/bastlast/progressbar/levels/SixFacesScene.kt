package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/** The light of a circus, from both sides. */
internal fun Canvas.ring(scene: Scene) {
    val top = scene.edges.top - 4
    for (side in listOf(-1, 1)) {
        val x = side * scene.reach * 0.72f + sin(scene.time * 0.7f + side) * 8
        drawPath(through(x - 16, top, x + 16, top, side * -40f + 92, 172f, side * -40f - 92, 172f), scene.solid(scene.fill.faded(0.07f)))
        drawRoundRect(x - 24, top, x + 24, top + 16, 6f, 6f, scene.solid(scene.shade(0.45f)))
    }
}

/** With a moustache and a pole, and never at rest for long. Their feet are at the origin. */
internal fun Canvas.acrobat(scene: Scene, ran: Float, rush: Float, joy: Float, fear: Float, isOver: Boolean) {
    val leap = if (isOver) 46f else sin(joy * PI.toFloat()) * 13
    val lean = sin(scene.time * 2.1f) * 3 + sin(ran * 0.5f) * 7 * rush + sin(scene.time * 16) * 15 * fear
    withTranslation(0f, -leap) {
        withRotation(if (isOver) scene.time * 720 else lean, 0f, if (isOver) -36f else 0f) {
            val stride = sin(ran) * (3 + 11 * rush)
            for (side in listOf(-1, 1)) {
                val x = side * 4f + side * stride
                val knee = max(0f, side * sin(ran + 1.2f)) * 9 * rush
                val leg = from(side * 4f, -27f) { quadTo(x + 5 * rush, -15 - knee, x, -3 - knee) }
                drawPath(leg, scene.line(scene.ground, 13f))
                drawPath(leg, scene.line(scene.ink, 7f))
                drawLine(x - 1, -3 - knee, x + 5, -3 - knee, scene.line(scene.fill, 6f))
            }
            part(scene, from(-9f, -52f) { lineTo(9f, -52f); quadTo(13f, -36f, 8f, -24f); lineTo(-8f, -24f); quadTo(-13f, -36f, -9f, -52f); close() }, scene.fill, 3f)
            drawLine(-8f, -33f, 8f, -33f, scene.line(scene.ground, 3f))
            // The pole goes up when they win a face, and shakes when they are afraid
            val up = joy * 24
            withTranslation(0f, -45 - up) {
                withRotation(-lean * 1.7f) {
                    drawLine(-58f, 0f, 58f, 0f, scene.line(scene.ground, 11f))
                    drawLine(-58f, 0f, 58f, 0f, scene.line(scene.shade(0.6f), 4.5f))
                    for (side in listOf(-1, 1)) {
                        drawCircle(side * 58f, 0f, 5.5f, scene.solid(scene.fill))
                        drawLine(side * 9f, up * 0.9f, side * 23f, 0f, scene.line(scene.ground, 12f))
                        drawLine(side * 9f, up * 0.9f, side * 23f, 0f, scene.line(scene.ink, 6.5f))
                    }
                }
            }
            drawCircle(0f, -65f, 17f, scene.solid(scene.ground))
            drawCircle(0f, -65f, 13.5f, scene.solid(scene.ink))
            val look = sin(ran * 0.5f) * 2
            for (eye in listOf(-4.5f, 4.5f)) drawCircle(eye + look, -68f, if (fear > 0.1f || rush > 0.5f) 2.9f else 2.1f, scene.solid(scene.ground))
            drawPath(from(-10f, -62f) { quadTo(-8f, -56f, 0f, -61f); quadTo(8f, -56f, 10f, -62f) }, scene.line(scene.ground, 3.4f))
            if (fear > 0.1f) drawOval(-3f, -58f, 3f, -54f + 2 * abs(sin(scene.time * 9)), scene.solid(scene.ground))
            drawPath(from(-9f, -76f) { quadTo(0f, -84f, 9f, -76f); close() }, scene.solid(scene.fill))
        }
    }
}
