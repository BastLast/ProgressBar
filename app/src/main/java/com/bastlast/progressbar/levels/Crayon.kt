package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.view.View
import android.view.ViewGroup
import com.bastlast.progressbar.R
import androidx.core.graphics.withRotation
import androidx.core.graphics.withSave
import kotlin.math.pow

/**
 * The few strokes that some scenes are drawn with, under the same names as on iPhone (Crayon.swift), for a drawing to be
 * the same on both: whoever changes one of them changes the other. Its [canvas] is that of the frame being drawn.
 */
internal class Crayon(val scene: Scene) {
    lateinit var canvas: Canvas
    val ink get() = scene.ink
    val fill get() = scene.fill
    val ground get() = scene.ground
    val onFill get() = scene.onFill
    val track get() = scene.track
    val time get() = scene.time

    fun shade(amount: Float) = scene.shade(amount)
    fun either(isSo: Boolean, yes: Float, no: Float) = if (isSo) yes else no
    fun <T> pick(isSo: Boolean, yes: T, no: T) = if (isSo) yes else no

    /** So many times, told which one it is, from 0. */
    inline fun each(count: Int, draw: (Float) -> Unit) { for (one in 0 until count) draw(one.toFloat()) }

    /** What is left of a count that goes round. */
    fun mod(a: Float, b: Float) = ((a % b) + b) % b

    fun power(a: Float, b: Float) = a.pow(b)

    fun fill(path: Path, colour: Int) = canvas.drawPath(path, scene.solid(colour))
    fun trace(path: Path, colour: Int, width: Float) = canvas.drawPath(path, scene.line(colour, width))
    fun line(x: Float, y: Float, x2: Float, y2: Float, colour: Int, width: Float) = canvas.drawLine(x, y, x2, y2, scene.line(colour, width))
    fun disc(x: Float, y: Float, radius: Float, colour: Int) = canvas.drawCircle(x, y, radius, scene.solid(colour))
    fun ring(x: Float, y: Float, radius: Float, colour: Int, width: Float) = canvas.drawCircle(x, y, radius, scene.line(colour, width))
    fun oval(left: Float, top: Float, right: Float, bottom: Float, colour: Int) = canvas.drawOval(left, top, right, bottom, scene.solid(colour))
    fun box(left: Float, top: Float, right: Float, bottom: Float, round: Float, colour: Int) = canvas.drawRoundRect(left, top, right, bottom, round, round, scene.solid(colour))
    fun frame(left: Float, top: Float, right: Float, bottom: Float, round: Float, colour: Int, width: Float) = canvas.drawRoundRect(left, top, right, bottom, round, round, scene.line(colour, width))

    /** A part of a circle, in degrees from its right and clockwise. */
    fun arc(x: Float, y: Float, radius: Float, from: Float, over: Float, colour: Int, width: Float) = canvas.drawArc(x - radius, y - radius, x + radius, y + radius, from, over, false, scene.line(colour, width))

    /** Written around its middle, or only its outline. */
    fun write(text: String, x: Float, y: Float, size: Float, colour: Int, outline: Float = 0f) = canvas.drawText(text, x, y + size * 0.364f, scene.lettering(colour, size).apply {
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
