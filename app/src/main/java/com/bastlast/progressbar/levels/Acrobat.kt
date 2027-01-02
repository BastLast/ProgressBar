package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** The moustachioed acrobat of [RubberBand]: his origin is between his feet. */
internal class Acrobat(private val scene: Scene) {
    enum class Pose { BALANCE, FLY, HANG }

    internal companion object {
        const val SIZE = 1.15f

        val SUIT = told("M -13 -50 Q 0 -46 13 -50 L 9 -24 L 10 -14 L -10 -14 L -9 -24 Z")
        val MOUSTACHE = told("M 0 -57 C 4 -61 8 -59 13 -62 C 12 -55 5 -52 0 -55 C -5 -52 -12 -55 -13 -62 C -8 -59 -4 -61 0 -57 Z")
        val HAT = told("M -8 -71 L -10 -89 Q 0 -92 10 -89 L 8 -71 Z")
    }

    var life = 0f
        private set

    /** From 1, just frightened, to 0. */
    var fright = 0f

    fun step(seconds: Float) {
        life += seconds
        fright = (fright - seconds * 1.4f).coerceAtLeast(0f)
    }

    fun Canvas.stand(x: Float, y: Float, pose: Pose, squeezed: Float, turn: Float) = withTranslation(x, y) {
        scale(SIZE, SIZE)
        val wobble = if (pose == Pose.BALANCE) sin(life * 2.1f) * 3 + sin(life * 26) * 7 * fright else 0f
        withRotation(turn, 0f, if (pose == Pose.HANG) -95f else -42f) {
            withRotation(wobble) {
                val low = squeezed * 12
                limbs(pose, low, wobble)
                withTranslation(0f, low) {
                    part(scene, SUIT, scene.fill, round = 2f)
                    for (stripe in 0..2) drawLine(-9f, -43f + stripe * 9, 9f, -43f + stripe * 9, scene.line(scene.ground, 3f))
                    head(squeezed)
                }
            }
        }
    }

    private fun Canvas.limbs(pose: Pose, low: Float, wobble: Float) {
        val kick = if (pose == Pose.BALANCE) 0f else sin(life * 9) * 5
        for (side in listOf(-1f, 1f)) {
            val footX = if (pose == Pose.BALANCE) side * 7 else side * 5 + kick * side
            val knee = side * (8 + low * 0.9f)
            val (handX, handY) = when (pose) {
                Pose.BALANCE -> side * 34 to -47 + low - side * wobble * 1.5f - fright * 16
                Pose.FLY -> side * 20 to -84f
                Pose.HANG -> side * 15 to -95f
            }
            for (layer in 0..1) {
                val colour = if (layer == 0) scene.ground else scene.ink
                val wide = if (layer == 0) 13f else 7f
                drawLine(side * 5, -17 + low, knee, -9 + low / 2, scene.line(colour, wide))
                drawLine(knee, -9 + low / 2, footX, -2f, scene.line(colour, wide))
                drawLine(side * 11, -46 + low, handX, handY, scene.line(colour, wide - 1))
            }
        }
        if (pose != Pose.BALANCE) return
        // The pole he balances with
        val tilt = wobble * 1.5f
        drawLine(-58f, -50 + low + tilt * 1.7f - fright * 16, 58f, -50 + low - tilt * 1.7f - fright * 16, scene.line(scene.ground, 9f))
        drawLine(-58f, -50 + low + tilt * 1.7f - fright * 16, 58f, -50 + low - tilt * 1.7f - fright * 16, scene.line(scene.shade(0.55f), 4f))
    }

    private fun Canvas.head(squeezed: Float) {
        drawCircle(0f, -62f, 14f, scene.solid(scene.ground))
        drawCircle(0f, -62f, 11f, scene.solid(scene.ink))
        val isWorried = squeezed > 0.3f || fright > 0
        for (side in listOf(-1f, 1f)) drawCircle(side * 4, -65f, if (isWorried) 2.6f else 1.8f, scene.solid(scene.ground))
        drawPath(MOUSTACHE, scene.solid(scene.ground))
        if (isWorried) drawCircle(0f, -53.5f, 2.2f, scene.solid(scene.ground))
        withTranslation(0f, -squeezed * 3 - fright * 9) {
            part(scene, HAT, scene.shade(0.45f), round = 2f)
            drawLine(-9f, -76f, 9f, -76f, scene.line(scene.fill, 4f))
            drawLine(-14f, -71f, 14f, -71f, scene.line(scene.ground, 8f))
            drawLine(-14f, -71f, 14f, -71f, scene.line(scene.shade(0.45f), 4f))
        }
    }
}

private const val TENT = 19

/** The public, which looks up from under the rope, and the flags over it. */
internal fun Canvas.circus(scene: Scene, life: Float, isCheering: Boolean) {
    val edges = scene.edges
    // The edge of the tent
    val wide = edges.width() / TENT
    for (fold in 0 until TENT) {
        val x = edges.left + fold * wide
        drawPath(from(x, edges.top) { lineTo(x + wide, edges.top); lineTo(x + wide, edges.top + 8); quadTo(x + wide / 2, edges.top + 26, x, edges.top + 8); close() }, scene.solid(scene.shade(if (fold % 2 == 0) 0.24f else 0.13f)))
    }
    for (row in 0..1) {
        val colour = scene.shade(if (row == 0) 0.13f else 0.22f)
        var x = edges.left - 10 + row * 23
        var seat = row * 7
        while (x < edges.right + 40) {
            val up = if (isCheering) abs(sin(life * 11 + seat)) * 16 else sin(life * 1.6f + seat * 1.9f) * 2
            val y = edges.bottom - 34 + row * 24 - up
            drawCircle(x, y, 14f, scene.solid(colour))
            drawRoundRect(x - 20, y + 12, x + 20, y + 70, 16f, 16f, scene.solid(colour))
            if (isCheering) for (side in listOf(-1f, 1f)) drawLine(x + side * 17, y + 20, x + side * 21, y - 9, scene.line(colour, 8f))
            x += 46
            seat++
        }
    }
}

/** From the top of the tent to the one who is looked at. */
internal fun Canvas.spotlight(scene: Scene, x: Float, y: Float) {
    val top = scene.edges.top
    val source = x * 0.4f - 60
    val beam = from(source - 6, top) { lineTo(source + 6, top); lineTo(x + 62, y + 4); lineTo(x - 62, y + 4); close() }
    drawPath(beam, scene.solid(scene.ink.faded(0.07f)))
    drawOval(x - 62, y - 6, x + 62, y + 14, scene.solid(scene.ink.faded(0.1f)))
}

/** What the rope is tied to, with its flag. */
internal fun Canvas.pole(scene: Scene, x: Float) {
    val low = scene.edges.bottom
    drawLine(x, -54f, x, low, scene.line(scene.ground, 18f))
    drawLine(x, -54f, x, low, scene.line(scene.shade(0.4f), 10f))
    val wave = sin(scene.time * 4 + x) * 5
    drawPath(from(x + 3, -52f) { quadTo(x + 14, -56 + wave, x + 32, -42 + wave); quadTo(x + 14, -36 + wave / 2, x + 3, -32f); close() }, scene.solid(scene.fill))
    drawCircle(x, -56f, 8f, scene.solid(scene.ink))
    drawCircle(x, 0f, scene.dp(9), scene.solid(scene.ground))
    drawCircle(x, 0f, scene.dp(6), scene.solid(scene.ink))
}
