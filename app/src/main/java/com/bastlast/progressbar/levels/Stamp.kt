package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import androidx.core.graphics.createBitmap
import kotlin.math.ceil

/** A part of a [Scene] drawn once, then laid as often as needed: many paths at every frame are too much for a slow phone. */
internal class Stamp(private val scene: Scene, private val area: () -> RectF, private val draw: Canvas.() -> Unit) {
    /** As large on every side of its middle. */
    constructor(scene: Scene, reach: Float, draw: Canvas.() -> Unit) : this(scene, { RectF(-reach, -reach, reach, reach) }, draw)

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

    private fun make(now: RectF): Bitmap {
        place = now
        unit = scene.unit
        val made = createBitmap(ceil(now.width() * unit).toInt().coerceAtLeast(1), ceil(now.height() * unit).toInt().coerceAtLeast(1))
        Canvas(made).run {
            scale(unit, unit)
            translate(-now.left, -now.top)
            draw()
        }
        picture = made
        return made
    }
}
