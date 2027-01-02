package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.RectF
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * What the padlock of [UnlockedPadlock] holds: a gate, all alone in the middle of a meadow. The path goes round it: nobody
 * ever needed the code. Where the padlock is really locked, the gate has its fence.
 */
internal class Gate(private val scene: Scene, private val isFenced: Boolean) {
    private val still = Stamp(scene, { scene.edges }, isGround = true) { meadow() }
    private val leaf = Stamp(scene, { RectF(-half - 6, 4f, half + 6, GROUND) }) { leaf() }
    private val half get() = scene.reach - 22

    /** It opens around its left post, from 0 to 1. */
    fun draw(canvas: Canvas, open: Float) = canvas.run {
        still.lay(this)
        // A bird, which comes this way for fun
        val way = (scene.time / 9) % 1
        withTranslation(scene.edges.left - 20 + way * (scene.edges.width() + 40), -18 + sin(scene.time * 1.3f) * 9) {
            val wing = sin(scene.time * 11) * 7
            drawPath(from(-13f, -wing) { quadTo(-6f, -5f, 0f, 0f); quadTo(6f, -5f, 13f, -wing) }, scene.line(scene.shade(0.45f), 3.5f))
        }
        withScale(1 - 0.78f * open * open * (3 - 2 * open), 1f, -half, 0f) { leaf.lay(this) }
        for (side in -1..1 step 2) withTranslation(side * (scene.reach - 8), 0f) {
            drawRoundRect(-15f, -24f, 15f, GROUND + 10, 5f, 5f, scene.solid(scene.ground))
            drawRoundRect(-11f, -20f, 11f, GROUND + 7, 4f, 4f, scene.solid(scene.shade(0.42f)))
            drawPath(through(-13f, -18f, 0f, -34f, 13f, -18f), scene.solid(scene.shade(0.55f)))
        }
        // What the padlock hangs from
        drawRoundRect(-34f, 12f, 34f, 34f, 5f, 5f, scene.solid(scene.ground))
        drawRoundRect(-30f, 14f, 30f, 30f, 4f, 4f, scene.solid(scene.shade(0.5f)))
        for (x in listOf(-21f, 21f)) drawCircle(x, 22f, 3f, scene.solid(scene.ground))
    }

    private fun Canvas.leaf() {
        val count = 13
        val wide = 2 * half / count
        for (plank in 0 until count) {
            val x = -half + plank * wide
            drawRoundRect(x + 2, 12f + plank * 7 % 4, x + wide - 2, GROUND - 6 - plank * 5 % 7, 3f, 3f, scene.solid(scene.shade(if (plank % 3 == 1) 0.2f else 0.16f)))
            drawLine(x + wide * 0.35f, 60f + plank * 37 % 120, x + wide * 0.35f, 90f + plank * 37 % 120, scene.line(scene.shade(0.1f), 2.5f))
        }
        val rail = scene.line(scene.shade(0.3f), 13f)
        drawLine(-half + 8, GROUND - 32, half - 8, GROUND - 32, rail)
        drawLine(-half + 8, GROUND - 34, half - 8, 34f, rail)
        for (y in listOf(52f, GROUND - 60)) drawLine(-half - 4, y, -half + 44, y, scene.line(scene.shade(0.5f), 9f))
    }

    private fun Canvas.meadow() {
        val edges = scene.edges
        // Hills, and the sun behind them
        drawCircle(scene.reach * 0.3f, 70f, 62f, scene.solid(scene.fill.faded(0.6f)))
        drawPath(from(edges.left, 130f) {
            cubicTo(edges.left * 0.5f, 60f, edges.left * 0.2f, 150f, edges.right * 0.2f, 120f)
            cubicTo(edges.right * 0.5f, 90f, edges.right * 0.8f, 150f, edges.right, 96f)
            lineTo(edges.right, edges.bottom)
            lineTo(edges.left, edges.bottom)
            close()
        }, scene.solid(scene.shade(0.07f)))
        drawRect(edges.left, GROUND - 14, edges.right, edges.bottom, scene.solid(scene.shade(0.14f)))
        if (isFenced) {
            for (side in -1..1 step 2) for (pale in 0..3) {
                val x = side * (scene.reach + 16 + pale * 22)
                drawRoundRect(x - 8, -6f, x + 8, GROUND + 4, 3f, 3f, scene.solid(scene.shade(0.3f)))
                drawLine(x - 14, 40f, x + 14, 40f, scene.line(scene.shade(0.3f), 8f))
                drawLine(x - 14, 200f, x + 14, 200f, scene.line(scene.shade(0.3f), 8f))
            }
        } else {
            // The path everybody takes
            drawPath(from(edges.left, GROUND + 6) {
                cubicTo(edges.left * 0.5f, GROUND + 26, edges.right * 0.4f, GROUND + 34, edges.right * 0.86f, GROUND + 14)
                cubicTo(edges.right * 0.96f, GROUND + 8, edges.right * 0.98f, GROUND - 4, edges.right * 0.9f, GROUND - 14)
                lineTo(edges.right * 0.945f, GROUND - 14)
                cubicTo(edges.right * 1.06f, GROUND + 6, edges.right, GROUND + 22, edges.right * 0.88f, GROUND + 28)
                cubicTo(edges.right * 0.4f, GROUND + 54, edges.left * 0.5f, GROUND + 46, edges.left, GROUND + 26)
                close()
            }, scene.solid(scene.shade(0.3f)))
        }
        for ((index, share) in listOf(-0.97f, -0.7f, -0.42f, -0.1f, 0.24f, 0.56f, 0.8f).withIndex()) for (blade in -1..1) {
            val x = share * edges.right
            val lean = blade * 0.5f + (index % 2 - 0.5f) * 0.2f
            drawLine(x + blade * 4, GROUND - 10, x + blade * 4 + sin(lean * PI.toFloat() / 2) * 14, GROUND - 10 - cos(lean) * 15, scene.line(scene.shade(0.4f), 3f))
        }
    }

    private companion object {
        const val GROUND = 258f
    }
}
