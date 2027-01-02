package com.bastlast.progressbar.workshop

import com.bastlast.progressbar.levels.Crayon

/** The backdrops of the workshop, the same as on the iPhone (DecorDrawing.swift): from (0, 0) to as wide and as high as the screen is. */
internal fun Crayon.decor(name: String, wide: Float, high: Float) {
    if (name.isEmpty()) return
    box(0f, high * 0.8f, wide, high, 0f, shade(0.14f))
}
