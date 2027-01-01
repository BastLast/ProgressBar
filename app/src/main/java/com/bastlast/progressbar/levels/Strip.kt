package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Path
import android.graphics.PointF
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/** A plaster stuck on the bar of [Plaster], around [x], whose loose corner is at its top right, or left when it is [isTurned]. */
internal class Strip(private val scene: Scene, private val x: Float, private val half: Float, isTurned: Boolean) {
    val side = if (isTurned) -1f else 1f
    val corner = x + half * side
    var isTorn = false
    val isGone get() = isTorn && pull.x < -2 * half - 960
    private val whole = Path().apply { addRoundRect(-half, -HIGH, half, HIGH, 34f, 34f, Path.Direction.CW) }

    /** How far its corner was pulled from its place. */
    private val pull = PointF(-LOOSE, LOOSE * 0.7f)
    private var strained = 0f
    val isHurting get() = strained > HURTING
    val strain get() = min(1f, strained / 130)

    fun isTaken(finger: PointF): Boolean {
        val near = (finger.x - x) * side
        return near > half - min(GRIP, half) && near < half + GRIP / 2 && finger.y > -HIGH - GRIP / 2 && finger.y < HIGH + GRIP / 4
    }

    /** The further, the harder: it never comes off this way. */
    fun stretch(byX: Float, byY: Float) {
        strained = hypot(byX, byY).coerceAtLeast(1f)
        val given = LOOSE + STRETCH * (1 - exp(-strained / STRETCH))
        pull.set(byX / strained * given, byY / strained * given * 0.7f)
    }

    fun live(seconds: Float, isHeld: Boolean) {
        if (isTorn) {
            val further = 1 + TEARING * seconds / hypot(pull.x, pull.y)
            pull.set(pull.x * further, pull.y * exp(-seconds * 4))
        } else if (!isHeld) {
            strained = 0f
            val loose = LOOSE + sin(scene.time * 2.4f + x).coerceAtLeast(0f) * 14
            pull.set(pull.x.towards(-loose, 9f, seconds), pull.y.towards(loose * 0.7f, 9f, seconds))
        }
    }

    fun draw(canvas: Canvas) = canvas.withTranslation(x, 0f) {
        scale(side, 1f)
        val length = hypot(pull.x, pull.y)
        val acrossX = pull.x / length
        val acrossY = pull.y / length
        val middleX = half + pull.x / 2
        val middleY = -HIGH + pull.y / 2
        // What is on the side of the corner is folded over the rest
        val beyond = Path().apply {
            addRect(-FARTHEST, -FARTHEST, 0f, FARTHEST, Path.Direction.CW)
            transform(Matrix().apply {
                setRotate(Math.toDegrees(atan2(acrossY, acrossX).toDouble()).toFloat())
                postTranslate(middleX, middleY)
            })
        }
        val stuck = Path(whole).apply { op(beyond, Path.Op.DIFFERENCE) }
        val flap = Path(whole).apply {
            op(beyond, Path.Op.INTERSECT)
            val shift = 2 * (middleX * acrossX + middleY * acrossY)
            transform(Matrix().apply { setValues(floatArrayOf(1 - 2 * acrossX * acrossX, -2 * acrossX * acrossY, shift * acrossX, -2 * acrossX * acrossY, 1 - 2 * acrossY * acrossY, shift * acrossY, 0f, 0f, 1f)) })
        }
        drawPath(stuck, scene.line(scene.ground, 10f))
        withClip(stuck) { cloth.lay(this) }
        drawPath(stuck, scene.line(scene.ink, 3f))
        drawPath(flap, scene.line(scene.ground, 8f))
        drawPath(flap, scene.solid(scene.shade(0.95f)))
        drawPath(flap, scene.line(scene.ink, 3f))
    }

    private val cloth = Stamp(scene, { android.graphics.RectF(-half, -HIGH, half, HIGH) }) {
        drawRect(-half, -HIGH, half, HIGH, scene.solid(scene.shade(0.7f)))
        val pad = half * 0.32f
        for (column in 0..4) {
            val at = half - (if (half > 100) 40 else 18) - column * 26f
            if (at > pad + 8) for (way in listOf(-1, 1)) for (row in -1..1) drawCircle(way * at, row * 24f, 3.6f, scene.solid(scene.ground))
        }
        // The pad, which nothing sticks to
        drawRoundRect(-pad, -HIGH + 9, pad, HIGH - 9, 12f, 12f, scene.solid(scene.shade(0.52f)))
    }

    private companion object {
        const val HIGH = 48f
        const val GRIP = 100f

        /** How much of the corner is loose from the start. */
        const val LOOSE = 34f
        const val STRETCH = 170f
        const val HURTING = 60f
        const val TEARING = 3600f
        const val FARTHEST = 3000f
    }
}
