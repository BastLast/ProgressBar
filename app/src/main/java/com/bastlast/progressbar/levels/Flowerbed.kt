package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.RectF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/** The flowers of [LinkedPieces] in their box, which is the bar, and the roots that link them below. */
internal class Flowerbed(private val scene: Scene, private val count: Int) {
    private val pitch get() = 2 * scene.reach / count
    private val size get() = min(1f, pitch / 122)
    private fun x(flower: Int) = (flower - (count - 1) / 2f) * pitch

    /** The flowers are not as tall as each other. */
    private fun high(flower: Int) = 66f + listOf(6f, -6f, 10f, -2f, 4f)[flower % 5]
    private val still = Stamp(scene, { RectF(scene.edges.left, TOP - 4, scene.edges.right, scene.edges.bottom) }, isGround = true) { ground() }
    private val petals = Stamp(scene, 40f) {
        for (petal in 0..6) withRotation(petal * 360f / 7) {
            drawOval(-11f, -36f, 11f, -8f, scene.solid(scene.ground))
            drawOval(-9f, -34f, 9f, -8f, scene.solid(scene.fill))
        }
    }

    /** Where the bee is, and where it goes. */
    private var beeX = 0f
    private var beeY = -20f
    private var goal = 2
    private var stay = 0f

    fun live(seconds: Float, shown: FloatArray) {
        stay -= seconds
        if (stay < 0 || shown[goal] < 0.5f) {
            stay = 2.2f
            goal = shown.indices.filter { shown[it] > 0.5f && it != goal }.randomOrNull() ?: goal
        }
        beeX = beeX.towards(x(goal) + sin(scene.time * 2.1f) * 30, 2.4f, seconds)
        beeY = beeY.towards(TOP - high(goal) - 46 + cos(scene.time * 3.3f) * 9, 3f, seconds)
    }

    fun draw(canvas: Canvas, shown: FloatArray, touched: Int, since: Float, beating: Int?) = canvas.run {
        still.lay(this)
        // What goes along the roots
        val pulse = (1 - since * 1.8f).coerceIn(0f, 1f)
        if (touched >= 0 && pulse > 0) for (way in -1..1 step 2) if (touched + way in 0 until count) root(min(touched, touched + way), scene.fill.faded(pulse), 6f)
        for (flower in 0 until count) {
            val side = pitch / 2 - 4
            val isNext = flower == beating
            val beat = if (isNext) maxOf(0f, sin(scene.time * 7)) else 0f
            withTranslation(x(flower), 0f) {
                if (shown[flower] > 0.02f) drawRoundRect(-side * shown[flower], TOP + 5, side * shown[flower], LOW - 5, 7f, 7f, scene.solid(scene.fill))
                val push = if (flower == touched) sin((since * 5).coerceAtMost(1f) * PI.toFloat()) * 0.1f else 0f
                withTranslation(0f, TOP) { withScale(1 + push + beat * 0.12f, 1 - push + beat * 0.12f) { flower(flower, shown[flower]) } }
            }
        }
        bee()
    }

    private fun Canvas.flower(flower: Int, open: Float) {
        val high = high(flower) * size
        val sway = sin(scene.time * 1.4f + flower * 1.1f) * 3 * (0.4f + open)
        withRotation(sway) {
            val stem = from(0f, 4f) { quadTo(-5f * size, -high / 2, 0f, -high) }
            drawPath(stem, scene.line(scene.shade(0.5f), 6f * size))
            for (side in -1..1 step 2) withTranslation(-2f, -high * (if (side < 0) 0.3f else 0.46f)) {
                withScale(side * size, size) { drawPath(LEAF, scene.solid(scene.shade(0.5f))) }
            }
            withTranslation(0f, -high) {
                withScale(size, size) {
                    // Shut, it hangs its head; open, it looks up
                    withRotation((1 - open) * 24) {
                        if (open > 0.05f) withScale(open, open) { withRotation(scene.time * 4 + flower * 20) { petals.lay(this) } }
                        if (open < 0.6f) bud(1 - open)
                        drawCircle(0f, 0f, 15.5f, scene.solid(scene.ground))
                        drawCircle(0f, 0f, 13.5f, scene.solid(if (open > 0.5f) scene.ink else scene.shade(0.45f)))
                        face(open)
                    }
                }
            }
        }
    }

    private fun Canvas.bud(shut: Float) = withScale(shut, shut) {
        drawPath(BUD, scene.line(scene.ground, 5f))
        drawPath(BUD, scene.solid(scene.shade(0.3f)))
    }

    private fun Canvas.face(open: Float) {
        val dark = scene.line(scene.ground, 2.2f)
        for (side in -1..1 step 2) if (open > 0.5f) drawCircle(side * 4.6f, -2f, 1.9f, scene.solid(scene.ground)) else drawLine(side * 4.6f - 2.5f, -1f, side * 4.6f + 2.5f, -1f, dark)
        if (open > 0.5f) drawArc(-5f, -2.5f, 5f, 6.5f, 20f, 140f, false, dark) else drawLine(-2f, 5f, 2f, 5f, dark)
    }

    private fun Canvas.bee() = withTranslation(beeX, beeY) {
        val side = if (x(goal) + sin(scene.time * 2.1f) * 30 > beeX) 1f else -1f
        withScale(side, 1f) {
            val wing = abs(sin(scene.time * 38))
            withRotation(-24f) { drawOval(-7f, -17f * (0.5f + wing / 2), 3f, -4f, scene.solid(scene.ink.faded(0.6f))) }
            drawOval(-11f, -7f, 11f, 7f, scene.solid(scene.ground))
            drawOval(-9f, -5.5f, 9f, 5.5f, scene.solid(scene.shade(0.85f)))
            for (x in listOf(-3.5f, 1.5f)) drawLine(x, -4f, x, 4f, scene.line(scene.ground, 2.6f))
            drawCircle(6f, -1f, 1.2f, scene.solid(scene.ground))
        }
    }

    /** Two neighbours hold each other by this one. */
    private fun Canvas.root(left: Int, colour: Int, width: Float) {
        val from = x(left)
        val to = x(left + 1)
        drawPath(from(from, LOW) { cubicTo(from + pitch * 0.1f, LOW + 62, to - pitch * 0.1f, LOW + 62, to, LOW) }, scene.line(colour, width))
    }

    /** The earth is cut open, to see what goes on there. */
    private fun Canvas.ground() {
        drawRect(scene.edges.left, TOP + 14, scene.edges.right, scene.edges.bottom, scene.solid(scene.shade(0.09f)))
        for ((stone, y) in listOf(-0.93f to 186f, -0.52f to 214f, -0.1f to 204f, 0.34f to 216f, 0.62f to 200f, 0.95f to 180f)) drawOval(stone * scene.reach - 9, y - 5, stone * scene.reach + 9, y + 5, scene.solid(scene.shade(0.17f)))
        for (left in 0 until count - 1) root(left, scene.shade(0.38f), 5f)
        for (flower in 0 until count) for (way in -1..1) drawPath(from(x(flower), LOW - 2) { quadTo(x(flower) + way * 10, LOW + 12, x(flower) + way * 14 + 3, LOW + 26) }, scene.line(scene.shade(0.28f), 3f))
        val side = pitch / 2 - 1
        for (flower in 0 until count) {
            drawRoundRect(x(flower) - side, TOP, x(flower) + side, LOW, 10f, 10f, scene.solid(scene.ground))
            drawRoundRect(x(flower) - side + 2, TOP + 2, x(flower) + side - 2, LOW - 2, 9f, 9f, scene.solid(scene.track))
        }
    }

    /** In the HARDCORE mode: the can, and the drops that are left in it. */
    fun can(canvas: Canvas, drops: Int, all: Int, since: Float) = canvas.withTranslation(scene.reach - 62, -112f) {
        val tip = (1 - since * 3).coerceIn(0f, 1f)
        withRotation(-26 * tip) {
            val metal = scene.shade(0.6f)
            drawPath(through(-26f, -14f, 20f, -14f, 24f, 24f, -30f, 24f), scene.solid(metal))
            drawLine(-26f, 12f, -54f, -12f, scene.line(metal, 8f))
            drawLine(-61f, -8f, -49f, -20f, scene.line(metal, 7f))
            drawPath(from(18f, -8f) { cubicTo(52f, -16f, 48f, 22f, 24f, 16f) }, scene.line(metal, 6f))
        }
        for (drop in 0 until all) withTranslation(-46f + drop * 17, 44f) {
            drawPath(DROP, scene.solid(if (drop < drops) scene.fill else scene.track))
        }
    }

    internal companion object {
        private const val TOP = 122f
        private const val LOW = 152f
        const val MIDDLE = (TOP + LOW) / 2
        private val LEAF = from(0f, 0f) {
            quadTo(6f, -16f, 26f, -14f)
            quadTo(20f, 4f, 0f, 0f)
            close()
        }
        private val BUD = from(-15f, 4f) {
            cubicTo(-22f, -14f, -8f, -26f, 0f, -36f)
            cubicTo(8f, -26f, 22f, -14f, 15f, 4f)
            close()
        }
        private val DROP: Path = from(0f, -10f) {
            cubicTo(7f, 0f, 7f, 8f, 0f, 8f)
            cubicTo(-7f, 8f, -7f, 0f, 0f, -10f)
            close()
        }
    }
}
