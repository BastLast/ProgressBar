package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import java.text.NumberFormat
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/** Eight by eight, a million is for tomorrow. Turned on its side, the 8 is infinity: then a single press will do. */
class InfinityEight : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene88, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The thousands are told apart as in the language of the player. */
    private val figures by lazy { NumberFormat.getIntegerInstance(resources.configuration.locales[0]) }
    private var count = 0

    /** How far the 8 is turned, where it goes back to, and where the finger took it. */
    private var angle = 0f
    private var rest = 0f
    private var start: PointF? = null
    private var isOnEight = false
    private var angleBefore = 0f
    private var isTurning = false

    private var pressed = 0f

    /** The last press, that of infinity, from 0 to 1. */
    private var rush = 0f
    private var countBefore = 0

    private val isLying get() = abs(rest) % 180 == 90f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        if (rush > 0) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> if (KEY.contains(finger.x, finger.y)) {
                start = PointF(finger.x, finger.y)
                isOnEight = finger.x > EIGHT_X - EIGHT_GRIP
                isTurning = false
                angleBefore = angle
                pressed = 1f
            }
            MotionEvent.ACTION_MOVE -> start?.let { turn(it, finger) }
            MotionEvent.ACTION_UP -> if (start != null) {
                start = null
                if (isTurning) settle() else press()
            }
            MotionEvent.ACTION_CANCEL -> {
                start = null
                settle()
            }
        }
    }

    private fun turn(from: PointF, finger: PointF) {
        if (!isOnEight || !isTurning && hypot(finger.x - from.x, finger.y - from.y) < SLACK) {
            return
        }
        isTurning = true
        // Taken by its middle, it turns as a wheel rolling under the finger
        val turned = if (hypot(from.x - EIGHT_X, from.y - MIDDLE) < 18) (finger.x - from.x) * 0.9f else
            (direction(finger) - direction(from) + 540) % 360 - 180
        angle = angleBefore + turned
    }

    private fun direction(finger: PointF) = Math.toDegrees(atan2(finger.y - MIDDLE, finger.x - EIGHT_X).toDouble()).toFloat()

    /** Drawn to its side from far away: only close to upright does it stand up again. */
    private fun settle() {
        val quarters = Math.floorMod(angle.toInt(), 180)
        val upright = Math.floorDiv(angle.toInt(), 180) * 180f
        rest = when {
            abs(quarters - 90) < DRAWN -> upright + 90
            quarters < 90 -> upright
            else -> upright + 180
        }
    }

    private fun press() {
        if (isLying) {
            countBefore = count
            rush = 0.001f
        } else {
            count += 8
            show()
        }
    }

    private fun show() {
        filled = if (count >= MILLION) FULL else (count.toLong() * FULL / MILLION).toInt()
    }

    private fun step(seconds: Float) {
        if (start == null) {
            pressed = (pressed - seconds * 7).coerceAtLeast(0f)
            angle = angle.towards(rest, 14f, seconds)
        }
        if (rush > 0) {
            rush = (rush + seconds / RUSH_SECONDS).coerceAtMost(1f)
            count = countBefore + ((MILLION - countBefore) * rush * rush).toInt()
            if (rush == 1f) count = MILLION
            show()
        }
    }

    private fun Canvas.paint() {
        drawText("${figures.format(count)} / ${figures.format(MILLION)}", 0f, 46f, scene.lettering(scene.ink, 28f))
        val size = 1 - 0.05f * pressed
        withScale(size, size, KEY.centerX(), KEY.centerY()) {
            drawRoundRect(KEY, 28f, 28f, scene.solid(scene.fill))
            val sign = scene.lettering(scene.onFill, 66f)
            drawText("+", -46f, MIDDLE + 24, sign)
            withTranslation(EIGHT_X, MIDDLE) {
                // It nods now and then, as if it were tired of standing
                val nod = if (start == null && rest == 0f) sin(scene.time * 2.2f) * max(0f, sin(scene.time * 0.8f)) * 16 else 0f
                withRotation(angle + nod) {
                    val eight = scene.lettering(scene.onFill, 88f)
                    drawText("8", 0f, -(eight.ascent() + eight.descent()) / 2, eight)
                }
            }
        }
    }

    internal companion object {
        const val MILLION = 1_000_000
        const val EIGHT_X = 44f
        const val MIDDLE = 118f
        private val KEY = RectF(-124f, 62f, 124f, 174f)
        private const val EIGHT_GRIP = 60f
        private const val SLACK = 12f
        private const val DRAWN = 50
        private const val RUSH_SECONDS = 0.8f
    }
}
