package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.app.Activity
import android.graphics.Canvas
import android.graphics.Paint
import android.os.SystemClock
import android.view.View
import android.view.ViewGroup
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import androidx.annotation.StringRes
import androidx.constraintlayout.widget.ConstraintLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint

/**
 * What a level draws by itself, over the whole screen, with the colours of the theme. The level makes it live
 * by calling [tick] regularly: [step] receives the seconds gone by, then [picture] is drawn again.
 */
@SuppressLint("ViewConstructor")
internal class Sketch(
    level: Activity,
    /** What the drawing shows, for who cannot see it. */
    @StringRes description: Int,
    private val step: (Float) -> Unit,
    private val picture: Sketch.(Canvas) -> Unit
) : View(level) {
    private val solid = Paint(Paint.ANTI_ALIAS_FLAG)
    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private var last = 0L

    val dp = resources.displayMetrics.density
    val ink = context.paint(R.attr.ink)
    val fill = context.paint(R.attr.fill)
    val ground = context.paint(R.attr.ground)
    val track = context.paint(R.attr.track_color)
    val line = context.paint(R.attr.line_color)

    init {
        contentDescription = level.getString(description)
    }

    /** Under the bar and the number, or over them; always under the hints. */
    fun show(over: Boolean = false) {
        val screen = (context as Activity).findViewById<ViewGroup>(R.id.level)
        val place = if (over) screen.indexOfChild(screen.findViewById(R.id.curtain)) else 0
        screen.addView(this, place, ConstraintLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
    }

    fun tick() {
        val now = SystemClock.uptimeMillis()
        // A long pause must not make everything jump
        step((now - last).coerceAtMost(LONGEST_STEP_MS) / 1_000f)
        last = now
        invalidate()
    }

    fun solid(color: Int, alpha: Float = 1f): Paint = solid.with(color, alpha)

    fun stroke(color: Int, thickness: Float, alpha: Float = 1f): Paint =
        stroke.with(color, alpha).apply { strokeWidth = thickness * dp }

    private fun Paint.with(color: Int, alpha: Float) = apply {
        this.color = color
        this.alpha = (this.alpha * alpha.coerceIn(0f, 1f)).toInt()
    }

    override fun onDraw(canvas: Canvas) = picture(canvas)

    companion object {
        const val FRAME_MS = 16L
        private const val LONGEST_STEP_MS = 50L
    }
}
