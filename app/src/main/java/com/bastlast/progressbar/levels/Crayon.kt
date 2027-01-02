package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.Typeface
import android.view.View
import android.view.ViewGroup
import com.bastlast.progressbar.R
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withRotation
import androidx.core.graphics.withSave
import kotlin.math.pow

/**
 * The few strokes that some scenes are drawn with, under the same names as on iPhone (Crayon.swift), for a drawing to be
 * the same on both: whoever changes one of them changes the other. Its [canvas] is that of the frame being drawn.
 */
internal class Crayon(private val easel: Easel) {
    lateinit var canvas: Canvas
    val isInkDark get() = easel.isInkDark
    val ink get() = easel.ink
    val fill get() = easel.fill
    val ground get() = easel.ground
    val onFill get() = easel.onFill
    val track get() = easel.track
    val time get() = easel.time

    fun shade(amount: Float) = easel.shade(amount)
    fun either(isSo: Boolean, yes: Float, no: Float) = if (isSo) yes else no
    fun <T> pick(isSo: Boolean, yes: T, no: T) = if (isSo) yes else no

    /** So many times, told which one it is, from 0. */
    inline fun each(count: Int, draw: (Float) -> Unit) { for (one in 0 until count) draw(one.toFloat()) }

    /** What is left of a count that goes round. */
    fun mod(a: Float, b: Float) = ((a % b) + b) % b

    fun power(a: Float, b: Float) = a.pow(b)

    fun fill(path: Path, colour: Int) = canvas.drawPath(path, easel.solid(colour))
    fun trace(path: Path, colour: Int, width: Float) = canvas.drawPath(path, easel.line(colour, width))
    fun line(x: Float, y: Float, x2: Float, y2: Float, colour: Int, width: Float) = canvas.drawLine(x, y, x2, y2, easel.line(colour, width))
    fun disc(x: Float, y: Float, radius: Float, colour: Int) = canvas.drawCircle(x, y, radius, easel.solid(colour))
    fun ring(x: Float, y: Float, radius: Float, colour: Int, width: Float) = canvas.drawCircle(x, y, radius, easel.line(colour, width))
    fun oval(left: Float, top: Float, right: Float, bottom: Float, colour: Int) = canvas.drawOval(left, top, right, bottom, easel.solid(colour))
    fun box(left: Float, top: Float, right: Float, bottom: Float, round: Float, colour: Int) = canvas.drawRoundRect(left, top, right, bottom, round, round, easel.solid(colour))
    fun frame(left: Float, top: Float, right: Float, bottom: Float, round: Float, colour: Int, width: Float) = canvas.drawRoundRect(left, top, right, bottom, round, round, easel.line(colour, width))

    /** A part of a circle, in degrees from its right and clockwise. */
    fun arc(x: Float, y: Float, radius: Float, from: Float, over: Float, colour: Int, width: Float) = canvas.drawArc(x - radius, y - radius, x + radius, y + radius, from, over, false, easel.line(colour, width))

    /** Written around its middle, or only its outline. */
    fun write(text: String, x: Float, y: Float, size: Float, colour: Int, outline: Float = 0f) = canvas.drawText(text, x, y + size * 0.364f, easel.lettering(colour, size).apply {
        if (outline > 0) {
            style = Paint.Style.STROKE
            strokeWidth = outline
            strokeJoin = Paint.Join.ROUND
        }
    })

    /** Drawn from there, turned by some degrees. */
    inline fun at(x: Float, y: Float, turn: Float = 0f, wide: Float = 1f, high: Float = 1f, draw: () -> Unit) = canvas.withRotation(0f) {
        translate(x, y)
        rotate(turn)
        scale(wide, high)
        draw()
    }

    inline fun clip(left: Float, top: Float, right: Float, bottom: Float, draw: () -> Unit) = canvas.withSave {
        clipRect(left, top, right, bottom)
        draw()
    }
}

/** What a [Crayon] takes its colours and its strokes from: the scene of a level, or one of its own. */
interface Easel {
    val ground: Int
    val ink: Int
    val fill: Int
    val onFill: Int
    val track: Int
    /** Whether the drawing is dark on a light ground. */
    val isInkDark: Boolean
    /** Seconds the drawing has lived. */
    val time: Float

    /** The ink and the ground in one shade: 0 is the ground, 1 the ink. */
    fun shade(amount: Float): Int
    fun solid(colour: Int): Paint
    fun line(colour: Int, width: Float): Paint
    fun lettering(colour: Int, size: Float): Paint
}

/** That of who draws outside a level, in these colours and with this [font]; whoever draws tells it the [time]. */
internal class LooseEasel(
    override val ground: Int, override val ink: Int, override val fill: Int, override val onFill: Int, override val track: Int, private val font: Typeface = Typeface.DEFAULT_BOLD
) : Easel {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeCap = Paint.Cap.ROUND; strokeJoin = Paint.Join.ROUND }
    override val isInkDark = ColorUtils.calculateLuminance(ink) < ColorUtils.calculateLuminance(ground)
    override var time = 0f

    override fun shade(amount: Float) = ColorUtils.blendARGB(ground, ink, amount)
    override fun solid(colour: Int) = paint.apply { style = Paint.Style.FILL; color = colour }
    override fun line(colour: Int, width: Float) = paint.apply { style = Paint.Style.STROKE; color = colour; strokeWidth = width }
    override fun lettering(colour: Int, size: Float) = Paint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER; typeface = font; textSize = size; color = colour }
}

/** What is drawn over the bar itself, in its own pixels. */
internal class OverTheBar(private val draw: Canvas.(Rect) -> Unit) : android.graphics.drawable.Drawable() {
    override fun draw(canvas: Canvas) = canvas.draw(bounds)
    override fun setAlpha(alpha: Int) = Unit
    override fun setColorFilter(filter: android.graphics.ColorFilter?) = Unit

    @Deprecated("Deprecated in Java")
    override fun getOpacity() = android.graphics.PixelFormat.TRANSLUCENT
}

/** Puts the middle of a view at a place of the drawing, wherever its layout has it. */
internal fun Scene.put(view: View, x: Float, y: Float) {
    val screen = parent as ViewGroup
    val box = Rect(0, 0, view.width, view.height)
    screen.offsetDescendantRectToMyCoords(view, box)
    val bar = screen.findViewById<View>(R.id.bar)
    view.translationX = bar.left + bar.width / 2f + x * unit - box.exactCenterX()
    view.translationY = bar.top + bar.height / 2f + y * unit - box.exactCenterY()
}

internal fun Path.to(x: Float, y: Float) = lineTo(x, y)
internal fun Path.bend(x1: Float, y1: Float, x: Float, y: Float) = quadTo(x1, y1, x, y)
internal fun Path.curve(x1: Float, y1: Float, x2: Float, y2: Float, x: Float, y: Float) = cubicTo(x1, y1, x2, y2, x, y)
