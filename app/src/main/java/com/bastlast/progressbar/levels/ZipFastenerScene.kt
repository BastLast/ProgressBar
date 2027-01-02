package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

private const val DEEP = 138f
private const val LID = 30f

/** The suitcase around the zip: its lid, what it is stuffed with, and what hangs out. */
internal fun Canvas.luggage(level: ZipFastener) {
    val scene = level.scene
    val end = scene.reach + 4
    val shell = scene.shade(0.3f)
    val trim = scene.shade(0.45f)
    // It groans when it is forced
    val swell = level.strain * (3 + sin(scene.time * 50))
    fun lip(way: Int, build: Path.() -> Unit) = from(-end, way * 2f) {
        var there = -end
        while (there < end) {
            there = min(end, there + 14)
            lineTo(there, way * (2 + level.gap(there)))
        }
        build()
        close()
    }

    stuffing(level)
    val right = level.gap(end)
    val lid = lip(-1) {
        cubicTo(end + 10, -right - LID - 6 - swell, end - 30, -right - LID - 10 - swell, end - 70, -right - LID - 6 - swell)
        cubicTo(0f, -right * 0.8f - LID - 16 - swell, -end + 80, -LID - 10f, -end + 34, -LID.toFloat())
        cubicTo(-end + 8, -LID.toFloat(), -end, -22f, -end, -2f)
    }
    part(scene, lid, shell, 4f, 3f)
    val case = lip(1) {
        cubicTo(end + 8, DEEP * 0.7f, end + 2, DEEP + swell, end - 34, DEEP + swell)
        lineTo(-end + 34, DEEP + swell)
        cubicTo(-end - 2, DEEP + swell, -end, DEEP * 0.7f, -end, 2f)
    }
    part(scene, case, shell, 4f, 3f)
    // Its corners, its handle and the places it has been to
    withClip(case) { for (side in listOf(-1, 1)) drawCircle(side * end, DEEP + swell, 48f, scene.solid(trim)) }
    drawPath(from(-58f, 66f) { cubicTo(-58f, 104f, 58f, 104f, 58f, 66f) }, scene.line(scene.ground, 20f))
    drawPath(from(-58f, 66f) { cubicTo(-58f, 104f, 58f, 104f, 58f, 66f) }, scene.line(scene.shade(0.6f), 11f))
    for (side in listOf(-1, 1)) drawRoundRect(side * 58f - 12, 54f, side * 58f + 12, 74f, 5f, 5f, scene.solid(trim))
    stickers(level)
    for (wheel in listOf(-1, 1)) drawRoundRect(wheel * (end - 96) - 17, DEEP + swell + 3, wheel * (end - 96) + 17, DEEP + swell + 14, 5f, 5f, scene.solid(trim))
    for (index in level.threads.indices) if (index >= level.freed) hanging(level, index, 0f)
    // What was bitten goes back in with a jump
    if (level.freed > 0 && level.sprung < 0.45f) hanging(level, level.freed - 1, level.sprung / 0.45f)
}

private fun Canvas.stickers(level: ZipFastener) {
    val scene = level.scene
    withTranslation(-scene.reach * 0.62f, 84f) {
        withRotation(-12f) {
            drawRoundRect(-34f, -21f, 34f, 21f, 5f, 5f, scene.solid(scene.shade(0.75f)))
            drawPath(through(-24f, 13f, -8f, -9f, 2f, 3f, 9f, -5f, 24f, 13f), scene.solid(scene.shade(0.3f)))
            drawCircle(16f, -11f, 4.5f, scene.solid(scene.fill))
        }
    }
    withTranslation(scene.reach * 0.46f, 84f) {
        drawCircle(0f, 0f, 25f, scene.solid(scene.fill))
        drawPath(Path().apply {
            for (point in 0 until 10) {
                val angle = (point * 36 - 90) * PI.toFloat() / 180
                val away = if (point % 2 == 0) 17f else 7.5f
                if (point == 0) moveTo(away * cos(angle), away * sin(angle)) else lineTo(away * cos(angle), away * sin(angle))
            }
            close()
        }, scene.solid(scene.ground))
    }
}

/** Shirts in a heap, pressed down as the zip goes by. */
private fun Canvas.stuffing(level: ZipFastener) {
    val scene = level.scene
    val end = scene.reach - 8
    val inside = Path().apply {
        moveTo(level.x, 0f)
        var there = level.x
        while (there < end) { there = min(end, there + 14); lineTo(there, -level.gap(there)) }
        while (there > level.x) { lineTo(there, level.gap(there)); there -= 14 }
        close()
    }
    withClip(inside) {
        drawRect(-end, -60f, end + 10, 60f, scene.solid(scene.shade(0.12f)))
        for (cloth in 0..9) {
            val x = -end + 60 + cloth * (2 * end - 60) / 9.5f
            val high = 12f + (cloth * 7 % 11) * 1.6f
            val colour = when (cloth % 4) { 0 -> scene.shade(0.75f); 1 -> scene.fill; 2 -> scene.shade(0.5f); else -> scene.ink }
            part(scene, from(x - 52, 50f) { cubicTo(x - 56, -high, x - 26, -high - 12, x, -high - 8); cubicTo(x + 30, -high - 12, x + 54, -high + 4, x + 50, 50f); close() }, colour, 3f, 3f)
            if (cloth % 2 == 1) for (fold in 0..1) drawPath(from(x - 30, 2f + fold * 13) { quadTo(x, -8f + fold * 13, x + 32, 4f + fold * 13) }, scene.line(scene.ground.faded(0.4f), 3f))
        }
    }
}

/** A sock, a tie, a sleeve or a belt, over the edge; pulled when it is bitten, and jumping once free. */
private fun Canvas.hanging(level: ZipFastener, index: Int, gone: Float) {
    val scene = level.scene
    val isBitten = level.isStuck && index == level.freed
    val x = (level.threads[index] * 2 - 1) * scene.reach + 26
    val pulled = if (isBitten) level.strain else 0f
    val sway = sin(scene.time * 1.9f + index * 2) * 3 + sin(scene.time * 55) * 3 * pulled
    withTranslation(x - 16 * pulled, level.gap(x) * (1 - pulled * 0.5f) - sin(gone * PI.toFloat()) * 70 - 6) {
        val seen = 1 - gone
        scale(seen.coerceAtLeast(0.05f), seen.coerceAtLeast(0.05f))
        withRotation(sway - 22 * pulled) {
            when (index % 4) {
                0 -> {
                    part(scene, from(-9f, -4f) { lineTo(-9f, 34f); cubicTo(-9f, 46f, -2f, 52f, 8f, 52f); lineTo(24f, 52f); cubicTo(34f, 52f, 34f, 37f, 24f, 36f); lineTo(11f, 34f); lineTo(11f, -4f); close() }, scene.ink, 4f)
                    for (stripe in listOf(8f, 19f)) drawLine(-9f, stripe, 11f, stripe, scene.line(scene.fill, 5f))
                }
                1 -> {
                    part(scene, through(-6f, -4f, 7f, -4f, 13f, 46f, 0f, 62f, -12f, 46f), scene.fill, 3f)
                    for (stripe in listOf(10f, 26f, 42f)) drawLine(-7f - stripe * 0.07f, stripe + 4, 7f + stripe * 0.07f, stripe - 6, scene.line(scene.ground.faded(0.45f), 4f))
                }
                2 -> {
                    part(scene, through(-13f, -4f, 15f, -4f, 20f, 44f, -7f, 48f), scene.shade(0.75f), 4f)
                    drawLine(-6f, 40f, 19f, 36f, scene.line(scene.ground.faded(0.45f), 4f))
                }
                else -> {
                    part(scene, through(-5f, -4f, 6f, -4f, 6f, 46f, -5f, 46f), scene.shade(0.55f), 3f)
                    drawRoundRect(-10f, 44f, 11f, 62f, 4f, 4f, scene.line(scene.ground, 10f))
                    drawRoundRect(-10f, 44f, 11f, 62f, 4f, 4f, scene.line(scene.ink, 4.5f))
                }
            }
        }
    }
}
