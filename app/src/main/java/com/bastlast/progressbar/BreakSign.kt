package com.bastlast.progressbar

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.view.View
import android.view.animation.OvershootInterpolator
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withSave

/**
 * What tells a fall of the HARDCORE mode, wherever it comes from: the level goes dark, and a bar breaks in two over it.
 * An empty bar would show nothing.
 */
internal class BreakSign(context: Context) : View(context) {
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = context.paint(R.attr.fill) }
    private val dark = ColorUtils.setAlphaComponent(context.paint(R.attr.ground), DARK)
    private val path = Path()

    /** From 0, whole, to 1, in two pieces. */
    private var apart = 1f

    init {
        // Over the drawings of the level, under the count of what was broken
        elevation = 1.9f * resources.displayMetrics.density
        outlineProvider = null
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun snap() {
        if (isCalm) return
        ValueAnimator.ofFloat(0f, 1f).apply {
            duration = SNAP_MS
            interpolator = OvershootInterpolator(3f)
            addUpdateListener {
                apart = it.animatedValue as Float
                invalidate()
            }
        }.start()
    }

    override fun onDraw(canvas: Canvas) {
        canvas.drawColor(if (apart < 0.1f) Color.TRANSPARENT else dark)
        canvas.translate(width / 2f, height * 0.428f)
        canvas.scale(resources.displayMetrics.density, resources.displayMetrics.density)
        for (side in listOf(-1f, 1f)) canvas.withSave {
            translate(side * 16 * apart, 12 * apart)
            rotate(side * 9 * apart)
            drawPath(half(side), fill)
        }
    }

    /** Jagged where it broke. */
    private fun half(side: Float) = path.apply {
        rewind()
        moveTo(-3f, -HIGH)
        lineTo(5f, -HIGH / 4)
        lineTo(-4f, HIGH / 3)
        lineTo(2f, HIGH)
        lineTo(side * (HALF - HIGH), HIGH)
        arcTo(side * (HALF - HIGH) - HIGH, -HIGH, side * (HALF - HIGH) + HIGH, HIGH, 90f, -180f * side, false)
        close()
    }

    private companion object {
        const val HALF = 130f
        const val HIGH = 10f
        const val DARK = 184
        const val SNAP_MS = 320L
    }
}
