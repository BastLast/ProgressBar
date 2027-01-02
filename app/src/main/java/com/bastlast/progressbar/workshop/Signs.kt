package com.bastlast.progressbar.workshop

import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.drawable.Drawable
import androidx.core.graphics.PathParser
import androidx.core.graphics.withTranslation

/**
 * The signs of the workshop, on a square of 24: those a level can be made of, then those of its keys and menus. Each is
 * made of parts: f is filled, a part inside another being a hole; s is a line, as thick as the number after it. "o" is
 * a circle: its middle and its radius.
 */
object Signs {
    private val DRAWINGS = mapOf(
        "star" to "f M12 1.8l3.1 6.6 7.2 1-5.2 5 1.3 7.2L12 18.1l-6.4 3.5 1.3-7.2-5.2-5 7.2-1z",
        "heart" to "f M12 21.5C5 15.8 1.5 12.5 1.5 8.2 1.5 5 4 2.7 6.9 2.7c2.1 0 4 1.1 5.1 3 1.1-1.9 3-3 5.1-3 2.9 0 5.4 2.3 5.4 5.5 0 4.3-3.5 7.6-10.5 13.3z",
        "bolt" to "f M14 1 4 13.8h6.5L9 23l11-13.5h-7z",
        "flame" to "f M12.5 1c.6 3.8 7 6.3 7 12.8 0 5-3.4 9-7.5 9s-7.5-3.6-7.5-8.2c0-3.2 1.8-5.2 3.2-6.7.2 1.8.8 2.9 1.8 3.4C9.4 7.5 10.3 3.7 12.5 1z " +
            "M12 20.5c1.9 0 3.2-1.3 3.2-3.2 0-2-1.7-3.3-3.4-4.8-1.3 1.9-3 2.9-3 4.7 0 2 1.3 3.3 3.2 3.3z",
        "drop" to "f M12 1c4 5.4 7.5 9.3 7.5 13.7 0 4.5-3.4 8-7.5 8s-7.5-3.5-7.5-8C4.5 10.3 8 6.4 12 1z",
        "moon" to "f M22 14.8A10.3 10.3 0 1 1 9.2 2 8.6 8.6 0 0 0 22 14.8z",
        "sun.max" to "f o12 12 5;s2.4 M12 1.7v2.4M12 19.9v2.4M1.7 12h2.4M19.9 12h2.4M4.7 4.7l1.7 1.7M17.6 17.6l1.7 1.7M4.7 19.3l1.7-1.7M17.6 6.4l1.7-1.7",
        "bell" to "f M12 1.5a7 7 0 0 0-7 7c0 5.3-3 7-3 9.5h20c0-2.5-3-4.2-3-9.5a7 7 0 0 0-7-7z;f M8.5 19.7h7a3.5 3.5 0 0 1-7 0z",
        "lock" to "f M6 10.5h12a2.5 2.5 0 0 1 2.5 2.5v7a2.5 2.5 0 0 1-2.5 2.5H6A2.5 2.5 0 0 1 3.5 20v-7A2.5 2.5 0 0 1 6 10.5z;s2.6 M7.3 11V7a4.7 4.7 0 0 1 9.4 0v4",
        "key" to "f o8 8 6.5 o6.5 6.5 2;f M10.5 13.5l3-3 9 9v3h-4v-2.7h-2.7v-2.7h-2z",
        "eye" to "f M12 4C6.2 4 2.4 8.5.7 12c1.7 3.5 5.5 8 11.3 8s9.6-4.5 11.3-8C21.6 8.5 17.8 4 12 4z o12 12 4.8 o12 12 2.7",
        "leaf" to "f M22 2C11 2 2.5 5.5 2.5 14c0 4.3 3.2 7.7 7.7 7.7C19 21.7 22 13 22 2z M4.5 22c2.2-6 6-10 11.5-13-4.5 3.8-7.7 8-9.3 13.5z",
        "arrowshape.right" to "f M13 2.8c0-.9.9-1.2 1.5-.6l8.2 8.7c.6.6.6 1.6 0 2.2l-8.2 8.7c-.6.6-1.5.3-1.5-.6v-4.7H2.8c-.8 0-1.3-.5-1.3-1.3V8.8c0-.8.5-1.3 1.3-1.3H13z",
        "music.note" to "f o6.2 18.3 3.7;f o17.8 15.8 3.7;s2.4 M8.7 18V5.5M20.3 15.5V3;f M7.5 4.5l14-3v4.8l-14 3z",
        "iphone" to "s2.2 M8.5 1.8h7a2.5 2.5 0 0 1 2.5 2.5v15.4a2.5 2.5 0 0 1-2.5 2.5h-7A2.5 2.5 0 0 1 6 19.7V4.3a2.5 2.5 0 0 1 2.5-2.5zM10.7 4.8h2.6",
        "plus" to "s4 M12 3.5v17M3.5 12h17",
        "pawprint" to "f M12 11.5c-3.7 0-7 4-7 7 0 2.2 1.6 3.3 3.5 3.3 1.4 0 2.3-.7 3.5-.7s2.1.7 3.5.7c1.9 0 3.5-1.1 3.5-3.3 0-3-3.3-7-7-7z;" +
            "s4.2 M3.5 10v1.2M8.7 4.5v1.7M15.3 4.5v1.7M20.5 10v1.2",
        "camera" to "f M8.7 3.5 7 6H4a3 3 0 0 0-3 3v9a3 3 0 0 0 3 3h16a3 3 0 0 0 3-3V9a3 3 0 0 0-3-3h-3l-1.7-2.5z o12 13.3 4.7 o12 13.3 2.7",
        "ladybug" to "f o12 14.3 8 M11.3 7h1.4v15.5h-1.4z o7.9 12.3 1.5 o8.5 17.5 1.5 o16.1 12.3 1.5 o15.5 17.5 1.5;f M7.3 6.3a4.8 4.8 0 0 1 9.4 0 9.7 9.7 0 0 0-9.4 0z;" +
            "s1.6 M4.8 10.3 2 8M4 14.8H1M5.2 19l-2.7 2.2M19.2 10.3 22 8M20 14.8h3M18.8 19l2.7 2.2M9.5 2.8 8.2 1M14.5 2.8 15.8 1",
        "hare" to "f o17.7 11.3 4 o19 10.5 .9;s3 M15.8 8.5 12.8 2.7M18.2 7.7 17.5 1.8;f M17 20.5H6.5C3.5 20.5 2 18.8 2 16.5 2 12.7 5.7 10.5 9.5 10.5c5.5 0 8 3.8 8 7.5 0 .9-.1 1.8-.5 2.5z;f o2.7 14.3 2.2;s2.6 M9 21h8.5",
        "tortoise" to "f M1.8 16.3A8.3 8.3 0 0 1 18.2 16.3z M6.5 14.5h7l-1.6-3.3H8.1z;f o20.3 12.7 2.9 o21.3 12 .7;s3.6 M5.3 18v1.7M14.7 18v1.7;s2.6 M14 17.3l4.7-2",
        "ant" to "f o19 9.5 3.3 o20 8.7 .8;f M9.5 12c0-1.4 1.7-2.5 3.6-2.5s3.6 1.1 3.6 2.5-1.7 2.5-3.6 2.5S9.5 13.4 9.5 12z;f M.8 12c0-2.3 2.1-4.2 4.7-4.2s4.7 1.9 4.7 4.2-2.1 4.2-4.7 4.2S.8 14.3.8 12z;" +
            "s1.7 M11.3 13.5 8 19.5M13.2 14v6M15 13.5l3.5 6M20 6.8l1.5-3.3M18 6.5l-.5-3.5",
        "face.smiling" to "f o12 12 10.8 o8.3 9.3 1.6 o15.7 9.3 1.6 M6.8 13.5c.8 3.2 2.8 5 5.2 5s4.4-1.8 5.2-5z",
        "crown" to "f M1.8 7.2l5.4 4L12 4l4.8 7.2 5.4-4-2 11.3H3.8z;f o12 3.7 1.7 o1.9 7 1.5 o22.1 7 1.5;s2.2 M4.7 21.3h14.6",

        "back" to "s2.8 M15 4 7 12l8 8",
        "add" to "s2.6 M12 4.5v15M4.5 12h15",
        "rules" to "s2.4 M9 5.5h11.5M9 12h11.5M9 18.5h11.5;f o4 5.5 1.6 o4 12 1.6 o4 18.5 1.6",
        "level" to "s2.3 M3 7h9.5M19.5 7H21M3 17h1.5M11.5 17H21 o16 7 3 o8 17 3",
        "undo" to "s2.4 M8.5 4 3.5 9l5 5M4 9h10.5a5.7 5.7 0 0 1 0 11.4H9",
        "again" to "s2.4 M4.3 12.3a7.8 7.8 0 1 0 2.6-5.9M6.3 1.8v5h5",
        "play" to "f M6 3.8v16.4c0 1 1.1 1.6 2 1.1l13.3-8.2c.8-.5.8-1.7 0-2.2L8 2.7c-.9-.5-2 .1-2 1.1z",
        "bar" to "s2 M6 8h12a4 4 0 0 1 0 8H6a4 4 0 0 1 0-8z;f M6 8h6v8H6a4 4 0 0 1 0-8z",
        "number" to "s2.3 M9.5 3.5l-2 17M16.8 3.5l-2 17M4 8.7h17M3 15.3h17",
        "words" to "s2.3 M1.8 18.5 6.8 5.5l5 13M3.5 14.3h6.6 o17.8 14.9 3.5 M21.3 11v7.5",
        "button" to "f M6 5.5h12a4 4 0 0 1 4 4v5a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4v-5a4 4 0 0 1 4-4z M7.7 10.9h8.6v2.2H7.7z",
        "box" to "f M6 3.5h12A2.5 2.5 0 0 1 20.5 6v12a2.5 2.5 0 0 1-2.5 2.5H6A2.5 2.5 0 0 1 3.5 18V6A2.5 2.5 0 0 1 6 3.5z",
        "disc" to "f o12 12 9",
        "sign" to "f M12 1.8l3.1 6.6 7.2 1-5.2 5 1.3 7.2L12 18.1l-6.4 3.5 1.3-7.2-5.2-5 7.2-1z",
        "actor" to "f M3.5 2.2l5 3.6a11 11 0 0 1 7 0l5-3.6v10.3a8.5 8.5 0 0 1-17 0z o8.7 11.7 1.5 o15.3 11.7 1.5 M10.7 15.2h2.6L12 16.9z",
        "decor" to "s2.1 M4.5 4h15A2.5 2.5 0 0 1 22 6.5v11a2.5 2.5 0 0 1-2.5 2.5h-15A2.5 2.5 0 0 1 2 17.5v-11A2.5 2.5 0 0 1 4.5 4zM2.5 17l5.5-6 4.5 5 3-3 6 5;f o16.3 8.6 1.9",
        "mood" to "s2.1 o12 12 9.5 M8 14.3c.9 1.6 2.3 2.4 4 2.4s3.1-.8 4-2.4;f o8.7 9.6 1.4 o15.3 9.6 1.4",
        "trash" to "s2.1 M3.5 6.3h17M9 6V3h6v3M5.5 6.5l1 14.5h11l1-14.5M10 10.5v6.5M14 10.5v6.5",
        "shown" to "s2.2 M12 5C6.8 5 3.4 8.9 1.8 12c1.6 3.1 5 7 10.2 7s8.6-3.9 10.2-7C20.6 8.9 17.2 5 12 5z o12 12 3.2",
        "hidden" to "s2.2 M12 5C6.8 5 3.4 8.9 1.8 12c1.6 3.1 5 7 10.2 7s8.6-3.9 10.2-7C20.6 8.9 17.2 5 12 5zM4 2.5l16 19",
        "twin" to "s2.1 M7.5 16H5a2.5 2.5 0 0 1-2.5-2.5V5A2.5 2.5 0 0 1 5 2.5h8.5A2.5 2.5 0 0 1 16 5v2.5M10.5 8H19a2.5 2.5 0 0 1 2.5 2.5V19a2.5 2.5 0 0 1-2.5 2.5h-8.5A2.5 2.5 0 0 1 8 19v-8.5A2.5 2.5 0 0 1 10.5 8zM14.8 11.5v6.5M11.5 14.8h6.5",
        "wind" to "s2.3 M2.5 8.8h11.3a3 3 0 1 0-3-3M2.5 13.3H18a3.2 3.2 0 1 1-3.2 3.2M2.5 17.8h7.3",
        "turn" to "s2.4 M19.7 12.3a7.8 7.8 0 1 1-2.6-5.9M17.7 1.8v5h-5",
        "loose" to "s2 M12 2.5v19M2.5 12h19M9 5.3l3-2.8 3 2.8M9 18.7l3 2.8 3-2.8M5.3 9l-2.8 3 2.8 3M18.7 9l2.8 3-2.8 3",
        "mirror" to "s2 M12 2.5v3M12 8.5v3M12 14.5v3M12 20v1.5M15.5 6.5 21.5 18h-6z;f M9 4.8v13.9H1.8z",
        "tag" to "s2.2 M3 4.5V11l10.5 10.5L21.5 13.5 11 3H4.5A1.5 1.5 0 0 0 3 4.5z;f o7.5 7.5 1.7",
        "clock" to "s2.2 o12 12 9.3 M12 6.5V12l3.7 2.3",
        "cross" to "s2.5 M5.5 5.5l13 13M18.5 5.5l-13 13",
        "check" to "s2.8 M4 12.8l5.3 5.3L20.3 6.5",
        "receive" to "s2.3 M12 2.5v12M7 10l5 5 5-5M3.5 15v6h17v-6",
        "share" to "s2.3 M12 15V2.8M7 7.5l5-5 5 5M3.5 13v8h17v-8",
        "report" to "s2.2 M12 3 1.8 20.5h20.4zM12 9.5v5M12 17.3v.2",
        "tools" to "s2.2 M13.3 8.7 3.5 18.5l2.7 2.7L16 11.4M10.5 5.3 13.7 2.5l8 8-2.8 3.2z",
        "edit" to "s2.2 M3.5 20.5l1.2-5L16.2 4l3.8 3.8L8.5 19.3zM13.5 6.7l3.8 3.8",
        "link" to "s2.3 M9.7 14.3a4.3 4.3 0 0 0 6.1 0l4.2-4.2A4.3 4.3 0 0 0 13.9 4l-1.7 1.7M14.3 9.7a4.3 4.3 0 0 0-6.1 0L4 13.9A4.3 4.3 0 0 0 10.1 20l1.7-1.7",
        "more" to "f o4.8 12 2.3 o12 12 2.3 o19.2 12 2.3",
        "ring" to "s2 o12 12 9.5",
        "won" to "f o12 12 10.8 M6.3 12.5l4.3 4.3 7.6-8.6-1.9-1.7-5.8 6.5-2.3-2.3z",
        "erase" to "s2.2 M8.3 4.5H20A1.8 1.8 0 0 1 21.8 6.3v11.4a1.8 1.8 0 0 1-1.8 1.8H8.3L1.8 12zM11.5 9l6 6M17.5 9l-6 6",
        "type" to "s2.1 M4 5.5h16a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-9a2 2 0 0 1 2-2zM6 10h.2M10 10h.2M14 10h.2M18 10h.2M8 14.3h8",
        "colour" to "s2.2 M12 2.8a9.2 9.2 0 0 0 0 18.4c2.2 0 2.3-1.6 1.7-2.8-.8-1.5.2-3.1 1.9-3.1h2.5a3.1 3.1 0 0 0 3.1-3.1C21.2 6.8 17 2.8 12 2.8z;f o7.3 11.5 1.5 o10.3 7.3 1.5 o15.3 7.7 1.5",
        "not" to "s2.3 o12 12 9.3 M5.5 5.5l13 13",
        "clue" to "s2.6 M7 8a5 5 0 1 1 7.3 4.5c-1.7.9-2.3 1.7-2.3 3.5M12 20.3v.2",
        "sooner" to "s2.4 M20.5 12h-17M10 5.5 3.5 12l6.5 6.5",
        "later" to "s2.4 M3.5 12h17M14 5.5l6.5 6.5-6.5 6.5",
        "out" to "s2.2 o12 12 9.3 M7.5 12h9",
        "changed" to "s2.3 M4 10.5A8.3 8.3 0 0 1 19.3 8M20 13.5A8.3 8.3 0 0 1 4.7 16M19.8 2.5V8.2h-5.7M4.2 21.5v-5.7h5.7",
        "send" to "f M1.8 3.5l20.7 8.5L1.8 20.5l2.5-7.3 9.7-1.2-9.7-1.2z"
    )

    private class Part(val path: Path, val width: Float)

    private val parts = mutableMapOf<String, List<Part>>()

    private val CIRCLE = Regex("o([0-9.]+) ([0-9.]+) ([0-9.]+)")

    private fun parts(name: String): List<Part> = parts.getOrPut(name) {
        DRAWINGS.getValue(name).split(';').map { part ->
            val (kind, drawing) = part.split(' ', limit = 2)
            val path = PathParser.createPathFromPathData(CIRCLE.replace(drawing) { circle ->
                val (x, y, r) = circle.groupValues.drop(1).map(String::toFloat)
                "M${x - r} ${y}a$r $r 0 1 0 ${2 * r} 0a$r $r 0 1 0 ${-2 * r} 0z"
            })
            Part(path.apply { fillType = Path.FillType.EVEN_ODD }, kind.drop(1).toFloatOrNull() ?: 0f)
        }
    }

    fun has(name: String): Boolean = name in DRAWINGS

    /** Draws a sign in a square of this [size], from where the canvas is. */
    fun draw(canvas: Canvas, name: String, size: Float, paint: Paint) {
        canvas.save()
        canvas.scale(size / SIZE, size / SIZE)
        for (part in parts(name)) {
            paint.style = if (part.width > 0) Paint.Style.STROKE else Paint.Style.FILL
            paint.strokeWidth = part.width
            canvas.drawPath(part.path, paint)
        }
        canvas.restore()
        paint.style = Paint.Style.FILL
    }

    fun paint(): Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    private const val SIZE = 24f
}

/** A sign for a key or a menu. */
class SignDrawable(private val name: String, private val colour: Int, private val size: Int) : Drawable() {
    private val paint = Signs.paint().apply { color = colour }

    override fun getIntrinsicWidth() = size

    override fun getIntrinsicHeight() = size

    override fun draw(canvas: Canvas) = canvas.withTranslation(bounds.left.toFloat(), bounds.top.toFloat()) { Signs.draw(this, name, bounds.width().toFloat(), paint) }

    override fun setAlpha(alpha: Int) {
        paint.alpha = alpha
    }

    override fun setColorFilter(filter: ColorFilter?) {
        paint.colorFilter = filter
    }

    @Deprecated("Deprecated in Java")
    override fun getOpacity() = PixelFormat.TRANSLUCENT
}
