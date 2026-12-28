package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.os.Bundle
import android.os.SystemClock
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ReplacementSpan
import android.view.View
import android.view.animation.CycleInterpolator
import android.widget.Button
import com.bastlast.progressbar.R

/** The same padlock as before, but the bar says nothing: its code is the number of the level, framed alike. */
class Level52 : Level(R.layout.level52_padlock) {
    private val digits by lazy { listOf(R.id.digit1, R.id.digit2).map { findViewById<Button>(it) } }
    private val shackle: View by lazy { findViewById(R.id.shackle) }
    private val code by lazy { number.text.toString().padStart(digits.size, '0') }
    private var lastPress = 0L
    private var opened = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.text = SpannableString(code).apply {
            code.indices.forEach { setSpan(Frame(resources.displayMetrics.density), it, it + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE) }
        }
        every(100) {
            if (lastPress > 0 && !opened && SystemClock.uptimeMillis() - lastPress > SETTLED_MS) {
                lastPress = 0
                resist()
            }
        }
    }

    override fun press(view: View) {
        if (opened) {
            return
        }
        val digit = view as Button
        digit.text = ((digit.text.toString().toInt() + 1) % 10).toString()
        digit.translationY = ROLL_PX
        digit.animate().translationY(0f).duration = ROLL_MS
        lastPress = SystemClock.uptimeMillis()
        if (digits.joinToString("") { it.text } == code) {
            opened = true
            shackle.animate().translationY(-shackle.height * 0.3f).setStartDelay(ROLL_MS).setDuration(180).withEndAction { filled = FULL }
        }
    }

    /** The shackle holds, and the number moves with it: they go together. */
    private fun resist() {
        shackle.animate().translationY(-shackle.height * 0.12f).setInterpolator(CycleInterpolator(2f)).duration = RESIST_MS
        number.animate().translationX(number.width * 0.05f).setInterpolator(CycleInterpolator(2f)).duration = RESIST_MS
    }

    /** A digit in the frame of those of the padlock. */
    private class Frame(private val dp: Float) : ReplacementSpan() {
        override fun getSize(paint: Paint, text: CharSequence, start: Int, end: Int, metrics: Paint.FontMetricsInt?): Int {
            metrics?.let(paint::getFontMetricsInt)
            return ((WIDTH_DP + GAP_DP) * dp).toInt()
        }

        override fun draw(canvas: Canvas, text: CharSequence, start: Int, end: Int, x: Float, top: Int, y: Int, bottom: Int, paint: Paint) {
            val left = x + GAP_DP / 2 * dp
            val tall = -paint.ascent() * CAPITAL
            val outline = Paint(paint).apply {
                style = Paint.Style.STROKE
                strokeWidth = 3 * dp
            }
            canvas.drawRoundRect(left, y - tall - MARGIN_DP * dp, left + WIDTH_DP * dp, y + MARGIN_DP * dp, 16 * dp, 16 * dp, outline)
            val middle = Paint(paint).apply { textAlign = Paint.Align.CENTER }
            canvas.drawText(text, start, end, left + WIDTH_DP / 2 * dp, y.toFloat(), middle)
        }

        private companion object {
            const val WIDTH_DP = 86f
            const val GAP_DP = 12f
            const val MARGIN_DP = 12f

            /** The height of a digit, compared with all the font leaves above the line. */
            const val CAPITAL = 0.75f
        }
    }

    private companion object {
        const val SETTLED_MS = 1_500L
        const val RESIST_MS = 420L
        const val ROLL_PX = 14f
        const val ROLL_MS = 120L
    }
}
