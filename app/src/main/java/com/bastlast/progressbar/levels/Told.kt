package com.bastlast.progressbar.levels

import android.graphics.Path

/** A path told as in a picture of the web, "M 0 0 L 9 0 Q 9 9 0 9 Z": the same text draws the same on iPhone. */
internal fun told(text: String) = Path().apply {
    val words = text.split(' ')
    var index = 0
    fun next() = words[index++].toFloat()
    while (index < words.size) {
        when (words[index++]) {
            "M" -> moveTo(next(), next())
            "L" -> lineTo(next(), next())
            "Q" -> quadTo(next(), next(), next(), next())
            "C" -> cubicTo(next(), next(), next(), next(), next(), next())
            else -> close()
        }
    }
}
