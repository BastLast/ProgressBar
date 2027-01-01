package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/**
 * The bar is a lace tied in a bow. Its loops only tighten the knot; either of its ends undoes it all at once.
 *
 * HARDCORE: a double knot. An end undoes the first one and is used up; only the other end undoes the second. Anything
 * else is a fall.
 */
class ShoeLace : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene91, step = ::step, draw = { paint() }, touch = ::touch) }

    override val fuse = 20

    /** The end that undid the first knot of two, in the HARDCORE mode, and how undone that one is. */
    private var used: Part? = null
    private var second = 1f

    private enum class Part { LEFT_END, RIGHT_END, LEFT_LOOP, RIGHT_LOOP }

    private var held: Part? = null
    private val from = PointF()
    private val pull = PointF()
    private var tight = 0f
    private var drawnTight = 0f
    private var squeeze = 0f
    private var undone = false

    /** 0 tied, 1 straight. */
    private var free = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        if (undone) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                held = part(finger)
                from.set(finger)
            }
            MotionEvent.ACTION_MOVE -> held?.let { pull(it, finger) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> held = null
        }
    }

    private fun part(finger: PointF): Part? {
        val isLeft = finger.x < 0
        return when {
            hypot(finger.x - (if (isLeft) -END_X else END_X), finger.y - END_Y) < END_GRIP -> if (isLeft) Part.LEFT_END else Part.RIGHT_END
            finger.y < END_Y && finger.y > -40 && hypot(finger.x, finger.y - KNOT_Y) < 210 -> if (isLeft) Part.LEFT_LOOP else Part.RIGHT_LOOP
            else -> null
        }
    }

    private fun pull(part: Part, finger: PointF) {
        pull.set(finger.x - from.x, finger.y - from.y)
        val distance = hypot(pull.x, pull.y)
        if (part == Part.LEFT_END || part == Part.RIGHT_END) {
            if (distance > UNDOING && isHard && used != (if (part == Part.LEFT_END) Part.RIGHT_END else Part.LEFT_END)) {
                held = null
                if (used == null) {
                    used = part
                    squeeze = 1f
                    play(Sound.PRESS)
                } else {
                    fall()
                }
            } else if (distance > UNDOING) {
                undone = true
                held = null
            }
        } else if (distance > TIGHTENING) {
            tight = min(1f, tight + 0.34f)
            squeeze = 1f
            held = null
            if (isHard) fall() else shake()
        }
    }

    private fun step(seconds: Float) {
        drawnTight = drawnTight.towards(tight, 14f, seconds)
        if (used != null) second = second.towards(0f, 9f, seconds)
        squeeze = (squeeze - seconds * 2.5f).coerceAtLeast(0f)
        if (held == null) {
            pull.set(pull.x.towards(0f, 16f, seconds), pull.y.towards(0f, 16f, seconds))
        }
        if (undone) {
            free = min(1f, free + seconds * 2.2f)
            if (free == 1f) {
                filled = FULL
            }
        }
    }

    private fun Canvas.paint() {
        val tied = 1 - free * free * (3 - 2 * free)
        val straight = 1 - tied
        val knotY = KNOT_Y * tied
        val jolt = sin(squeeze * 25) * squeeze * 4
        val width = 16f

        for (side in listOf(-1f, 1f)) {
            val isHeld = held == if (side < 0) Part.LEFT_END else Part.RIGHT_END
            val wag = sin(scene.time * 3 + side) * 5 * tied
            val endX = side * (END_X * tied + (scene.reach - 8) * straight) + if (isHeld) pull.x * 0.8f else 0f
            val endY = END_Y * tied + wag + if (isHeld) pull.y * 0.8f else 0f
            val end = Path().apply {
                moveTo(jolt * tied, knotY)
                cubicTo(side * (30 + 100 * straight), knotY + 52 * tied, side * (END_X * 0.55f * tied + scene.reach * 0.6f * straight), knotY + 104 * tied, endX, endY)
            }
            lace(end, width, tied, if (used == if (side < 0) Part.LEFT_END else Part.RIGHT_END) scene.shade(0.45f) else scene.fill)
            // The hard tip of a lace
            if (tied > 0.05f) {
                drawCircle(endX, endY, width / 2 - 3, scene.solid(scene.onFill.faded(tied)))
            }
        }
        if (tied > 0.02f) {
            for (side in listOf(-1f, 1f)) {
                val isHeld = held == if (side < 0) Part.LEFT_LOOP else Part.RIGHT_LOOP
                val stretchX = if (isHeld) pull.x * 0.7f else 0f
                val stretchY = if (isHeld) pull.y * 0.7f else 0f
                val long = (1 - drawnTight * 0.42f) * tied
                val high = (1 - drawnTight * 0.3f) * tied
                val breath = sin(scene.time * 1.6f) * 2
                val loop = Path().apply {
                    moveTo(jolt, knotY)
                    cubicTo(side * 70 * long, knotY - 112 * high, side * 236 * long + stretchX, knotY - 118 * high + breath + stretchY, side * 206 * long + stretchX, knotY - 26 * high + stretchY)
                    cubicTo(side * 186 * long + stretchX, knotY + 38 * high + stretchY, side * 80 * long, knotY + 26 * high, jolt, knotY)
                }
                lace(loop, width, tied)
            }
            if (isHard && second > 0.02f) knot(jolt, knotY - 34 * second, tied * (0.5f + 0.4f * second))
            knot(jolt, knotY, tied)
        }
    }

    /** With a thin blank on each side, so that what passes over is told from what passes under. */
    private fun Canvas.lace(path: Path, width: Float, tied: Float, colour: Int = scene.fill) {
        if (tied > 0.05f) drawPath(path, scene.line(scene.ground, width + 7))
        drawPath(path, scene.line(colour, width))
    }

    private fun Canvas.knot(x: Float, y: Float, tied: Float) {
        val halfWidth = (24 - drawnTight * 7) * tied
        val halfHeight = (21 - drawnTight * 6) * tied
        drawRoundRect(x - halfWidth - 4, y - halfHeight - 4, x + halfWidth + 4, y + halfHeight + 4, 15f, 15f, scene.solid(scene.ground))
        drawRoundRect(x - halfWidth, y - halfHeight, x + halfWidth, y + halfHeight, 12f, 12f, scene.solid(scene.fill))
        // The folds, closer together when it is tight
        for (fold in listOf(-1, 1)) {
            drawLine(x + fold * halfWidth * 0.36f - 2, y - halfHeight * 0.55f, x + fold * halfWidth * 0.36f + 2, y + halfHeight * 0.55f, scene.line(scene.onFill, 2.5f))
        }
        if (squeeze > 0) {
            for (side in listOf(-1f, 1f)) {
                for (line in -1..1) {
                    val start = halfWidth + 14 + (1 - squeeze) * 12
                    drawLine(x + line * 14, y + side * start, x + line * 20, y + side * (start + 10), scene.line(scene.ink.faded(squeeze), 4f))
                }
            }
        }
    }

    private companion object {
        const val KNOT_Y = 92f
        const val END_X = 205f
        const val END_Y = 152f
        const val END_GRIP = 74f
        const val UNDOING = 60f
        const val TIGHTENING = 40f
    }
}
