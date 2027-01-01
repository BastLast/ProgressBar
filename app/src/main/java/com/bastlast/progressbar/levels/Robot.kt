package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** The robot of [UsbKey], whose battery is the bar: its origin is the middle of its socket, by the height. */
internal class Robot(private val scene: Scene, private val lamps: Int) {
    private var life = 0f
    private var bump = 0f
    private var isCross = false

    /** Seconds since it woke up. */
    var awakeFor = 0f
        private set
    private var open = 0f

    fun step(seconds: Float, bump: Float, isAwake: Boolean, isCross: Boolean) {
        life += seconds
        this.bump = bump
        this.isCross = isCross
        if (isAwake) awakeFor += seconds
        // It half opens an eye each time it is pushed
        open = open.towards(if (isAwake || bump > 0 || isCross) 1f else 0f, 12f, seconds)
    }

    fun Canvas.paint(socket: Float, end: Float, jolt: Float, lit: Int) {
        val dark = scene.shade(0.3f)
        val middle = (socket + end) / 2 + 8
        val joy = (awakeFor * 4).coerceAtMost(1f)
        workshop(scene)
        withTranslation(jolt, -abs(sin(awakeFor * 9)) * 9 * joy) {
            for (side in listOf(-1, 1)) {
                val x = middle + side * 74
                drawLine(x, 70f, x, 108f, scene.line(scene.ground, 30f))
                drawLine(x, 70f, x, 108f, scene.line(scene.shade(0.45f), 22f))
                drawRoundRect(x - 27, 104f, x + 27, 122f, 9f, 9f, scene.solid(dark))
            }
            drawRoundRect(socket + 2, -66f, end + 12, 84f, 30f, 30f, scene.solid(scene.ground))
            drawRoundRect(socket + 6, -62f, end + 8, 80f, 26f, 26f, scene.solid(dark))
            for (lamp in 0 until lamps) {
                val x = middle - (lamps - 1) * 13f + lamp * 26
                drawCircle(x, 64f, 7f, scene.solid(scene.ground))
                drawCircle(x, 64f, 4.5f, scene.solid(if (lamp < lit) scene.fill else scene.shade(0.15f)))
            }
            if (lamps == 0) for (slit in 0..2) drawLine(middle - 32, 57f + slit * 8, middle + 32, 57f + slit * 8, scene.line(scene.shade(0.17f), 3f))
            arm(end - 8, joy)
            withTranslation(middle + 10, -68f) { head(joy) }
        }
    }

    private fun Canvas.arm(x: Float, joy: Float) {
        val swing = 8 + joy * 148 + sin(life * 11) * 9 * joy
        withRotation(-swing, x, -44f) {
            drawLine(x, -44f, x, 22f, scene.line(scene.ground, 25f))
            drawLine(x, -44f, x, 22f, scene.line(scene.shade(0.45f), 18f))
            drawArc(x - 14, 20f, x + 14, 48f, 130f, 280f, false, scene.line(scene.ground, 16f))
            drawArc(x - 14, 20f, x + 14, 48f, 130f, 280f, false, scene.line(scene.ink, 8f))
        }
    }

    /** Its origin is its neck. */
    private fun Canvas.head(joy: Float) {
        val isNo = bump > 0 && awakeFor == 0f
        val nod = if (isNo) sin(bump * 26) * 9 else if (awakeFor > 0) sin(life * 6) * 4 else 7 + sin(life * 1.6f) * 2
        drawLine(0f, 2f, 0f, -12f, scene.line(scene.shade(0.45f), 22f))
        withRotation(if (isNo) 0f else nod, 0f, -6f) {
            translate(if (isNo) nod else 0f, 0f)
            drawLine(0f, -66f, 0f, -80f, scene.line(scene.shade(0.45f), 4f))
            drawCircle(0f, -84f, 7f, scene.solid(if (awakeFor > 0 || isCross && life % 0.3f < 0.15f) scene.fill else scene.shade(0.3f)))
            drawRoundRect(-58f, -72f, 58f, -4f, 20f, 20f, scene.solid(scene.ground))
            drawRoundRect(-54f, -68f, 54f, -8f, 17f, 17f, scene.solid(scene.shade(0.78f)))
            drawRoundRect(-44f, -59f, 44f, -25f, 15f, 15f, scene.solid(scene.ground))
            for (side in listOf(-1f, 1f)) {
                drawRoundRect(side * 58 - 5, -48f, side * 58 + 5, -28f, 4f, 4f, scene.solid(scene.shade(0.45f)))
                val x = side * 20
                when {
                    awakeFor > 0 -> drawPath(from(x - 8, -38f) { quadTo(x, -52f, x + 8, -38f) }, scene.line(scene.fill, 5f))
                    open < 0.2f -> drawLine(x - 8, -40f, x + 8, -40f, scene.line(scene.shade(0.6f), 4f))
                    else -> {
                        drawCircle(x, -42f, 9f * open, scene.solid(scene.fill))
                        // It squints at the key
                        drawCircle(x - 4 * open, -40f, 4f * open, scene.solid(scene.ground))
                        if (isNo || isCross) drawLine(x - side * 11, -50f, x + side * 9, -57f, scene.line(scene.ground, 7f))
                    }
                }
            }
            if (awakeFor > 0) drawPath(from(-15f, -19f) { quadTo(0f, -9f, 15f, -19f) }, scene.line(scene.ground, 4f))
            else if (isNo || isCross) drawPath(through(-15f, -16f, -8f, -20f, 0f, -14f, 8f, -20f, 15f, -16f, isClosed = false), scene.line(scene.ground, 3.5f))
            else drawLine(-10f, -17f, 10f, -17f, scene.line(scene.ground, 3.5f))
        }
        if (open < 0.2f && awakeFor == 0f) for (letter in 0..1) {
            val age = (life * 0.32f + letter * 0.5f) % 1
            drawText("z", 72 + sin(age * 5) * 5 + age * 10, -50 - age * 40, scene.lettering(scene.ink.faded(sin(age * PI.toFloat()) * 0.7f), 17 + age * 12))
        }
    }
}

private val WRENCH = told("M -6 46 L -6 -8 C -18 -16 -18 -34 -8 -42 L -8 -24 L 8 -24 L 8 -42 C 18 -34 18 -16 6 -8 L 6 46 Q 0 54 -6 46 Z")
private val DRIVER = told("M -8 -44 L 8 -44 L 9 -8 L 3 -4 L 3 36 L -3 36 L -3 -4 L -9 -8 Z")

/** A wall with its tools, and the floor. */
private fun Canvas.workshop(scene: Scene) {
    val edges = scene.edges
    val far = scene.shade(0.15f)
    drawLine(-scene.reach + 10, -150f, -110f, -150f, scene.line(far, 7f))
    withTranslation(-scene.reach + 48, -96f) { rotate(4f); drawPath(WRENCH, scene.solid(far)) }
    withTranslation(-scene.reach + 104, -98f) { rotate(-3f); drawPath(DRIVER, scene.solid(far)) }
    withTranslation(-scene.reach + 166, -104f) { drawCircle(0f, 0f, 26f, scene.line(far, 10f)); drawCircle(0f, 0f, 12f, scene.line(far, 5f)) }
    drawRect(edges.left, 120f, edges.right, edges.bottom, scene.solid(scene.shade(0.13f)))
}
