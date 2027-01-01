package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import androidx.core.graphics.createBitmap
import kotlin.math.ceil

/** A part of a [Scene] drawn once, then laid as often as needed: many paths at every frame are too much for a slow phone. */
internal class Stamp(
    private val scene: Scene,
    private val area: () -> RectF,
    /** Behind all the rest, and nothing to be seen through it: that is lighter. */
    private val isGround: Boolean = false,
    private val draw: Canvas.() -> Unit
) {
    /** As large on every side of its middle. */
    constructor(scene: Scene, reach: Float, draw: Canvas.() -> Unit) : this(scene, { RectF(-reach, -reach, reach, reach) }, draw = draw)

    private val paint = Paint(Paint.FILTER_BITMAP_FLAG)
    private var place = RectF()
    private var picture: Bitmap? = null

    /** The window may have changed since. */
    private var unit = 0f

    fun lay(canvas: Canvas) {
        val now = area()
        val known = picture?.takeIf { unit == scene.unit && place == now } ?: make(now)
        canvas.drawBitmap(known, null, place, paint)
    }

    /** Seen only within this outline: lighter than to cut it out of the canvas. */
    fun fill(canvas: Canvas, outline: Path) {
        val now = area()
        val known = picture?.takeIf { unit == scene.unit && place == now } ?: make(now)
        if (within.shader == null || shown !== known) {
            shown = known
            within.shader = BitmapShader(known, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
                setLocalMatrix(Matrix().apply { setScale(1 / unit, 1 / unit); postTranslate(now.left, now.top) })
            }
        }
        canvas.drawPath(outline, within)
    }

    private val within = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private var shown: Bitmap? = null

    private fun make(now: RectF): Bitmap {
        place = now
        unit = scene.unit
        val made = createBitmap(ceil(now.width() * unit).toInt().coerceAtLeast(1), ceil(now.height() * unit).toInt().coerceAtLeast(1))
        if (isGround) made.setHasAlpha(false)
        Canvas(made).run {
            if (isGround) drawColor(scene.ground)
            scale(unit, unit)
            translate(-now.left, -now.top)
            draw()
        }
        picture = made
        return made
    }
}
