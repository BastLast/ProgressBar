package com.bastlast.progressbar

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.drawable.Drawable
import android.os.Build
import android.view.View
import android.widget.TextView
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** Whether what moves for nothing has to keep still. */
internal val isCalm get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !ValueAnimator.areAnimatorsEnabled()

/** What the HARDCORE mode adds over the top of any level: the fuse along the edge, and under it the count of falls. */
class HardSigns(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeCap = Paint.Cap.ROUND; strokeWidth = 5f }
    private val fill = context.paint(R.attr.fill)
    private val ink = context.paint(R.attr.ink)
    private val line = context.paint(R.attr.line_color)
    private val ground = context.paint(R.attr.ground)
    private val dp = resources.displayMetrics.density

    /** What is left of the fuse, from 1 to 0. */
    var left = 1f
        private set
    private var turned = 0f
    private var beat = 0f

    /** Falls of the climb; less than 0 where they are not counted. */
    var falls = -1
        set(value) {
            field = value
            contentDescription = if (value < 0) null else resources.getString(R.string.hard_falls_count, value)
            importantForAccessibility = if (value < 0) IMPORTANT_FOR_ACCESSIBILITY_NO else IMPORTANT_FOR_ACCESSIBILITY_YES
            invalidate()
        }

    /** Where the left is taken by the number of the level. */
    var isOnTheRight = false
        set(value) {
            field = value
            invalidate()
        }

    init {
        id = R.id.hard_signs
        // Over the drawings of the level, under the way back, which is where a finger goes
        elevation = 2 * dp
        outlineProvider = null
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun burn(left: Float, seconds: Float) {
        this.left = left.coerceIn(0f, 1f)
        turned += seconds * SPIN
        // The last quarter beats, once a second
        beat = if (left < LAST) beat + seconds else 0f
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        canvas.scale(dp, dp)
        val from = width / dp * MARGIN
        val to = width / dp * (1 - MARGIN)
        val end = from + (to - from) * left
        val swell = if (isCalm) (if (left < LAST) 2f else 0f) else 1 - cos(beat * 2 * PI.toFloat())
        canvas.drawLine(from, TOP, to, TOP, paint.of(line, 1f))
        if (left > 0) canvas.drawLine(from + 1.5f, TOP, end.coerceAtLeast(from + 1.5f), TOP, paint.of(fill, 3 + swell))
        if (left > 0 && left < 1) spark(canvas, end)
        if (falls >= 0) count(canvas, from, to)
    }

    private fun spark(canvas: Canvas, x: Float) {
        val turn = if (isCalm) 0f else turned
        for (ray in 0..3) {
            val long = if (ray % 2 == 0) 6.5f else 4f
            val angle = turn + ray * PI.toFloat() / 4
            canvas.drawLine(x - cos(angle) * long, TOP - sin(angle) * long, x + cos(angle) * long, TOP + sin(angle) * long, paint.of(ink, 2f))
        }
    }

    /** A bar in two pieces, and how many times one fell. */
    private fun count(canvas: Canvas, from: Float, to: Float) {
        val words = paint.of(ink, 0f).apply { style = Paint.Style.FILL; textSize = 14 * resources.configuration.fontScale.coerceAtMost(1.3f); typeface = android.graphics.Typeface.create("sans-serif-black", android.graphics.Typeface.NORMAL) }
        val wide = words.measureText(falls.toString())
        val x = if (isOnTheRight) to - 33 - wide else from
        canvas.drawRect(x - 2, 11f, x + 36 + wide, 29f, paint.of(ground, 0f).apply { style = Paint.Style.FILL })
        canvas.drawText(falls.toString(), x + 31, 25f, paint.of(ink, 0f).apply { style = Paint.Style.FILL })
        canvas.drawLine(x + 4, 18f, x + 11, 20f, paint.of(fill, 5f))
        canvas.drawLine(x + 18, 23f, x + 25, 20f, paint.of(fill, 5f))
    }

    private fun Paint.of(colour: Int, width: Float) = apply { color = colour; strokeWidth = width; style = Paint.Style.STROKE }

    private companion object {
        const val MARGIN = 0.07f
        const val TOP = 6.5f
        const val LAST = 0.25f
        const val SPIN = 9f
    }
}

/** The number of a level cracks: one line more for each fall, three at most, then it is whole again. */
class Cracks(falls: Int, ground: Int) : Drawable() {
    private val lines = LINES.take(falls % (LINES.size + 1))
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ground
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    override fun draw(canvas: Canvas) {
        paint.strokeWidth = bounds.height() * 0.034f
        for (line in lines) {
            val path = Path()
            for (point in line.indices step 2) {
                val x = bounds.left + line[point] * bounds.width()
                val y = bounds.top + line[point + 1] * bounds.height()
                if (point == 0) path.moveTo(x, y) else path.lineTo(x, y)
            }
            canvas.drawPath(path, paint)
        }
    }

    override fun setAlpha(alpha: Int) = Unit
    override fun setColorFilter(filter: ColorFilter?) = Unit

    @Deprecated("Android no longer asks for it")
    override fun getOpacity() = PixelFormat.TRANSLUCENT

    companion object {
        /** From its top to its bottom, or across it: shares of the width then of the height of what breaks. */
        private val LINES = listOf(
            floatArrayOf(0.30f, 0.10f, 0.43f, 0.33f, 0.32f, 0.50f, 0.52f, 0.69f, 0.42f, 0.92f),
            floatArrayOf(0.98f, 0.34f, 0.74f, 0.42f, 0.66f, 0.58f, 0.44f, 0.52f),
            floatArrayOf(0.02f, 0.66f, 0.20f, 0.60f, 0.36f, 0.72f, 0.47f, 0.64f, 0.72f, 0.84f)
        )

        fun draw(number: TextView, falls: Int) {
            number.foreground = Cracks(falls, number.context.paint(R.attr.ground))
        }
    }
}
