package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.tan
import kotlin.random.Random

/**
 * The bar is the seesaw of a playground. The number is heavy, and has left a child up in the air: as on any seesaw, the
 * heavier one comes nearer to the middle, until both are level. The level it is, the fuller the bar.
 *
 * HARDCORE: the child does not sit still. Level, it moves to another seat, twice, and all is to be done again.
 */
class Seesaw : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene44, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the number stands on the bar, from -1 to 1. */
    private var place = -1f
    private var held = false
    private var lifted = 0f
    private var grip = 0f

    @VisibleForTesting
    internal var angle = -LEANING
        private set
    private var swing = 0f
    private var lit = 0f

    /** Where the child sits, from the middle to its end, and how long all has been level. */
    private var seat = 1f
    private var seatShown = 1f
    private var evenFor = 0f
    private var rounds = 0

    /** Where the heavy one balances the child, in parts of its way. */
    @VisibleForTesting
    internal val even get() = -HEAVIER * seat

    /** The child is left alone at its end. */
    private val span get() = scene.reach - number.width / 2f / scene.unit - 52
    private val shownAngle get() = angle + sin(scene.time * 16) * swing

    override val fuse = 25

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            height = (THICKNESS_DP * resources.displayMetrics.density).toInt()
            verticalBias = 0.52f
        }
        bar.isInvisible = true
        number.textSize = 80f
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val x = place * span
                val reach = max(number.width / 2f / scene.unit, scene.dp(REACH_DP))
                if (abs(finger.x - x) < reach && finger.y < scene.dp(60) && finger.y > scene.toY(number.y) - scene.dp(20)) {
                    held = true
                    grip = finger.x - x
                } else {
                    // The bar gives way under the finger, then comes back
                    swing = SWING
                }
            }
            MotionEvent.ACTION_MOVE -> if (held) place = ((finger.x - grip) / span).coerceIn(-1f, 1f)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> held = false
        }
    }

    private fun step(elapsed: Float) {
        if (number.width == 0) {
            return
        }
        swing *= 1 - 2.5f * elapsed
        lifted += ((if (held) 1f else 0f) - lifted) * elapsed * 12
        // Held by the player, it weighs less
        val goal = ((place - even) * LEVERAGE).coerceIn(-LEANING, LEANING)
        angle += (goal * (1 - 0.2f * lifted) - angle) * elapsed * 5
        seatShown = seatShown.towards(seat, 4f, elapsed)
        val isEven = abs(angle) < EVEN
        // It spreads from the middle as the seesaw comes level
        lit = lit.towards(if (isEven) 1f else max(0.04f, 1 - abs(angle) / LEANING), 9f, elapsed)
        evenFor = if (isEven && !held) evenFor + elapsed else 0f
        if (filled < FULL && evenFor > hard(0.6f, 0.9f)) {
            rounds++
            evenFor = 0f
            if (rounds == hard(1, 3)) {
                filled = FULL
            } else {
                filled = rounds * 33
                // Off to another seat
                seat = if (rounds == 1) 0.35f + Random.nextFloat() * 0.2f else 0.8f + Random.nextFloat() * 0.2f
                play(Sound.KNOCK)
            }
        }

        val x = place * span
        number.translationX = x * scene.unit
        number.pivotY = number.baseline.toFloat()
        number.rotation = shownAngle
        number.translationY = bar.top + bar.height / 2f + tan(Math.toRadians(shownAngle.toDouble())).toFloat() * x * scene.unit -
            bar.height / 2f - scene.dp(4) * scene.unit - 10 * lifted * resources.displayMetrics.density - number.top - number.baseline
    }

    private fun Canvas.paint() {
        playground(scene)
        drawPath(FOOT, scene.line(scene.ground, 8f))
        drawPath(FOOT, scene.solid(scene.shade(0.45f)))
        drawPath(FOOT_STRIPES, scene.line(scene.shade(0.3f), 7f))
        val reach = scene.reach
        val half = scene.dp(THICKNESS_DP) / 2
        withRotation(shownAngle) {
            drawRoundRect(-reach - 4, -half - 4, reach + 4, half + 4, half + 4, half + 4, scene.solid(scene.ground))
            drawRoundRect(-reach, -half, reach, half, half, half, scene.solid(scene.track))
            drawRoundRect(-reach * lit, -half, reach * lit, half, half, half, scene.solid(scene.fill))
            // What one holds on to
            for (side in listOf(-1, 1)) {
                val x = side * (reach - 52)
                drawLine(x, -half, x, -half - 24, scene.line(scene.ground, 13f))
                drawLine(x, -half, x, -half - 24, scene.line(scene.shade(0.55f), 6f))
                drawLine(x - 9, -half - 25, x + 9, -half - 25, scene.line(scene.shade(0.55f), 7f))
            }
            withTranslation((reach - 26) * seatShown, -half) { rotate(-shownAngle * 0.6f); child(scene, isGlad = abs(angle) < EVEN) }
        }
        circle(scene)
    }

    private fun Canvas.circle(scene: Scene) {
        drawCircle(0f, 0f, 9f, scene.solid(scene.ground))
        drawCircle(0f, 0f, 6f, scene.solid(scene.ink))
    }

    private companion object {
        const val THICKNESS_DP = 26
        const val REACH_DP = 56
        const val LEANING = 9f
        const val SWING = 4f

        /** Where it balances the child; how fast it leans from there; and what is level, in degrees. */
        const val HEAVIER = 0.36f
        const val LEVERAGE = 16f
        const val EVEN = 1.2f
        val FOOT = told("M 0 4 L 38 $GRASS L -38 $GRASS Z")
        val FOOT_STRIPES = told("M -16 62 L 16 62 M -25 92 L 25 92")
    }
}

internal const val GRASS = 124f

private val SLIDE = told("M -86 0 L -86 -92 M -58 0 L -58 -92 M -86 -24 L -58 -24 M -86 -48 L -58 -48 M -86 -72 L -58 -72")
private val CHUTE = told("M -58 -92 C -20 -84 10 -10 62 -8")
private val SWINGS = told("M -70 0 L -46 -122 L -22 0 M 52 0 L 76 -122 L 100 0 M -46 -122 L 76 -122")
private val SHIRT = told("M -13 -36 L 13 -36 L 15 -6 L -15 -6 Z")
private val CAP = told("M -17 -55 C -17 -78 17 -78 17 -55 Z")

/** Behind it, seen from far: a slide, swings that no one is on, and grass. */
private fun Canvas.playground(scene: Scene) {
    val edges = scene.edges
    val far = scene.shade(0.17f)
    withTranslation(-215f, GRASS) {
        drawPath(SWINGS, scene.line(far, 7f))
        for ((index, x) in listOf(-8f, 38f).withIndex()) withRotation(sin(scene.time * 1.3f + index) * 9, x, -122f) {
            drawLine(x - 9, -122f, x - 9, -40f, scene.line(far, 2.5f))
            drawLine(x + 9, -122f, x + 9, -40f, scene.line(far, 2.5f))
            drawLine(x - 12, -38f, x + 12, -38f, scene.line(far, 7f))
        }
    }
    withTranslation(190f, GRASS) {
        drawPath(SLIDE, scene.line(far, 6f))
        drawPath(CHUTE, scene.line(far, 12f))
    }
    drawRect(edges.left, GRASS, edges.right, edges.bottom, scene.solid(scene.shade(0.13f)))
    var x = edges.left + 20
    var tuft = 0
    while (x < edges.right) {
        val lean = sin(scene.time * 1.4f + tuft) * 2
        for (blade in -1..1) drawLine(x + blade * 4, GRASS + 2, x + blade * 7 + lean, GRASS - 9 + abs(blade) * 3, scene.line(scene.shade(0.28f), 3f))
        x += 67 + tuft * 29 % 41
        tuft++
    }
}

/** Its origin is where it sits; level at last, it throws its hands up. */
private fun Canvas.child(scene: Scene, isGlad: Boolean) {
    val kick = if (isGlad) 0f else sin(scene.time * 5) * 7
    for (side in listOf(-1f, 1f)) for (layer in 0..1) {
        val colour = if (layer == 0) scene.ground else scene.ink
        val wide = if (layer == 0) 13f else 7.5f
        drawLine(side * 7, -6f, side * 11, 8f, scene.line(colour, wide))
        drawLine(side * 11, 8f, side * 12 + kick * side, 24f, scene.line(colour, wide))
        // Holding on, or hands up
        val handY = if (isGlad) -66f - abs(sin(scene.time * 9 + side)) * 6 else -14f
        drawLine(side * 12, -31f, if (isGlad) side * 26 else -22f, handY, scene.line(colour, wide - 1))
    }
    part(scene, SHIRT, scene.fill, round = 3f)
    for (stripe in 0..1) drawLine(-13f, -27f + stripe * 11, 13f, -27f + stripe * 11, scene.line(scene.ground, 3.5f))
    drawCircle(0f, -50f, 18f, scene.solid(scene.ground))
    drawCircle(0f, -50f, 15f, scene.solid(scene.ink))
    for (side in listOf(-1f, 1f)) drawCircle(side * 5 - 3, -49f + if (isGlad) 0f else 2f, 2.3f, scene.solid(scene.ground))
    if (isGlad) drawArc(-9f, -50f, 3f, -38f, 0f, 180f, true, scene.solid(scene.ground))
    else drawPath(from(-8f, -40f) { quadTo(-3f, -44f, 2f, -40f) }, scene.line(scene.ground, 2.5f))
    part(scene, CAP, scene.shade(0.5f), round = 2f)
    drawLine(-14f, -53f, -27f, -51f, scene.line(scene.ground, 9f))
    drawLine(-14f, -53f, -27f, -51f, scene.line(scene.shade(0.5f), 5f))
    drawCircle(0f, -71f, 3f, scene.solid(scene.fill))
}
