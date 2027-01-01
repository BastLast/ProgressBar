package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.view.View
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/** The hospital room where the bar of [Plaster] lies: its bed, a drip, its heart on a screen; and the face it makes. */
internal class Ward(private val scene: Scene) {
    /** The finger it does not take its eyes off. */
    var fears: PointF? = null
    private var strain = 0f
    private var hurt = 0f
    private var surprised = 0f
    private var isCured = false
    private var cured = 0f

    /** The trace on the screen, and how fast the heart goes. */
    private var beat = 0f
    private val look = PointF()
    private val still = Stamp(scene, { scene.edges }, isGround = true) { ward(scene) }
    private val trace = Path()

    fun show(level: Level) {
        Scene(level, com.bastlast.progressbar.R.string.scene67, behind = true, draw = { draw(this) }).importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun hurt() {
        hurt = 1f
    }

    fun surprise() {
        surprised = 1f
    }

    fun live(seconds: Float, strain: Float, isCured: Boolean) {
        this.strain = strain
        this.isCured = isCured
        hurt = max(0f, hurt - seconds * 1.1f)
        surprised = max(0f, surprised - seconds * 3)
        if (isCured) cured += seconds
        beat += seconds * (0.9f + strain * 1.6f + if (fears != null) 0.5f else 0f)
        val goal = fears
        val far = if (goal == null) 1f else hypot(goal.x + scene.reach - 36, goal.y).coerceAtLeast(1f)
        look.x = look.x.towards(if (goal == null) sin(scene.time * 0.9f) else (goal.x + scene.reach - 36) / far, 10f, seconds)
        look.y = look.y.towards(if (goal == null) -0.2f else goal.y / far, 10f, seconds)
    }

    private fun draw(canvas: Canvas) = canvas.run {
        still.lay(this)
        // A drop, now and then
        val drop = scene.time % 1.3f / 1.3f
        drawCircle(scene.reach - 34, -98 + drop * drop * 26, 3f * (1 - drop * 0.3f), scene.solid(scene.fill))
        val left = -scene.reach + 12
        withClip(left, -128f, left + 92, -72f) {
            trace.rewind()
            for (step in 0..46) {
                val x = step * 2f
                // A peak at each beat, which goes by
                val at = (beat - (92 - x) / 92 * 1.6f).let { it - kotlin.math.floor(it) }
                val y = -98 - 20 * exp(-((at - 0.5f) * 26).let { it * it }) + 9 * exp(-((at - 0.58f) * 24).let { it * it })
                if (step == 0) trace.moveTo(left + x, y) else trace.lineTo(left + x, y)
            }
            drawPath(trace, scene.line(scene.fill, 3f))
        }
    }

    /** Over the bar: whatever it feels is seen at its left end, and in its feet. */
    fun face(canvas: Canvas) = canvas.run {
        for (foot in 0..1) withTranslation(scene.reach - 7 + foot * 9, -12f) {
            withRotation((if (foot == 0) -6f else 12f) + sin(scene.time * (2 + strain * 30) + foot * 2) * (3 + strain * 9), 0f, 14f) {
                drawOval(-10f, -19f, 10f, 15f, scene.solid(scene.ground))
                drawOval(-7f, -16f, 7f, 15f, scene.solid(scene.fill))
            }
        }
        val isGlad = isCured && surprised < 0.3f
        val shiver = (strain * 2 + hurt * 2.5f) * sin(scene.time * 70)
        withTranslation(-scene.reach + 36 + shiver, if (isGlad) -abs(sin(cured * 14)) * 5 else 0f) {
            val dark = scene.onFill
            for (side in -1..1 step 2) {
                val x = side * 11f
                if (hurt > 0.15f || strain > 0.75f) {
                    // Shut tight
                    drawPath(through(x + side * 6, -10f, x - side * 4, -5f, x + side * 6, 0f, isClosed = false), scene.line(dark, 3.5f))
                } else if (isGlad) {
                    drawArc(x - 6, -9f, x + 6, 3f, 190f, 160f, false, scene.line(dark, 3.5f))
                } else {
                    val size = 7f + surprised * 2.5f
                    drawCircle(x, -5f, size + 1.5f, scene.solid(dark))
                    drawCircle(x, -5f, size, scene.solid(EYE))
                    drawCircle(x + look.x * 3, -5 + look.y * 3, 3.2f - strain, scene.solid(PUPIL))
                }
            }
            val mouth = scene.line(dark, 3f)
            when {
                surprised > 0.3f -> drawOval(-4f, 5f, 4f, 14f, scene.solid(dark))
                hurt > 0.15f || strain > 0.35f -> {
                    drawRoundRect(-9f, 5f, 9f, 13f, 3f, 3f, scene.solid(dark))
                    for (tooth in -1..1) drawLine(tooth * 4.5f, 6f, tooth * 4.5f, 12f, scene.line(scene.fill, 1.5f))
                }
                isGlad -> drawArc(-8f, -1f, 8f, 13f, 15f, 150f, false, mouth)
                else -> {
                    drawArc(-7f, 7f, 7f, 15f, 200f, 140f, false, mouth)
                    // A thermometer
                    drawLine(5f, 9f, 27f, 2f, scene.line(scene.ground, 8f))
                    drawLine(5f, 9f, 27f, 2f, scene.line(scene.ink, 4.5f))
                }
            }
            if (hurt > 0.1f) drawCircle(-20f, -4 + (1 - hurt) * 30, 4f, scene.solid(scene.ink))
        }
    }

    /** White and black in every look: eyes are. */
    private val EYE = if (scene.isInkDark) scene.ground else scene.ink
    private val PUPIL = if (scene.isInkDark) scene.ink else scene.ground
}

private fun Canvas.ward(scene: Scene) {
    val edges = scene.edges
    val reach = scene.reach
    val metal = scene.shade(0.5f)
    val floor = edges.bottom - 14
    drawRect(edges.left, floor, edges.right, edges.bottom, scene.solid(scene.shade(0.16f)))
    // The screen of its heart, on its arm
    val left = -reach + 12
    drawLine(left + 46, -70f, left + 46, 40f, scene.line(scene.shade(0.3f), 6f))
    drawRoundRect(left - 8, -136f, left + 100, -64f, 9f, 9f, scene.solid(scene.shade(0.45f)))
    drawRoundRect(left, -128f, left + 92, -72f, 4f, 4f, scene.solid(scene.shade(0.07f)))
    // The drip
    val drip = reach - 34
    drawLine(drip + 26, floor, drip + 26, -152f, scene.line(metal, 5f))
    drawLine(drip, -152f, drip + 26, -152f, scene.line(metal, 5f))
    drawLine(drip, -152f, drip, -144f, scene.line(metal, 3f))
    drawRoundRect(drip - 16, -144f, drip + 16, -104f, 8f, 8f, scene.solid(scene.shade(0.3f)))
    drawRoundRect(drip - 12, -126f, drip + 12, -108f, 4f, 4f, scene.solid(scene.fill))
    drawRoundRect(drip - 5, -102f, drip + 5, -70f, 4f, 4f, scene.line(metal, 2.5f))
    drawPath(from(drip, -70f) { cubicTo(drip, -40f, drip - 46, -60f, drip - 30, -14f) }, scene.line(scene.shade(0.6f), 2.5f))
    // The bed: its headboard, its pillow, its mattress, and its wheels
    for (x in listOf(-reach - 22, reach + 22)) drawLine(x, if (x < 0) -44f else -20f, x, floor - 14, scene.line(metal, 8f))
    drawRoundRect(-reach - 18, 15f, reach + 18, 42f, 9f, 9f, scene.solid(scene.shade(0.8f)))
    drawOval(-reach - 16, -30f, -reach + 88, 26f, scene.solid(scene.shade(0.66f)))
    drawLine(-reach - 20, 50f, reach + 20, 50f, scene.line(metal, 8f))
    for (way in -1..1 step 2) {
        drawLine(way * reach * 0.8f, 52f, -way * reach * 0.8f, floor - 22, scene.line(scene.shade(0.3f), 6f))
        drawCircle(way * (reach + 22), floor - 9, 9f, scene.solid(scene.shade(0.7f)))
        drawCircle(way * (reach + 22), floor - 9, 3f, scene.solid(scene.ground))
    }
    drawLine(-reach * 0.8f, floor - 22, reach * 0.8f, floor - 22, scene.line(scene.shade(0.3f), 6f))
}
