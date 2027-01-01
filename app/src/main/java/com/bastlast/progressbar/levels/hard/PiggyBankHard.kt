package com.bastlast.progressbar.levels

import android.graphics.Canvas

/** What only the HARDCORE version of the level has: as large as a coin but dark, with its rim, its four holes and the thread it was torn off with. */
internal fun Canvas.trouserButton(scene: Scene) {
    drawCircle(0f, 0f, 18f, scene.solid(scene.ground))
    drawCircle(0f, 0f, 14f, scene.solid(scene.track))
    drawCircle(0f, 0f, 14f, scene.line(scene.fill, 4f))
    for (x in listOf(-4.5f, 4.5f)) for (y in listOf(-4.5f, 4.5f)) drawCircle(x, y, 2.4f, scene.solid(scene.ink))
    drawPath(from(4.5f, -4.5f) { lineTo(-4.5f, 4.5f); cubicTo(-12f, 14f, -18f, 4f, -24f, 12f) }, scene.line(scene.ink, 2f))
}
