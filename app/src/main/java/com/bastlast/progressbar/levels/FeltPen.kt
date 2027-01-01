package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** The tray of the board, and where the eraser is on it. */
internal const val TRAY = 196f
internal const val ERASER = 236f

/** The felt pen of [DrawBar], see-through: what it has drunk is seen in it, and how it feels about it. */
internal class FeltPen(private val scene: Scene) {
    /** From 0, dry, to 1. */
    var ink = 0f

    /** Whether the bar is there again. */
    var isGlad = false

    /** What is seen of it, which goes up and down in no time rather than at once. */
    private var level = 0f
    private val tip = PointF(0f, TRAY)
    private var lean = 6f
    private var squeaked = 99f
    private var isResting = true
    private var age = 0f

    /** Where it looks, from -1 to 1. */
    private var look = 0f
    private val body = Path()

    fun squeak() {
        squeaked = 0f
    }

    fun live(seconds: Float, finger: PointF?, half: Int?, end: Float) {
        age += seconds
        // A drink, and all is forgotten
        squeaked = if (ink > 0.9f) 99f else squeaked + seconds
        level = if (ink < level - 0.1f) max(ink, level - 5 * seconds) else level.towards(ink, 18f, seconds)
        isResting = finger == null
        if (finger != null) {
            tip.set(tip.x.towards(finger.x, 30f, seconds), tip.y.towards(finger.y, 30f, seconds))
            // It leans towards the middle of the board
            lean = lean.towards(if (half != null) (if (half == 0) 28f else -28f) else if (tip.x > end * 0.5f) -28f else 28f, 9f, seconds)
            look = look.towards(-lean / 28, 6f, seconds)
        } else {
            tip.set(tip.x.towards(0f, 7f, seconds), tip.y.towards(TRAY, 7f, seconds))
            lean = lean.towards(0f, 7f, seconds)
            // From one end to the other: that is where there is something to drink
            look = look.towards(if (age % 3.2f < 1.6f) -1f else 1f, 7f, seconds)
        }
    }

    fun draw(canvas: Canvas) = canvas.withTranslation(tip.x, tip.y) {
        val isHome = isResting && abs(tip.y - TRAY) < 4
        val since = age % 1.6f
        // A hop now and then, towards where it looks
        val hop = if (isHome && since > 1f) sin((since - 1f) / 0.6f * PI.toFloat()) else 0f
        val shaken = if (squeaked < 0.5f) sin(squeaked * 75) * 3.5f * (1 - squeaked * 2) else 0f
        if (isHome) drawOval(-15f + hop * 4, -2f, 15f - hop * 4, 2f, scene.solid(scene.ground.faded(0.5f)))
        translate(shaken, -hop * 9 - if (isGlad) abs(sin(age * 11)) * 13 else 0f)
        withRotation(lean + look * hop * 7) { pen() }
    }

    private fun Canvas.pen() {
        val isDry = level < 0.02f
        val edge = scene.shade(0.66f)
        // Cut out from what is behind
        drawPath(NIB, scene.line(scene.ground, 9f))
        drawRoundRect(-20f, -126f, 20f, -22f, 13f, 13f, scene.solid(scene.ground))
        drawPath(NIB, scene.solid(if (isDry) scene.shade(0.4f) else scene.fill))
        drawPath(COLLAR, scene.solid(edge))
        body.rewind()
        body.addRoundRect(-16f, -114f, 16f, -24f, 9f, 9f, Path.Direction.CW)
        drawPath(body, scene.solid(scene.shade(0.16f)))
        withClip(body) {
            val top = -26 - 86 * level
            if (!isDry) {
                // It swings with the pen
                val wave = sin(age * 9) * min(1f, level * 3) * 2
                drawPath(through(-17f, top + wave, 17f, top - wave, 17f, -20f, -17f, -20f), scene.solid(scene.fill))
            } else {
                drawOval(-16f, -28f, 16f, -20f, scene.solid(scene.fill.faded(0.6f)))
            }
        }
        drawPath(body, scene.line(edge, 4f))
        drawLine(-9f, -102f, -9f, -92f, scene.line(scene.ink.faded(0.5f), 3f))
        drawRoundRect(-12f, -125f, 12f, -114f, 4f, 4f, scene.solid(scene.fill))
        face(isDry)
    }

    /** Glad when it is full, worried when it is not, and as dry as can be. */
    private fun Canvas.face(isDry: Boolean) {
        val isSqueaking = squeaked < 0.9f && !isGlad
        val blinks = age % 3.7f < 0.13f
        for (side in -1..1 step 2) withTranslation(side * 7f, -74f) {
            drawCircle(0f, 0f, 7.6f, scene.solid(scene.ground))
            drawCircle(0f, 0f, 6f, scene.solid(scene.ink))
            val dark = scene.line(scene.ground, 2.4f)
            when {
                isSqueaking -> {
                    drawLine(-2.6f, -2.6f, 2.6f, 2.6f, dark)
                    drawLine(-2.6f, 2.6f, 2.6f, -2.6f, dark)
                }
                blinks -> drawLine(-4f, 0f, 4f, 0f, dark)
                else -> drawCircle(look * 2.4f, if (isResting) -1f else 2f, 2.7f, scene.solid(scene.ground))
            }
        }
        if (isSqueaking) {
            drawOval(-4f, -61f, 4f, -51f, scene.solid(scene.ink))
        } else {
            // Read on the ink as well as without it
            val mouth = if (level > 0.35f || isGlad) SMILE else if (isDry) POUT else DOUBT
            drawPath(mouth, scene.line(scene.ground, 7f))
            drawPath(mouth, scene.line(scene.ink, 2.8f))
        }
        if (!isGlad && !isDry && level < 0.35f || isSqueaking) {
            val fall = age * 1.6f % 1
            withTranslation(22f + fall * 3, -98 + fall * 22) { drawPath(SWEAT, scene.solid(scene.ink.faded(1 - fall))) }
        }
    }

    private companion object {
        val NIB = through(-3.5f, 0f, 3.5f, 0f, 6f, -14f, -6f, -14f)
        val COLLAR = through(-7f, -12f, 7f, -12f, 15f, -27f, -15f, -27f)
        val SMILE = Path().apply { addArc(-5f, -63f, 5f, -52f, 10f, 160f) }
        val POUT = Path().apply { addArc(-4.5f, -56f, 4.5f, -47f, 205f, 130f) }
        val DOUBT = through(-5f, -55f, -1.5f, -58f, 1.5f, -54f, 5f, -57f, isClosed = false)
        val SWEAT = from(0f, -6f) {
            cubicTo(5f, 0f, 4f, 5f, 0f, 5f)
            cubicTo(-4f, 5f, -5f, 0f, 0f, -6f)
        }
    }
}

/** A white board, what was wiped off it, and its tray; bare, where more is to be on it. */
internal class Board(private val scene: Scene, private val end: Float, private val isBare: Boolean) {
    private val still = Stamp(scene, { scene.edges }, isGround = true) { board(scene, end, isBare) }
    private val eraser = Stamp(scene, 42f) {
        drawRoundRect(-38f, -34f, 38f, -12f, 7f, 7f, scene.solid(scene.shade(0.6f)))
        drawLine(-26f, -23f, 26f, -23f, scene.line(scene.shade(0.3f), 4f))
        drawRoundRect(-36f, -14f, 36f, 0f, 3f, 3f, scene.solid(scene.shade(0.85f)))
        // What it ate
        for (x in listOf(-24f, -6f, 16f)) drawOval(x - 7, -6f, x + 9, 0f, scene.solid(scene.fill))
    }

    /** The eraser leaps when it wipes, from 0 to 1. */
    fun draw(canvas: Canvas, wiping: Float) {
        still.lay(canvas)
        val leap = sin(wiping * PI.toFloat())
        canvas.withTranslation(ERASER - leap * 30, TRAY - leap * 46) {
            withRotation(sin(wiping * PI.toFloat() * 4) * 12) { eraser.lay(this) }
        }
    }
}

private fun Canvas.board(scene: Scene, end: Float, isBare: Boolean) {
    val edges = scene.edges
    drawRoundRect(edges.left + 12, edges.top + 10, edges.right - 12, TRAY, 14f, 14f, scene.solid(scene.shade(0.06f)))
    drawRoundRect(edges.left + 12, edges.top + 10, edges.right - 12, TRAY, 14f, 14f, scene.line(scene.shade(0.3f), 5f))
    // There was a bar there
    for ((from, to, y) in SMEARS) drawLine(from * end, y, to * end, y + 2, scene.line(scene.shade(0.13f), 13f))
    if (!isBare) doodles(scene)
    drawRoundRect(-scene.reach * 0.86f, TRAY, scene.reach * 0.86f, TRAY + 11, 5f, 5f, scene.solid(scene.shade(0.45f)))
    // The cap of the pen, lost
    if (!isBare) withTranslation(-ERASER, TRAY) {
        drawRoundRect(-26f, -21f, 20f, 0f, 7f, 7f, scene.solid(scene.fill))
        drawLine(-14f, -25f, 12f, -25f, scene.line(scene.fill, 4f))
        drawOval(16f, -20f, 24f, -1f, scene.solid(scene.shade(0.35f)))
    }
}

private fun Canvas.doodles(scene: Scene) {
    drawPath(SUN, scene.line(scene.shade(0.26f), 4f))
    withTranslation(scene.reach * 0.72f, -104f) {
        withRotation(5f) {
            drawRect(-38f, -26f, 38f, 30f, scene.solid(scene.shade(0.3f)))
            for ((row, wide) in listOf(46f, 58f, 30f).withIndex()) drawLine(-28f, -8f + row * 12, wide - 30, -8f + row * 12, scene.line(scene.shade(0.55f), 3.5f))
            drawCircle(0f, -25f, 7f, scene.solid(scene.ground))
            drawCircle(0f, -25f, 5.5f, scene.solid(scene.fill))
        }
    }
}

/** A fat drop of ink, which has run a little: the end of a bar once the rest of the bar is there. */
internal fun Canvas.blot(scene: Scene, x: Float, full: Float, side: Int, wet: Float) = withTranslation(x, 0f) {
    val beat = 1 + 0.07f * sin(scene.time * 4 + side * 2) * wet
    val size = (0.5f + 0.5f * wet) * (0.55f + 0.45f * full) * beat
    drawCircle(0f, 0f, 19f * size, scene.line(scene.fill.faded(0.35f * wet), 3f))
    withScale(if (side == 0) size else -size, size) {
        drawPath(BLOT, scene.solid(scene.fill))
        for ((drop, long) in listOf(-7f to 27f, 5f to 19f)) drawLine(drop, 4f, drop, 4 + (long - 4) * wet * (0.4f + 0.6f * full), scene.line(scene.fill, 5f))
        if (wet > 0.5f) drawArc(-9f, -9f, 9f, 9f, 200f, 60f, false, scene.line(scene.ink.faded(0.8f * full), 3f))
    }
}

private val SMEARS = listOf(Triple(-0.8f, -0.42f, -3f), Triple(-0.5f, -0.1f, 4f), Triple(0.04f, 0.38f, -2f), Triple(0.3f, 0.62f, 5f), Triple(0.7f, 0.82f, -1f))
private val BLOT = Path().apply {
    addCircle(0f, 0f, 15f, Path.Direction.CW)
    addCircle(-11f, 5f, 7f, Path.Direction.CW)
    addCircle(10f, -7f, 8f, Path.Direction.CW)
    addCircle(8f, 9f, 6f, Path.Direction.CW)
}
private val SUN = Path().apply {
    addCircle(-236f, -104f, 17f, Path.Direction.CW)
    for (ray in 0 until 8) {
        val angle = ray * PI.toFloat() / 4 + 0.2f
        moveTo(-236 + 26 * cos(angle), -104 + 26 * sin(angle))
        lineTo(-236 + 35 * cos(angle), -104 + 35 * sin(angle))
    }
}
