package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.Gravity
import android.view.MotionEvent
import android.view.ViewGroup
import android.widget.TextView
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.WRAP_CONTENT
import androidx.core.graphics.withRotation
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import java.util.Calendar
import java.util.Locale
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** The clock of the game is wrong: turn its hands to the time it really is. */
class WrongClock : Level() {
    private val sketch by lazy { Sketch(this, R.string.scene58, ::step) { drawLevel(it) } }
    private val digits by lazy { TextView(this) }

    /** What the hands show, in minutes since noon or midnight: at first at least three hours away. */
    private var shown = (now() + Random.nextInt(185, 535)) % HALF_DAY

    /** How far round a turn of the hand held goes, in minutes; none is held at 0. */
    private var turning = 0
    private var lastAngle = 0f
    private var moved = false

    /** For how long it has been right, in seconds. */
    private var correctFor = 0f
    private var hiccup = 0f

    /** In the middle, or a little to the left on a small screen, where the clues would cover it. */
    private val centreX get() = min(bar.left + bar.width / 2f, bar.right - CLUES_DP * sketch.dp - radius)
    private val radius get() = (digits.top - 24 * sketch.dp) / 2
    private val centreY get() = 18 * sketch.dp + radius

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            topToTop = UNSET
            bottomMargin = (52 * sketch.dp).toInt()
        }
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = UNSET
            verticalBias = 0.08f
        }
        digits.textSize = 24f
        digits.gravity = Gravity.CENTER
        val place = ConstraintLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply {
            startToStart = R.id.bar
            endToEnd = R.id.bar
            bottomToTop = R.id.bar
            bottomMargin = (6 * sketch.dp).toInt()
        }
        findViewById<ViewGroup>(R.id.level).addView(digits, 0, place)
        sketch.keepScreenOn = true
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    private fun now(): Float {
        val now = Calendar.getInstance()
        return now[Calendar.HOUR] * 60 + now[Calendar.MINUTE] + now[Calendar.SECOND] / 60f
    }

    private fun away() = abs(shown - now()).let { min(it, HALF_DAY - it) }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val x = event.x - centreX
        val y = event.y - centreY
        val angle = Math.toDegrees(atan2(x, -y).toDouble()).toFloat()
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                turning = if (hypot(x, y) < radius * 1.25f) handAt(angle, hypot(x, y)) else 0
                moved = false
            }
            MotionEvent.ACTION_MOVE -> if (turning > 0) {
                shown = (shown + between(lastAngle, angle) / 360 * turning + HALF_DAY) % HALF_DAY
                moved = true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (turning > 0 && moved && away() > CLOSE_ENOUGH) {
                    hiccup = 1f
                }
                turning = 0
            }
        }
        lastAngle = angle
        return true
    }

    /** The closest hand, but the short one is out of reach near the edge. */
    private fun handAt(angle: Float, distance: Float): Int {
        val hours = abs(between(shown / 2, angle))
        val minutes = abs(between(shown * 6 % 360, angle))
        return if (distance < radius * 0.65f && hours < minutes) HALF_DAY else HOUR
    }

    /** The shortest way from an angle to another. */
    private fun between(from: Float, to: Float) = ((to - from) % 360 + 540) % 360 - 180

    private fun step(elapsed: Float) {
        hiccup = (hiccup - elapsed / 0.6f).coerceAtLeast(0f)
        correctFor = if (away() <= CLOSE_ENOUGH) correctFor + elapsed else 0f
        filled = (correctFor * FULL).toInt()
        val minutes = shown.toInt()
        val text = String.format(Locale.getDefault(), "%d:%02d", (minutes / HOUR + 11) % 12 + 1, minutes % HOUR)
        digits.translationX = centreX - bar.left - bar.width / 2f
        if (digits.text.toString() != text) {
            digits.text = text
        }
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        canvas.drawCircle(centreX, centreY, radius, stroke(ink, 4f))
        for (hour in 0 until 12) {
            canvas.withRotation(hour * 30f, centreX, centreY) {
                val long = if (hour % 3 == 0) 16 else 8
                canvas.drawLine(centreX, centreY - radius + 8 * dp, centreX, centreY - radius + (8 + long) * dp, stroke(ink, 3f))
            }
        }
        drawHand(canvas, shown / 2, 0.5f, 11f, ink)
        drawHand(canvas, shown * 6, 0.8f, 6f, fill)
        // Alive, and startled when the hands are let go at the wrong time
        val second = Calendar.getInstance()[Calendar.SECOND] * 6 + sin(hiccup * 22) * hiccup * 14
        canvas.withRotation(second, centreX, centreY) {
            canvas.drawLine(centreX, centreY + radius * 0.16f, centreX, centreY - radius * 0.86f, stroke(ink, 1.5f))
        }
        canvas.drawCircle(centreX, centreY, 7 * dp, solid(ink))
        canvas.drawCircle(centreX, centreY, 2.5f * dp, solid(ground))
    }

    private fun Sketch.drawHand(canvas: Canvas, angle: Float, length: Float, thickness: Float, color: Int) {
        canvas.withRotation(angle, centreX, centreY) {
            canvas.drawLine(centreX, centreY, centreX, centreY - radius * length, stroke(ground, thickness + 4))
            canvas.drawLine(centreX, centreY, centreX, centreY - radius * length, stroke(color, thickness))
        }
    }

    private companion object {
        const val CLUES_DP = 232
        const val HOUR = 60
        const val HALF_DAY = 720
        const val CLOSE_ENOUGH = 4f
    }
}
