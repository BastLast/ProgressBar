package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path

/** A path through these points, given as x then y: straight from one to the next, and closed unless told otherwise. */
internal fun through(vararg places: Float, isClosed: Boolean = true) = Path().apply {
    moveTo(places[0], places[1])
    for (place in 2 until places.size step 2) lineTo(places[place], places[place + 1])
    if (isClosed) close()
}

/** A path that starts there, then goes on as told. */
internal inline fun from(x: Float, y: Float, build: Path.() -> Unit) = Path().apply {
    moveTo(x, y)
    build()
}

/** A flat part, its corners rounded, cut out from what is behind it. */
internal fun Canvas.part(scene: Scene, path: Path, colour: Int, round: Float = 3f, gap: Float = 4f) {
    if (gap > 0) {
        drawPath(path, scene.line(scene.ground, round + 2 * gap))
        // A track is seen through in one of the looks
        drawPath(path, scene.solid(scene.ground))
    }
    drawPath(path, scene.solid(colour))
    if (round > 0) drawPath(path, scene.line(colour, round))
}
