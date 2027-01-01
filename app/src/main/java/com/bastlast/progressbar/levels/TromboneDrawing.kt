package com.bastlast.progressbar.levels

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

// The trombone of SliderStop. Drawn the same on iPhone, in TromboneDrawing.swift.

/**
 * The trombone, whose slide is pulled out to there: blown, its bell swells with how right the note is, and quivers when it is
 * not.
 */
internal fun Crayon.trombone(slide: Float, blow: Float, right: Float, grip: Float) {
    val brass = shade(0.72f)
    val dark = shade(0.42f)
    val sour = blow * (1 - right)
    // What stays: the pipe from the mouth, the turn at the back, the bell
    for (y in floatArrayOf(142f, 170f)) { line(-232f, y, slide + 190, y, dark, 6f) }
    line(-296f, 170f, -232f, 170f, brass, 7f)
    fill(through(-312f, 159f, -294f, 166f, -294f, 174f, -312f, 181f), brass)
    arc(-232f, 110f, 32f, 90f, 180f, brass, 9f)
    line(-232f, 142f, -196f, 142f, brass, 9f)
    line(-232f, 78f, 60f, 78f, brass, 9f)
    line(-150f, 78f, -150f, 142f, dark, 5f)
    box(-238f, 73f, -226f, 83f, 3f, ink)
    at(60f, 78f, turn = sin(time * 34) * sour * 2.2f, wide = 1 + 0.06f * blow * right * abs(sin(time * 9)), high = 1 + 0.1f * blow * right) {
        fill(from(-20f, -4.5f) {
            curve(60f, -6f, 104f, -12f, 142f, -46f)
            to(142f, 46f)
            curve(104f, 12f, 60f, 6f, -20f, 4.5f)
            close()
        }, brass)
        oval(135f, -47f, 149f, 47f, ink)
        oval(138f, -42f, 147f, 42f, dark)
    }
    // What slides, and is held
    val end = slide + 225
    for (y in floatArrayOf(142f, 170f)) { line(slide, y, end, y, fill, 9f) }
    arc(end, 156f, 14f, -90f, 180f, fill, 9f)
    line(slide, 142f, slide, 170f, fill, 8f)
    disc(slide, 156f, 21 + grip * 2, ground)
    disc(slide, 156f, 18 + grip * 2, fill)
    each(3) { mark -> line(slide - 6 + mark * 6, 150f, slide - 6 + mark * 6, 162f, onFill.faded(0.6f), 2.5f) }
}

/** What comes out of the bell: wide and even waves for the right note, short and broken ones for the others. */
internal fun Crayon.soundOf(x: Float, y: Float, blow: Float, right: Float, edge: Float) {
    if (blow < 0.02f) return
    each(4) { wave ->
        val way = mod(time * 1.5f + wave * 0.25f, 1f)
        val long = 30 + right * 34
        arc(x - 40, y + sin(time * 30 + wave) * (1 - right) * 4, 54 + way * (30 + right * 70), -long / 2, long, pick(right > 0.9f, fill, ink).faded(blow * (1 - way) * (0.25f + right * 0.75f)), 3 + right * 3)
    }
    // A note rises from it, upright when it is right
    each(3) { note ->
        val way = mod(time * 0.55f + note / 3, 1f)
        val seen = blow * sin(way * PI.toFloat())
        val size = 0.6f + right * 0.6f
        at(x + 24 + (edge - x - 40) * way, y - 4 - way * 16 + sin(way * 9 + note) * 6, turn = sin(time * 9 + note) * (1 - right) * 50 + 8, wide = size, high = size) {
            oval(-9f, -6f, 7f, 6f, ink.faded(seen))
            line(6f, 0f, 6f, -32f, ink.faded(seen), 3.5f)
            line(6f, -32f, 17f, -24f, ink.faded(seen), 4f)
        }
    }
}
