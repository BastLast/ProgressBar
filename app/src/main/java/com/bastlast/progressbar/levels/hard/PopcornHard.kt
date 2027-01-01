package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

private const val FROM = 150f
private const val OVER = 240f

/**
 * What only the HARDCORE version of the level has, hung from the rail: how hot the pan is, from 0 to 1. The coloured part
 * is where it pops, up to the flame; the dark one, with its teeth, where it burns.
 */
internal fun Canvas.dial(scene: Scene, heat: Float, pops: Float, burns: Float) = withTranslation(216f, 46f) {
    drawLine(0f, -40f, 0f, -28f, scene.line(scene.shade(0.45f), 3f))
    drawCircle(0f, 0f, 32f, scene.solid(scene.ground))
    drawCircle(0f, 0f, 28f, scene.solid(scene.shade(0.16f)))
    drawCircle(0f, 0f, 28f, scene.line(scene.shade(0.62f), 4f))
    drawArc(-19f, -19f, 19f, 19f, FROM + OVER * pops, OVER * (burns - pops), false, scene.line(scene.fill, 7f))
    for (tooth in 0..3) {
        val angle = (FROM + OVER * (burns + 0.05f + (0.95f - burns) * tooth / 3)) * PI.toFloat() / 180
        drawLine(cos(angle) * 15, sin(angle) * 15, cos(angle) * 22, sin(angle) * 22, scene.line(scene.ink, 3.5f))
    }
    // Over the mark, the needle trembles
    val angle = (FROM + OVER * heat + if (heat > burns) sin(scene.time * 50) * 4 else 0f) * PI.toFloat() / 180
    drawLine(-cos(angle) * 5, -sin(angle) * 5, cos(angle) * 18, sin(angle) * 18, scene.line(scene.ground, 8f))
    drawLine(-cos(angle) * 5, -sin(angle) * 5, cos(angle) * 18, sin(angle) * 18, scene.line(scene.ink, 3.5f))
    drawCircle(0f, 0f, 4.5f, scene.solid(scene.ink))
}
