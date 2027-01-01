package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import androidx.core.graphics.createBitmap

/** The part of a drawing that does not move, drawn once and kept, until what it shows changes. */
internal class Still(private val scene: Scene, private val draw: Canvas.() -> Unit) {
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG)
    private var kept: Bitmap? = null
    private var shown: Any? = null

    /** [what] it shows, anything that changes along with it. */
    fun Canvas.show(what: Any = Unit) {
        val edges = scene.edges
        val unit = scene.unit
        val bitmap = kept?.takeIf { shown == what && it.width == scene.width && it.height == scene.height } ?: createBitmap(scene.width, scene.height).also {
            Canvas(it).apply {
                scale(unit, unit)
                translate(-edges.left, -edges.top)
                draw()
            }
            kept = it
            shown = what
        }
        save()
        translate(edges.left, edges.top)
        scale(1 / unit, 1 / unit)
        drawBitmap(bitmap, 0f, 0f, paint)
        restore()
    }
}
