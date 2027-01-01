package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

private const val TOP = 192f

/** Around the pan of [Popcorn]: the bar is the rail its tools hang from; below, the stove, and the knob of its fire. */
internal class Kitchen(private val scene: Scene) {
    /** All that never moves. */
    private val still = Stamp(scene, { scene.edges.apply { top = TOP - 86 } }) {
        stove(scene)
        tub(scene)
        cob(scene)
    }

    /** With its knob [turned] from 0, shut, to 1, towards the flame. */
    fun draw(canvas: Canvas, turned: Float) {
        still.lay(canvas)
        canvas.knob(scene, 0f, 14f, turned, scene.ink)
        canvas.tools(scene)
    }
}

/** The colour of a hard grain: never that of a white one, even in the looks that have a single colour. */
internal val Scene.corn get() = if (fill == ink) shade(0.5f) else fill

private fun Canvas.stove(scene: Scene) {
    val edges = scene.edges
    // The worktop, and the cupboards
    drawRect(edges.left, TOP, edges.right, edges.bottom, scene.solid(scene.shade(0.1f)))
    drawRect(edges.left, TOP, edges.right, TOP + 7, scene.solid(scene.shade(0.3f)))
    for (side in -1..1 step 2) drawLine(side * 262f, TOP + 20, side * 312f, TOP + 20, scene.line(scene.shade(0.3f), 5f))
    drawRect(-196f, TOP + 7, 196f, edges.bottom, scene.solid(scene.shade(0.2f)))
    if (edges.bottom > 300) {
        // The oven, where the screen is high enough
        drawRoundRect(-160f, 262f, 160f, edges.bottom + 30, 14f, 14f, scene.solid(scene.shade(0.08f)))
        drawLine(-140f, 248f, 140f, 248f, scene.line(scene.shade(0.45f), 7f))
    }
    for (x in listOf(-132f, -84f, 84f, 132f)) knob(scene, x, 9f, 0f, scene.shade(0.38f))
    drawCircle(-34f, TOP + 30, 2.5f, scene.solid(scene.shade(0.5f)))
    withTranslation(36f, TOP + 21) { drawPath(FLAME, scene.solid(scene.fill)) }
    // The burner, and what the pan stands on
    drawRoundRect(-118f, TOP - 7, 118f, TOP + 1, 4f, 4f, scene.solid(scene.shade(0.45f)))
    for (x in listOf(-128f, 128f)) drawPath(through(x, TOP, x, 161f, x * 0.84f, 161f, isClosed = false), scene.line(scene.shade(0.3f), 6f))
}

private fun Canvas.knob(scene: Scene, x: Float, radius: Float, turned: Float, colour: Int) = withTranslation(x, TOP + 22) {
    drawCircle(0f, 0f, radius, scene.solid(colour))
    val angle = (-130 + 130 * turned) * PI.toFloat() / 180
    drawLine(cos(angle) * radius * 0.2f, sin(angle) * radius * 0.2f, cos(angle) * radius * 0.75f, sin(angle) * radius * 0.75f, scene.line(scene.ground, radius * 0.24f))
}

/** A ladle, a slice and a glove, which swing a little. */
private fun Canvas.tools(scene: Scene) {
    val grey = scene.shade(0.45f)
    for ((index, x) in listOf(34 - scene.reach, 72 - scene.reach, scene.reach - 40).withIndex()) withTranslation(x, 0f) {
        withRotation(sin(scene.time * 1.5f + index * 1.3f) * 3) {
            drawLine(0f, 2f, 0f, 16f, scene.line(grey, 3f))
            when (index) {
                0 -> {
                    drawLine(0f, 20f, 0f, 62f, scene.line(grey, 5f))
                    drawPath(LADLE, scene.solid(grey))
                }
                1 -> {
                    drawLine(0f, 20f, 0f, 52f, scene.line(grey, 5f))
                    drawRoundRect(-11f, 52f, 11f, 82f, 4f, 4f, scene.solid(grey))
                    for (slot in -1..1) drawLine(slot * 6f, 59f, slot * 6f, 74f, scene.line(scene.ground, 2.5f))
                }
                else -> {
                    drawPath(GLOVE, scene.solid(scene.fill))
                    drawPath(GLOVE, scene.line(scene.fill, 4f))
                    drawLine(-13f, 28f, 13f, 28f, scene.line(scene.ground, 3f))
                }
            }
        }
    }
}

/** What it is all for: a striped tub, still empty. */
private fun Canvas.tub(scene: Scene) = withTranslation(-252f, TOP) {
    drawPath(TUB, scene.line(scene.ground, 8f))
    drawPath(TUB, scene.solid(if (scene.fill == scene.ink) scene.shade(0.3f) else scene.ink))
    withClip(TUB) {
        for (stripe in -1..1) drawPath(through(stripe * 21f - 5.5f, -72f, stripe * 21f + 5.5f, -72f, stripe * 15f + 4f, 0f, stripe * 15f - 4f, 0f), scene.solid(scene.fill))
    }
    drawLine(-31f, -72f, 31f, -72f, scene.line(scene.ground, 7f))
    drawLine(-31f, -72f, 31f, -72f, scene.line(scene.shade(0.8f), 4f))
}

/** Where the grains come from. */
private fun Canvas.cob(scene: Scene) = withTranslation(272f, TOP) {
    withRotation(14f) {
        drawPath(COB, scene.solid(scene.corn))
        withClip(COB) {
            for (row in 0..5) drawLine(-20f, -66f + row * 11, 20f, -66f + row * 11, scene.line(scene.ground, 2f))
            for (row in -1..1) drawLine(row * 9f, -80f, row * 9f, 0f, scene.line(scene.ground, 2f))
        }
        drawPath(LEAVES, scene.line(scene.ground, 6f))
        drawPath(LEAVES, scene.solid(scene.shade(0.5f)))
    }
}

private val FLAME = from(0f, -9f) {
    cubicTo(2f, -4f, 7f, -1f, 6f, 4f)
    cubicTo(5f, 9f, -5f, 9f, -6f, 4f)
    cubicTo(-6f, 1f, -3f, 0f, -3f, -3f)
    cubicTo(-1f, -3f, 0f, -6f, 0f, -9f)
    close()
}
private val LADLE = from(-14f, 62f) {
    lineTo(14f, 62f)
    cubicTo(14f, 84f, -14f, 84f, -14f, 62f)
    close()
}
private val GLOVE = from(-13f, 18f) {
    lineTo(13f, 18f)
    lineTo(13f, 56f)
    cubicTo(13f, 74f, -9f, 74f, -9f, 56f)
    lineTo(-10f, 50f)
    cubicTo(-22f, 54f, -24f, 42f, -13f, 36f)
    close()
}
private val TUB = through(-30f, -72f, 30f, -72f, 21f, 0f, -21f, 0f)
private val COB = Path().apply { addRoundRect(-15f, -78f, 15f, 2f, 15f, 15f, Path.Direction.CW) }
private val LEAVES = from(-2f, 0f) {
    cubicTo(-22f, -6f, -24f, -32f, -20f, -48f)
    cubicTo(-10f, -38f, 0f, -24f, 2f, -8f)
    cubicTo(4f, -26f, 12f, -36f, 22f, -44f)
    cubicTo(24f, -24f, 20f, -6f, 6f, 0f)
    close()
}
