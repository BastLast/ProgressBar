package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.levels.LeakyBar.Companion.PIPE
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** All that is seen of the level of the pipe. */
internal fun Canvas.leakyScene(level: LeakyBar) {
    val scene = level.scene
    gauge(level)
    tap(level)
    pipe(level)
    for (hole in level.holes) {
        withTranslation(level.x(hole), 0f) { if (hole.isShut) clamp(level, hole, 1f) else crack(level, hole) }
        if (hole.isOpen && !level.isHeld(hole)) jet(level, hole)
    }
    duck(level)
    puddle(level)
    for (drop in level.drops) drawCircle(drop.x, drop.y, drop.size, scene.solid(scene.fill))
    for (hole in level.holes) if (hole.isOpen) withTranslation(level.x(hole), 0f) {
        if (level.isHeld(hole)) squirts(level, hole)
        if (hole.held > 0.03f) clamp(level, hole, min(1f, hole.held / level.patch))
    }
}

/** What the glass of the pipe looks like, swollen where it is about to burst. */
private fun outline(level: LeakyBar) = Path().apply {
    val reach = level.scene.reach
    fun side(up: Int, from: Float, to: Float) {
        for (step in 0..STEPS) {
            val x = from + (to - from) * step / STEPS
            var wide = PIPE
            for (hole in level.holes) if (hole.strain > 0) {
                val near = (x - level.x(hole)) / 26
                wide += exp(-near * near) * hole.strain * (9 + 1.6f * sin(level.scene.time * 55))
            }
            if (step == 0 && up == -1) moveTo(x, up * wide) else lineTo(x, up * wide)
        }
    }
    side(-1, -reach, reach)
    side(1, reach, -reach)
    close()
}

private const val STEPS = 90

private fun Canvas.pipe(level: LeakyBar) {
    val scene = level.scene
    val reach = scene.reach
    val glass = outline(level)
    drawPath(glass, scene.line(scene.ground, 8f))
    drawPath(glass, scene.solid(scene.ground))
    drawPath(glass, scene.solid(scene.track))
    withClip(glass) {
        val edge = -reach + 2 * reach * level.level / Level.FULL
        if (level.level > 0) {
            // It comes as a wave does, lower in front
            drawPath(from(-reach, 40f) {
                lineTo(-reach, -40f)
                lineTo(edge - 12, -40f)
                quadTo(edge - 8 + 5 * sin(scene.time * 9), 0f, edge, 40f)
                close()
            }, scene.solid(scene.fill))
            val bubble = scene.line(scene.ground.faded(0.4f), 2.4f)
            for (index in 0 until 12) {
                val x = -reach + (index * 97 + scene.time * 62) % (2 * reach)
                if (x < edge - 22) drawCircle(x, 7f * sin(index * 2.3f + scene.time * 2), 2.5f + index % 3, bubble)
            }
        }
        drawLine(-reach + 12, -PIPE + 7, reach - 12, -PIPE + 7, scene.line(scene.ink.faded(0.22f), 3.5f))
    }
    // Its joints, where it will not burst
    for (joint in listOf(0f, 0.09f, 0.48f, 0.78f, 1f)) withTranslation(-reach + 2 * reach * joint, 0f) {
        drawRoundRect(-10f, -PIPE - 10, 10f, PIPE + 10, 5f, 5f, scene.solid(scene.ground))
        drawRoundRect(-6f, -PIPE - 7, 6f, PIPE + 7, 4f, 4f, scene.solid(scene.shade(0.55f)))
        for (side in listOf(-1, 1)) drawCircle(0f, side * (PIPE + 1), 2.2f, scene.solid(scene.ground))
    }
}

/** Where the water comes from: a wheel that somebody has left open. */
private fun Canvas.tap(level: LeakyBar) {
    val scene = level.scene
    val metal = scene.shade(0.45f)
    val x = -scene.reach + 32
    drawRect(scene.edges.left - 4, -PIPE + 2, -scene.reach, PIPE - 2, scene.solid(metal))
    drawLine(x, -PIPE, x, -48f, scene.line(metal, 9f))
    drawRoundRect(x - 14, -PIPE - 9, x + 14, -PIPE + 3, 4f, 4f, scene.solid(metal))
    withTranslation(x, -54f) {
        drawCircle(0f, 0f, 24f, scene.solid(scene.ground))
        withRotation(level.wheel) {
            for (spoke in 0..2) withRotation(spoke * 60f) { drawLine(0f, -18f, 0f, 18f, scene.line(scene.fill, 4.5f)) }
        }
        drawCircle(0f, 0f, 19f, scene.line(scene.fill, 6f))
        drawCircle(0f, 0f, 5f, scene.solid(scene.ink))
    }
}

/** Its needle goes up with the bar, and trembles when it is about to burst. */
private fun Canvas.gauge(level: LeakyBar) {
    val scene = level.scene
    val x = scene.reach - 26
    drawLine(x, -PIPE, x, -40f, scene.line(scene.shade(0.45f), 9f))
    withTranslation(x, -62f) {
        drawCircle(0f, 0f, 30f, scene.solid(scene.shade(0.45f)))
        drawCircle(0f, 0f, 25f, scene.solid(scene.ground))
        for (mark in 0..8) {
            val at = (150 + mark * 30) * PI.toFloat() / 180
            drawLine(20 * cos(at), 20 * sin(at), 16 * cos(at), 16 * sin(at), scene.line(if (mark > 5) scene.fill else scene.shade(0.6f), 3f))
        }
        val strain = level.holes.maxOf { max(it.strain, it.loose) }
        withRotation(150 + 2.4f * level.level + strain * 7 * sin(scene.time * 60)) { drawLine(-4f, 0f, 17f, 0f, scene.line(scene.ink, 3.6f)) }
        drawCircle(0f, 0f, 4f, scene.solid(scene.ink))
    }
}

/** Hardly seen at first, then it opens. */
private fun Canvas.crack(level: LeakyBar, hole: LeakyBar.Hole) {
    val scene = level.scene
    val wide = if (hole.isOpen) 1f else hole.strain * 0.7f
    if (wide > 0) {
        val dark = scene.line(scene.ground, 2.6f)
        for (ray in 0 until 6) {
            val at = ray * 1.05f + 0.4f
            val far = (11 + ray % 3 * 4) * wide
            drawPath(through(5 * cos(at) * wide, 5 * sin(at) * wide, far * 0.6f * cos(at + 0.25f), far * 0.6f * sin(at + 0.25f), far * cos(at), far * sin(at), isClosed = false), dark)
        }
    }
    if (hole.isOpen) drawPath(through(-7f, -3f, -2f, -8f, 4f, -6f, 8f, 1f, 3f, 7f, -5f, 6f), scene.solid(scene.ground))
}

/** An arch that grows with the pressure. */
private fun Canvas.jet(level: LeakyBar, hole: LeakyBar.Hole) {
    val scene = level.scene
    val falls = level.falls(hole)
    val from = level.x(hole)
    fun strand(share: Float) = from(from, 0f) {
        for (step in 0..18) {
            val (x, y) = level.jet(hole, falls * step / 18)
            lineTo(from + (x - from) * share + sin(step * 1.1f - scene.time * 30) * 1.4f, min(y, level.surface))
        }
    }
    val main = strand(1f)
    // In front of the pipe, which is full of the same water
    drawPath(main, scene.line(scene.ground, 20f))
    drawPath(main, scene.line(scene.fill, 10f))
    for (share in listOf(0.91f, 1.09f)) drawPath(strand(share), scene.line(scene.fill, 4f))
}

/** What the finger flattens comes out all around it. */
private fun Canvas.squirts(level: LeakyBar, hole: LeakyBar.Hole) {
    val scene = level.scene
    val left = 1 - min(1f, hole.held / level.patch)
    for (ray in 0 until 10) {
        val side = if (ray < 5) 0f else 180f
        withRotation(side - 52 + ray % 5 * 26) {
            val far = 27 + (22 + 14 * sin(scene.time * 50 + ray * 2)) * left
            if (left > 0.1f) drawPath(through(24f, -3.5f, far, 0f, 24f, 3.5f), scene.solid(scene.fill))
        }
    }
}

/** It comes by stages: its two halves, then a bolt on each side; and holds. */
private fun Canvas.clamp(level: LeakyBar, hole: LeakyBar.Hole, done: Float) {
    val scene = level.scene
    val apart = (1 - min(1f, done / LeakyBar.BOLTS.first)).let { it * it } * 40
    val beat = 1 + 0.22f * exp(-hole.mended * 9) * if (hole.isShut) 1 else 0
    withRotation(hole.loose * 9 * sin(scene.time * 48)) {
        scale(beat, beat)
        for (side in listOf(-1, 1)) withTranslation(0f, side * (apart + hole.loose * 5)) {
            drawRoundRect(-22f, if (side < 0) -PIPE - 9 else -1f, 22f, if (side < 0) 1f else PIPE + 9, 7f, 7f, scene.solid(scene.ground))
            drawRoundRect(-18f, if (side < 0) -PIPE - 5 else 1f, 18f, if (side < 0) -1f else PIPE + 5, 5f, 5f, scene.solid(scene.shade(0.6f)))
            val comes = if (side < 0) LeakyBar.BOLTS.first else LeakyBar.BOLTS.second
            val bolt = ((done - comes) / 0.2f).coerceIn(0f, 1f)
            if (bolt > 0) withTranslation(0f, side * (PIPE + 9 + (1 - bolt) * 22 + hole.loose * 9)) {
                withRotation(bolt * 180 + hole.loose * 500) {
                    drawRoundRect(-9f, -7f, 9f, 7f, 3f, 3f, scene.solid(scene.ground))
                    drawRoundRect(-6.5f, -4.5f, 6.5f, 4.5f, 2f, 2f, scene.solid(scene.ink))
                }
            }
        }
    }
}

private fun Canvas.puddle(level: LeakyBar) {
    val scene = level.scene
    val edges = scene.edges
    val water = from(edges.left - 4, edges.bottom + 4) {
        var x = edges.left - 4
        while (x < edges.right + 20) {
            lineTo(x, level.surface + sin(x * 0.035f + scene.time * 2.4f) * 2.4f + sin(x * 0.09f - scene.time * 3) * 1.2f)
            x += 9
        }
        lineTo(edges.right + 20, edges.bottom + 4)
        close()
    }
    drawPath(water, scene.line(scene.ground, 6f))
    drawPath(water, scene.solid(scene.fill))
}

/** Half under water; it jumps when it is touched, and when the work is done. */
private fun Canvas.duck(level: LeakyBar) {
    val scene = level.scene
    val bob = sin(scene.time * 2.6f) * 2.5f
    withTranslation(level.duck, level.surface + bob - level.hop + 4) {
        val face = level.facing
        scale((if (abs(face) < 0.25f) (if (face < 0) -0.25f else 0.25f) else face) * 1.2f, 1.2f)
        withRotation(sin(scene.time * 2.6f + 1) * 3 - min(16f, level.hop * 0.4f)) {
            part(scene, from(-31f, -19f) {
                cubicTo(-22f, -12f, -12f, -16f, -2f, -15f)
                lineTo(22f, -15f)
                cubicTo(26f, 2f, 14f, 12f, -4f, 12f)
                cubicTo(-22f, 12f, -30f, 0f, -31f, -19f)
                close()
            }, scene.ink)
            drawCircle(14f, -27f, 17f, scene.solid(scene.ground))
            drawCircle(14f, -27f, 13.5f, scene.solid(scene.ink))
            drawLine(14f, -16f, 12f, -8f, scene.line(scene.ink, 15f))
            // It quacks as long as it is in the air
            val open = if (level.hop > 0) 6f else 0f
            part(scene, through(27f, -29f - open * 0.3f, 39f, -27f - open, 27f, -25f), scene.fill, 3f, 2f)
            if (open > 0) part(scene, through(27f, -25f, 37f, -20f, 27f, -22f), scene.fill, 3f, 0f)
            // Up at what leaks
            val leak = level.holes.firstOrNull { it.isOpen || it.loose > 0 }
            val up = if (leak != null) 2f else 0f
            drawCircle(18f, -30f - up, 2.8f, scene.solid(scene.ground))
            withTranslation(-4f, -7f) {
                withRotation(if (level.hop > 0) 32 + 26 * sin(scene.time * 38) else 4 * sin(scene.time * 2.6f)) {
                    drawPath(from(6f, -5f) { cubicTo(2f, 9f, -14f, 9f, -20f, -4f); quadTo(-8f, -2f, 6f, -5f); close() }, scene.solid(scene.shade(0.7f)))
                }
            }
        }
    }
}
