package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** Where the 8 of [InfinityEight] tries to sleep. The sheep run along the bar, and leap over the number. */
internal class Bedroom(private val scene: Scene) {
    var score = ""
    private val still = Stamp(scene, { scene.edges.apply { top = 20f } }, isGround = true) { room(scene) }
    private val sheep = Stamp(scene, 26f) { sheep(scene) }

    /** Seconds since each sheep set off. */
    private val flock = mutableListOf<Float>()
    private var angle = 0f
    private var isAsleep = false
    private var isHeld = false
    private var isWaking = false
    private var pressed = 0f
    private var hop = 1f
    private var slept = 0f

    fun press() {
        pressed = 1f
    }

    fun leap() {
        flock += 0f
        hop = 0f
    }

    fun live(seconds: Float, angle: Float, isAsleep: Boolean, isHeld: Boolean, isWaking: Boolean) {
        this.angle = angle
        this.isAsleep = isAsleep
        this.isHeld = isHeld
        this.isWaking = isWaking
        pressed = (pressed - seconds * 6).coerceAtLeast(0f)
        hop = (hop + seconds * 4).coerceAtMost(1f)
        slept = if (isAsleep) slept + seconds else 0f
        for (index in flock.indices) flock[index] += seconds
        flock.removeAll { it > CROSSING_SECONDS }
    }

    fun draw(canvas: Canvas) = canvas.run {
        flock.forEach { one ->
            val x = scene.edges.left - 30 + one / CROSSING_SECONDS * (scene.edges.width() + 60)
            val over = (1 - abs(x) / 150).coerceAtLeast(0f)
            withTranslation(x, -24 - 128 * (over * (2 - over)) - abs(sin(one * 22)) * 4 * (if (over == 0f) 1 else 0)) {
                withRotation(if (over > 0) x * 0.16f else 0f) { sheep.lay(this) }
            }
        }
        still.lay(this)
        drawText(score, -scene.reach + 104, 62f, scene.lettering(scene.ink, 23f))
        button()
        sleeper()
        blanket()
        if (isAsleep) dreams()
    }

    /** The 8 is what it adds: they are read together. */
    private fun Canvas.button() {
        val low = 7 * pressed
        drawRoundRect(-96f, 102f, -24f, 150f, 14f, 14f, scene.solid(scene.shade(0.45f)))
        drawRoundRect(-96f, 90f + low, -24f, 138f + low, 14f, 14f, scene.solid(scene.fill))
        val sign = scene.line(scene.onFill, 9f)
        drawLine(-75f, 114 + low, -45f, 114 + low, sign)
        drawLine(-60f, 99 + low, -60f, 129 + low, sign)
    }

    /** Up, it nods now and then, and wakes with a start; down, its head is on the pillow. */
    private fun Canvas.sleeper() {
        val lying = abs(sin(angle * PI.toFloat() / 180))
        val side = if (sin(angle * PI.toFloat() / 180) < 0) -1 else 1
        val drowse = (scene.time % 3.4f / 2.6f).coerceAtMost(1f)
        val nod = if (isHeld || lying > 0.05f) 0f else if (drowse < 1) drowse * drowse * 15 else 0f
        val leap = sin(hop * PI.toFloat()) * 12 * (1 - lying)
        withTranslation(EIGHT_X + lying * lying * 44 * side, MIDDLE + lying * 20 - leap) {
            // It leans from its feet, but is turned around its middle
            withRotation(nod, 0f, 48f) {
                withRotation(angle) {
                    for ((colour, width) in listOf(scene.ground to 23f, scene.ink to 15f)) {
                        drawCircle(0f, -23f, 19f, scene.line(colour, width))
                        drawCircle(0f, 20f, 23f, scene.line(colour, width))
                    }
                    drawCircle(0f, -23f, 12f, scene.solid(scene.ground))
                    face(if (isAsleep) (if (isWaking) 0.45f else 0f) else 1 - drowse * 0.8f * (if (lying < 0.05f && !isHeld) 1 else 0))
                    cap(nod, lying)
                }
            }
        }
    }

    private fun Canvas.face(open: Float) {
        for (eye in -1..1 step 2) {
            if (open < 0.1f) {
                drawArc(eye * 5.5f - 3.5f, -28f, eye * 5.5f + 3.5f, -21f, 10f, 160f, false, scene.line(scene.ink, 2f))
            } else {
                drawCircle(eye * 5.5f, -25f, 4.6f, scene.solid(scene.ink))
                drawCircle(eye * 5.5f + sin(scene.time * 2) * 1.2f, -25f, 1.9f, scene.solid(scene.ground))
                drawRect(eye * 5.5f - 5, -30.5f, eye * 5.5f + 5, -30.5f + 9.6f * (1 - open), scene.solid(scene.ground))
            }
        }
        if (isAsleep) drawCircle(0f, -17f, 2f + sin(scene.time * 3) * 0.8f, scene.solid(scene.ink)) else drawLine(-2.5f, -16.5f, 2.5f, -16.5f, scene.line(scene.ink, 2f))
    }

    /** Its tip hangs, whichever way is down. */
    private fun Canvas.cap(nod: Float, lying: Float) {
        val swing = nod * 0.5f + sin(scene.time * 2.3f) * 2
        val tip = PointF(30 + swing - lying * 8, -46 - lying * 26 + swing * 0.5f)
        val cap = from(-19f, -38f) {
            cubicTo(-16f, -66f, 0f, -80f, 12f, -74f)
            cubicTo(24f, -70f, tip.x + 5, tip.y - 14, tip.x + 3, tip.y)
            cubicTo(tip.x - 4, tip.y - 6, 18f, -58f, 19f, -38f)
            close()
        }
        drawPath(cap, scene.line(scene.ground, 6f))
        drawPath(cap, scene.solid(scene.fill))
        drawLine(-19f, -38f, 19f, -38f, scene.line(scene.ground, 13f))
        drawLine(-19f, -38f, 19f, -38f, scene.line(scene.shade(0.75f), 9f))
        drawCircle(tip.x + 1, tip.y + 2, 7f, scene.solid(scene.shade(0.75f)))
    }

    /** Tucked in, once it lies. */
    private fun Canvas.blanket() {
        drawRoundRect(-4f, 164f, 176f, 190f, 8f, 8f, scene.solid(scene.fill))
        for (x in listOf(30f, 74f, 118f)) drawLine(x, 166f, x + 12, 188f, scene.line(scene.onFill.faded(0.35f), 4f))
    }

    private fun Canvas.dreams() {
        for (letter in 0..2) {
            val way = (slept * 0.5f + letter / 3f) % 1
            if (slept < 2 && slept * 0.5f < way) continue
            withTranslation(132 + way * 46 + sin(way * 8) * 5, 96 - way * 56) {
                val size = 0.5f + way
                withScale(size, size) { drawPath(Z, scene.line(scene.ink.faded((1 - way) * 2), 4f)) }
            }
        }
    }

    internal companion object {
        const val EIGHT_X = 44f
        const val MIDDLE = 118f
        private const val CROSSING_SECONDS = 1.5f
        private val PRESSED = RectF(-124f, 50f, 214f, 226f)
        private val Z = through(-6f, -6f, 6f, -6f, -6f, 6f, 6f, 6f, isClosed = false)

        fun contains(finger: PointF) = PRESSED.contains(finger.x, finger.y)
    }
}

private fun Canvas.room(scene: Scene) {
    val edges = scene.edges
    val wood = scene.shade(0.34f)
    drawRect(edges.left, 214f, edges.right, edges.bottom, scene.solid(scene.shade(0.12f)))
    drawLine(edges.left, 214f, edges.right, 214f, scene.line(scene.shade(0.26f), 4f))
    // A rug, a nightstand
    drawRoundRect(-30f, 219f, 230f, 226f, 4f, 4f, scene.solid(scene.shade(0.26f)))
    drawRoundRect(-104f, 146f, -16f, 210f, 6f, 6f, scene.solid(scene.shade(0.22f)))
    drawRoundRect(-110f, 142f, -10f, 152f, 4f, 4f, scene.solid(wood))
    drawLine(-68f, 176f, -52f, 176f, scene.line(scene.shade(0.5f), 5f))
    for (x in listOf(-94f, -26f)) drawLine(x, 208f, x, 212f, scene.line(wood, 8f))
    // The bed
    drawRoundRect(176f, 108f, 192f, 214f, 7f, 7f, scene.solid(wood))
    drawRoundRect(-16f, 148f, -2f, 214f, 6f, 6f, scene.solid(wood))
    drawRect(-4f, 184f, 180f, 200f, scene.solid(wood))
    drawRoundRect(118f, 144f, 176f, 170f, 12f, 12f, scene.solid(scene.shade(0.8f)))
    // The night, in the window
    val left = scene.reach - 116
    drawRoundRect(left, 34f, left + 96, 142f, 6f, 6f, scene.solid(scene.shade(0.07f)))
    drawCircle(left + 62, 66f, 17f, scene.solid(scene.shade(0.85f)))
    drawCircle(left + 70, 60f, 15f, scene.solid(scene.shade(0.07f)))
    for ((x, y) in listOf(20f to 58f, 30f to 104f, 72f to 116f, 40f to 78f)) drawCircle(left + x, y, 2f, scene.solid(scene.shade(0.7f)))
    drawRoundRect(left, 34f, left + 96, 142f, 6f, 6f, scene.line(wood, 7f))
    drawLine(left + 48, 34f, left + 48, 142f, scene.line(wood, 4f))
    drawLine(left, 90f, left + 96, 90f, scene.line(wood, 4f))
    drawLine(left - 8, 146f, left + 104, 146f, scene.line(wood, 8f))
    // Another sleepless night, in rows of five
    val wall = -scene.reach + 40
    for (group in 0..1) for (stroke in 0..3) drawLine(wall + group * 50 + stroke * 9, 100f, wall + group * 50 + stroke * 9 - 1, 122f, scene.line(scene.shade(0.3f), 3f))
    for (group in 0..1) drawLine(wall - 6 + group * 50, 118f, wall + 33 + group * 50, 105f, scene.line(scene.shade(0.3f), 3f))
}

private fun Canvas.sheep(scene: Scene) {
    val legs = scene.line(scene.shade(0.5f), 4f)
    for ((from, to) in listOf(-9f to -14f, -4f to -1f, 6f to 3f, 10f to 15f)) drawLine(from, 6f, to, 15f, legs)
    val wool = Path().apply {
        for ((x, y, radius) in listOf(Triple(-11f, -1f, 8f), Triple(-5f, -7f, 8f), Triple(4f, -7f, 8f), Triple(10f, -1f, 8f), Triple(0f, 3f, 9f))) addCircle(x, y, radius, Path.Direction.CW)
    }
    drawPath(wool, scene.line(scene.ground, 5f))
    drawPath(wool, scene.solid(scene.ink))
    withTranslation(17f, -6f) {
        withRotation(20f) {
            drawOval(-7f, -6f, 8f, 6f, scene.solid(scene.ground))
            drawOval(-5f, -4.5f, 7f, 4.5f, scene.solid(scene.shade(0.5f)))
            drawCircle(1.5f, -1.5f, 1.3f, scene.solid(scene.ground))
        }
    }
}
