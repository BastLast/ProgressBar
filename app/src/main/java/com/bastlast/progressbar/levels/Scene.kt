package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PointF
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.text.TextPaint
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.annotation.StringRes
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.max
import kotlin.math.min

/**
 * The drawing of a level that no button can tell, as large as the screen and alive only while it is shown.
 *
 * Its origin is the middle of the bar. Its unit is that of a stage of 840 by 400, shrunk or grown to fit the
 * screen, so that a level is drawn once for every phone.
 */
@SuppressLint("ViewConstructor")
class Scene(
    private val level: Level,
    /** What the drawing shows, for who cannot see it. */
    @StringRes description: Int,
    /** Under the number and the bar rather than over them. */
    behind: Boolean = false,
    private val step: (seconds: Float) -> Unit = {},
    private val draw: Canvas.() -> Unit,
    private val touch: (action: Int, finger: PointF) -> Unit = { _, _ -> }
) : View(level), Easel {
    private val bar: View = level.findViewById(R.id.bar)
    private val number: TextView = level.findViewById(R.id.number)
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeCap = Paint.Cap.ROUND; strokeJoin = Paint.Join.ROUND }
    private val finger = PointF()
    private var last = 0L

    override val ground = level.paint(R.attr.ground)
    override val ink = level.paint(R.attr.ink)
    override val fill = level.paint(R.attr.fill)
    override val onFill = level.paint(R.attr.on_fill)
    override val track = level.paint(R.attr.track_color)

    /** Whether the drawing is dark on a light ground: shadows and darkness are dark in any look. */
    override val isInkDark = ColorUtils.calculateLuminance(ink) < ColorUtils.calculateLuminance(ground)

    /** When the finger did what is being told, which a slow phone may only learn later. */
    var touchedAt = 0L
        private set

    /** Which of the fingers was lifted, in the order they came. */
    var lifted = 0
        private set

    /** Where a finger that joins the first one came down. */
    val another = PointF()

    /** Whether it goes on moving once the level is lost. */
    var outlives = false

    /** Seconds the drawing has lived. */
    override var time = 0f
        private set

    /** Pixels in a unit. */
    val unit: Float get() = min(width / STAGE_WIDTH, height / STAGE_HEIGHT)

    /** From the middle of the bar to one of its ends. */
    val reach: Float get() = bar.width / 2f / unit

    private val middleX get() = bar.left + bar.width / 2f
    private val middleY get() = bar.top + bar.height / 2f

    /** The edges of the screen. */
    val edges: RectF get() = RectF(-middleX / unit, -middleY / unit, (width - middleX) / unit, (height - middleY) / unit)

    /** How far a camera in the screen comes in from a side, on both: the phone may be turned round. */
    val camera: Float
        get() {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return 0f
            return rootWindowInsets?.displayCutout?.let { max(it.safeInsetLeft, it.safeInsetRight) / unit } ?: 0f
        }

    /** A screen that turns may be laid out once with no size at all: nothing can be drawn nor placed then. */
    private val isMeasured get() = isLaidOut && width > 0 && height > 0 && bar.width > 0

    /** Before the view is added below: when a screen is made again, its window is there at once. */
    private val tick = object : Runnable {
        override fun run() {
            val now = System.nanoTime()
            val seconds = ((now - last) / 1e9f).coerceAtMost(LONGEST_STEP)
            last = now
            // While the player is being asked something, it holds its breath
            if (isMeasured && !level.asking) {
                time += seconds
                // Lost, all stands still until it starts again, but for what tells how it was
                if (!level.isFallen || outlives) step(seconds)
                invalidate()
            }
            postOnAnimation(this)
        }
    }

    init {
        contentDescription = level.getString(description)
        if (!level.startsOver) {
            alpha = 0f
            animate().alpha(1f).duration = ENTRANCE_MS
        }
        val screen = level.findViewById<ViewGroup>(R.id.level)
        screen.addView(
            this, if (behind) 0 else screen.indexOfChild(level.findViewById(R.id.curtain)),
            ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        )
    }

    override fun onWindowVisibilityChanged(visibility: Int) {
        super.onWindowVisibilityChanged(visibility)
        removeCallbacks(tick)
        if (visibility == VISIBLE) {
            last = System.nanoTime()
            postOnAnimation(tick)
        }
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        removeCallbacks(tick)
    }

    override fun onDraw(canvas: Canvas) = canvas.withTranslation(middleX, middleY) {
        scale(unit, unit)
        draw()
    }

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        finger.set(toX(event.x), toY(event.y))
        touchedAt = event.eventTime
        if (event.actionMasked == MotionEvent.ACTION_POINTER_DOWN) another.set(toX(event.getX(event.actionIndex)), toY(event.getY(event.actionIndex)))
        if (event.actionMasked == MotionEvent.ACTION_POINTER_UP) lifted = event.actionIndex
        touch(event.actionMasked, finger)
        return true
    }

    fun toX(pixels: Float) = (pixels - middleX) / unit

    fun toY(pixels: Float) = (pixels - middleY) / unit

    /** Where a point of the drawing is on the screen. */
    fun toScreen(x: Float, y: Float): Pair<Float, Float> {
        val place = IntArray(2).also(::getLocationOnScreen)
        return place[0] + middleX + x * unit to place[1] + middleY + y * unit
    }

    override fun solid(colour: Int): Paint = paint.apply {
        style = Paint.Style.FILL
        color = colour
        shader = null
    }

    override fun line(colour: Int, width: Float): Paint = paint.apply {
        style = Paint.Style.STROKE
        color = colour
        strokeWidth = width
        shader = null
    }

    /** The writing of the number, at the same size on the screen or at another. */
    fun lettering(colour: Int): Paint = lettering(colour, number.textSize / unit)

    override fun lettering(colour: Int, size: Float): Paint = TextPaint(number.paint).apply {
        isAntiAlias = true
        textAlign = Paint.Align.CENTER
        textSize = size
        color = colour
        shader = null
    }

    /** Hides the number, for a level that draws it itself. */
    fun takeNumber() {
        number.isInvisible = true
    }

    /** The line the number is written on, and the middle of it. */
    val baseline: Float get() = toY(number.top + number.baseline.toFloat())
    val numberX: Float get() = toX(number.left + number.width / 2f)

    /** Where a digit of the number is drawn, without the blank around it. */
    fun digit(index: Int): RectF {
        val glyph = Rect().also { number.paint.getTextBounds(number.text.toString(), index, index + 1, it) }
        val left = number.left + number.totalPaddingLeft + number.layout.getPrimaryHorizontal(index)
        val top = number.top + number.baseline
        return RectF(toX(left + glyph.left), toY(top + glyph.top.toFloat()), toX(left + glyph.right), toY(top + glyph.bottom.toFloat()))
    }

    fun dp(value: Int) = value * resources.displayMetrics.density / unit

    /** The ink and the ground in one shade: 0 is the ground, 1 the ink. */
    override fun shade(amount: Float) = ColorUtils.blendARGB(ground, ink, amount)

    private companion object {
        const val STAGE_WIDTH = 840f
        const val STAGE_HEIGHT = 400f
        const val LONGEST_STEP = 0.05f
        const val ENTRANCE_MS = 320L
    }
}

/** The same colour, seen through. */
fun Int.faded(opacity: Float) = ColorUtils.setAlphaComponent(this, (opacity.coerceIn(0f, 1f) * 255).toInt())

/** Goes towards a goal, faster when it is far. */
fun Float.towards(goal: Float, speed: Float, seconds: Float) = this + (goal - this) * min(1f, speed * seconds)
