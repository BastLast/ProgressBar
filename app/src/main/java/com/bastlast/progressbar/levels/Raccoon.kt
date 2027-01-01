package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.RectF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * The burglar of [SafeCracking], hung by the tail from the bar, a stethoscope on the door. However the phone is turned,
 * it hangs down; and its ears tell, a little, what the hand feels.
 */
internal class Raccoon(private val scene: Scene) {
    private var swing = 0f
    private var twitch = 0f
    private var joy = 0f
    private var fear = 0f
    private val body = Stamp(scene, { RectF(-34f, -10f, 34f, 190f) }) { body(scene) }

    /** The phone is turned by so much; what is felt is from 0 to 1, as is how close the notch is. */
    fun live(seconds: Float, angle: Float, felt: Float, isGlad: Boolean, isAfraid: Boolean) {
        swing = swing.towards((-angle * 0.9f).coerceIn(-38f, 30f), 5f, seconds)
        twitch = twitch.towards(felt, 20f, seconds)
        joy = joy.towards(if (isGlad) 1f else 0f, 8f, seconds)
        fear = fear.towards(if (isAfraid) 1f else 0f, 12f, seconds)
    }

    fun draw(canvas: Canvas, near: Float) = canvas.run {
        val turn = swing + sin(scene.time * 1.7f) * 2.2f * (1 - fear)
        val (ear, handX, handY) = (turn * PI.toFloat() / 180).let { Triple(it, X - sin(it) * 104, cos(it) * 104) }
        // The tube goes from its ears to the door, whatever it does
        val earX = X - sin(ear) * 168
        val earY = cos(ear) * 168
        for ((colour, width) in listOf(scene.ground to 9f, scene.shade(0.75f) to 4f)) {
            drawPath(from(earX, earY) { cubicTo(earX + 44, earY + 34, DOOR - 40, 96f, DOOR + 26, 76f) }, scene.line(colour, width))
        }
        drawCircle(DOOR + 28, 76f, 14f, scene.solid(scene.ground))
        drawCircle(DOOR + 28, 76f, 11f, scene.solid(scene.shade(0.75f)))
        drawCircle(DOOR + 28, 76f, 5f, scene.solid(scene.shade(0.4f)))
        // An arm holds it there
        for ((colour, width) in listOf(scene.ground to 17f, scene.shade(0.5f) to 11f)) {
            drawPath(from(handX + 14, handY) { quadTo(handX + 34, handY + 20, DOOR + 16, 84f) }, scene.line(colour, width))
        }
        drawCircle(DOOR + 17, 84f, 7f, scene.solid(scene.shade(0.25f)))
        withTranslation(X, 0f) {
            withRotation(turn) {
                body.lay(this)
                withTranslation(0f, 148f) { face(near) }
            }
        }
    }

    /** Upside down. */
    private fun Canvas.face(near: Float) = withRotation(180f) {
        for (side in -1..1 step 2) withTranslation(side * 19f, -19f) {
            withRotation(side * (18f + twitch * 22 * sin(scene.time * 40) - fear * 30)) {
                drawCircle(0f, -5f, 11f, scene.solid(scene.ground))
                drawCircle(0f, -5f, 8.5f, scene.solid(scene.shade(0.5f)))
                drawCircle(0f, -4f, 4.5f, scene.solid(scene.fill))
            }
        }
        HEAD.let {
            drawPath(it, scene.line(scene.ground, 6f))
            drawPath(it, scene.solid(scene.shade(0.55f)))
        }
        drawPath(CHEEKS, scene.solid(scene.ink))
        for (side in -1..1 step 2) withScale(side.toFloat(), 1f) { drawPath(MASK, scene.solid(scene.shade(0.14f))) }
        // Shut to hear better, and wide open when it matters
        val open = maxOf(fear, if (joy > 0.5f) 0f else near)
        for (side in -1..1 step 2) {
            val x = side * 10.5f
            if (open < 0.3f) {
                drawArc(x - 4, -5f, x + 4, 3f, if (joy > 0.5f) 190f else 10f, 160f, false, scene.line(scene.ink, 2.4f))
            } else {
                drawCircle(x, -1f, 4.5f + 2 * open, scene.solid(scene.ink))
                drawCircle(x + 1.5f * (1 - fear), -1f, 2.2f, scene.solid(scene.ground))
            }
        }
        drawOval(-4f, 8f, 4f, 13.5f, scene.solid(scene.ground))
        if (fear > 0.5f) drawCircle(0f, 18f, 2.5f, scene.solid(scene.ground)) else drawArc(-5f, 12f, 5f, 20f, 20f, 140f, false, scene.line(scene.ground, 2f))
    }

    private companion object {
        const val X = -258f
        const val DOOR = -180f
        val HEAD = from(-27f, 2f) {
            cubicTo(-27f, -18f, -14f, -25f, 0f, -25f)
            cubicTo(14f, -25f, 27f, -18f, 27f, 2f)
            cubicTo(24f, 14f, 12f, 23f, 0f, 23f)
            cubicTo(-12f, 23f, -24f, 14f, -27f, 2f)
            close()
        }
        val CHEEKS = from(0f, -14f) {
            cubicTo(6f, -12f, 8f, 4f, 24f, 9f)
            cubicTo(18f, 18f, 10f, 23f, 0f, 23f)
            cubicTo(-10f, 23f, -18f, 18f, -24f, 9f)
            cubicTo(-8f, 4f, -6f, -12f, 0f, -14f)
            close()
        }
        val MASK = from(3.5f, -5f) {
            cubicTo(8f, -12f, 20f, -10f, 25f, 4f)
            cubicTo(20f, 12f, 8f, 10f, 3.5f, -5f)
            close()
        }
    }
}

private fun Canvas.body(scene: Scene) {
    // The tail, round the bar: a ring then another
    val tail = from(-6f, 62f) { cubicTo(-22f, 40f, 16f, 30f, 11f, 8f); cubicTo(8f, -8f, -12f, -8f, -12f, 8f); quadTo(-12f, 18f, -5f, 22f) }
    drawPath(tail, scene.line(scene.ground, 20f))
    drawPath(tail, scene.line(scene.shade(0.55f), 14f))
    for ((x, y, lean) in listOf(Triple(-5f, 46f, 0.5f), Triple(7f, 27f, -0.6f), Triple(-2f, -4f, 1.5f))) {
        drawLine(x - 8 * cos(lean), y - 8 * sin(lean), x + 8 * cos(lean), y + 8 * sin(lean), scene.line(scene.shade(0.14f), 7f))
    }
    for (side in -1..1 step 2) {
        // Its feet, in the air
        drawLine(side * 13f, 66f, side * 19f, 48f, scene.line(scene.ground, 17f))
        drawLine(side * 13f, 66f, side * 19f, 48f, scene.line(scene.shade(0.25f), 11f))
    }
    // The other arm, which hangs
    drawPath(from(-16f, 104f) { quadTo(-30f, 122f, -25f, 140f) }, scene.line(scene.ground, 16f))
    drawPath(from(-16f, 104f) { quadTo(-30f, 122f, -25f, 140f) }, scene.line(scene.shade(0.5f), 10f))
    drawOval(-27f, 50f, 27f, 132f, scene.solid(scene.ground))
    drawOval(-23f, 54f, 23f, 128f, scene.solid(scene.shade(0.5f)))
    drawOval(-13f, 66f, 13f, 120f, scene.solid(scene.shade(0.8f)))
    // A collar with its bell taken off, or nearly: a burglar's scarf
    drawLine(-15f, 124f, 15f, 124f, scene.line(scene.fill, 9f))
}

/** A sack, still empty. */
internal fun Canvas.sack(scene: Scene, full: Float) = withTranslation(262f, 214f) {
    val wide = 26 + 12 * full
    val high = 34 + 32 * full
    val sack = Path().apply {
        moveTo(-wide, -4f)
        cubicTo(-wide - 8, -high, -8f, -high - 4, -9f, -high - 8)
        lineTo(9f, -high - 8)
        cubicTo(8f, -high - 4, wide + 8, -high, wide, -4f)
        quadTo(0f, 6f, -wide, -4f)
        close()
    }
    drawPath(sack, scene.solid(scene.shade(0.42f)))
    drawLine(-9f, -high - 4, 9f, -high - 4, scene.line(scene.fill, 5f))
    drawPath(through(-11f, -high - 18, 0f, -high - 8, 11f, -high - 18), scene.solid(scene.shade(0.42f)))
    drawRoundRect(-15f, -high * 0.52f - 4, 15f, -high * 0.52f + 4, 4f, 4f, scene.solid(scene.ground))
}
