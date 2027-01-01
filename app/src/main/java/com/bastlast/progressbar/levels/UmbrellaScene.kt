package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.levels.Umbrella.Companion.DEEP
import com.bastlast.progressbar.levels.Umbrella.Companion.FULL_BOWL
import com.bastlast.progressbar.levels.Umbrella.Companion.GROUND
import com.bastlast.progressbar.levels.Umbrella.Companion.HALF
import com.bastlast.progressbar.levels.Umbrella.Companion.HAND
import com.bastlast.progressbar.levels.Umbrella.Companion.LINE
import com.bastlast.progressbar.levels.Umbrella.Companion.LONG
import com.bastlast.progressbar.levels.Umbrella.Companion.THICK
import com.bastlast.progressbar.levels.Umbrella.Companion.WIDE
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** All that is seen of the level of the umbrella. */
internal fun Canvas.umbrellaScene(level: Umbrella) {
    val scene = level.scene
    val rain = scene.line(scene.fill.faded(0.75f), 3f)
    for (drop in level.drops) {
        if (drop.along == null) drawLine(drop.x + level.wind * level.blow * 3, drop.y - 15, drop.x, drop.y - 2, rain)
    }
    ground(level)
    if (level.isHard) pennant(level)
    holder(level)
    bar(level)
    withTranslation(0f, HAND - level.stretch * 12) { withRotation(level.lean) { umbrella(level) } }
    hands(level)
    for (drop in level.drops) if (drop.along != null) drawCircle(drop.x, drop.y - 4, 3f, scene.solid(scene.fill))
    for (speck in level.specks) drawCircle(speck.x, speck.y, speck.size, scene.solid(scene.fill))
}

/** Wet on both sides, and dry between. */
private fun Canvas.ground(level: Umbrella) {
    val scene = level.scene
    drawLine(scene.edges.left - 9, GROUND + 3, scene.edges.right + 9, GROUND + 3, scene.line(scene.shade(0.3f), 5f))
    for (side in listOf(-1, 1)) {
        val wave = sin(scene.time * 2 + side) * 5
        drawOval(side * 262f - 52 - wave, GROUND - 1, side * 262f + 52 + wave, GROUND + 9, scene.solid(scene.fill.faded(0.55f)))
    }
}

/** It hangs, then tells of the wind before it is there. */
private fun Canvas.pennant(level: Umbrella) = withTranslation(level.scene.reach - 34, GROUND) {
    val scene = level.scene
    drawLine(0f, 0f, 0f, -150f, scene.line(scene.shade(0.45f), 5f))
    drawCircle(0f, -152f, 5f, scene.solid(scene.shade(0.6f)))
    // It points where the wind goes
    val out = level.pennant
    val flap = sin(scene.time * 17) * 7 * out
    val way = -level.wind
    val tipX = way * (10 + 52 * out)
    val tipY = -128 + 44 * (1 - out) + flap
    part(scene, from(0f, -146f) {
        quadTo(way * 20f * out, -142 - flap * 0.6f, tipX, tipY)
        quadTo(way * 16f * out, -118 + flap * 0.5f, 0f, -114f)
        close()
    }, if (out > 0.5f) scene.fill else scene.shade(0.6f))
}

private fun Canvas.bar(level: Umbrella) {
    val scene = level.scene
    val outline = Path().apply { addRoundRect(-HALF, LINE - THICK / 2, HALF, LINE + THICK / 2, THICK / 2, THICK / 2, Path.Direction.CW) }
    drawPath(outline, scene.line(scene.ground, 9f))
    drawPath(outline, scene.solid(scene.ground))
    drawPath(outline, scene.solid(scene.track))
    val edge = -HALF + 2 * HALF * min(1f, level.water / Level.FULL)
    if (level.water > 0) withClip(outline) {
        // The water is never quite still
        drawPath(from(-HALF, LINE + THICK) {
            lineTo(-HALF, LINE - THICK)
            lineTo(edge, LINE - THICK)
            quadTo(edge + 5 * sin(scene.time * 7), LINE, edge, LINE + THICK)
            close()
        }, scene.solid(scene.fill))
    }
    if (level.brimming > 0) for (side in listOf(-1, 1)) {
        val fall = min(1f, level.brimming * 6)
        drawPath(from(side * (HALF - 14), LINE - THICK / 2) { quadTo(side * (HALF + 20), LINE - 26, side * (HALF + 20), LINE - 20 + 36 * fall) }, scene.line(scene.fill, 11f))
    }
}

/** The handle, the cloth in four panels, and the water in it once it is a bowl; the hand is at the origin. */
private fun Canvas.umbrella(level: Umbrella) {
    val scene = level.scene
    val metal = scene.shade(0.75f)
    drawPath(from(0f, -LONG - 16) {
        lineTo(0f, 24f)
        cubicTo(0f, 42f, 24f, 42f, 24f, 26f)
    }, scene.line(scene.ground, 13f))
    drawPath(from(0f, -LONG - 16) {
        lineTo(0f, 24f)
        cubicTo(0f, 42f, 24f, 42f, 24f, 26f)
    }, scene.line(metal, 5f))
    val stream = level.running
    if (stream > 0.05f) {
        val wide = min(9f, 3 + stream * 2.4f)
        drawPath(from(0f, -LONG) {
            for (y in 0..12) lineTo(sin(y * 1.3f - scene.time * 22) * 1.8f, -LONG + y * (LONG + LINE - HAND - 10) / 12)
        }, scene.line(scene.fill, wide))
    }
    val rim = level.cloth(-1f) to level.cloth(1f)
    val cloth = Path().apply {
        moveTo(-WIDE, rim.first)
        for (step in 1..STEPS) (step * 2f / STEPS - 1).let { lineTo(it * WIDE, level.cloth(it)) }
        for (panel in PANELS downTo 1) {
            // Its edge curves up between the ribs, or down once it is turned over
            val to = (panel - 1) * 2f / PANELS - 1
            val middle = to + 1f / PANELS
            quadTo(middle * WIDE, edge(rim, middle) - (edge(rim, middle) - level.cloth(middle)) * 0.35f, to * WIDE, edge(rim, to))
        }
        close()
    }
    drawPath(cloth, scene.line(scene.ground, 14f))
    drawPath(cloth, scene.solid(scene.shade(0.4f)))
    withClip(cloth) {
        for (panel in 0 until PANELS step 2) {
            val (left, right) = (panel * 2f / PANELS - 1) to ((panel + 1) * 2f / PANELS - 1)
            drawPath(panel(level, rim, left, right), scene.solid(scene.shade(0.58f)))
        }
        water(level)
    }
    drawPath(cloth, scene.line(scene.ink, 4.5f))
    drawLine(0f, level.cloth(0f) - 3, 0f, level.cloth(0f) - 15, scene.line(scene.ink, 5f))
}

private const val STEPS = 24
private const val PANELS = 4

private fun edge(rim: Pair<Float, Float>, along: Float) = rim.first + (rim.second - rim.first) * (along + 1) / 2

/** From the top of the cloth, where all the ribs meet, to its edge. */
private fun panel(level: Umbrella, rim: Pair<Float, Float>, left: Float, right: Float) = from(0f, level.cloth(0f)) {
    quadTo(left * WIDE * 0.7f, level.cloth(0f), left * WIDE, edge(rim, left))
    lineTo(right * WIDE, edge(rim, right))
    quadTo(right * WIDE * 0.7f, level.cloth(0f), 0f, level.cloth(0f))
    close()
}

private fun Canvas.water(level: Umbrella) {
    if (level.bowl < 0.1f || !level.isBowl) return
    val scene = level.scene
    val high = DEEP * 0.94f * min(1f, sqrt(level.bowl / FULL_BOWL))
    val top = level.cloth(0f) - high
    withRotation(-level.lean, 0f, top) {
        drawPath(from(-WIDE * 1.4f, top) {
            for (step in 0..STEPS) (step * 2.8f / STEPS - 1.4f).let { lineTo(it * WIDE, top + sin(it * 9 + scene.time * 5) * 2.2f) }
            lineTo(WIDE * 1.4f, top + 200)
            lineTo(-WIDE * 1.4f, top + 200)
            close()
        }, scene.solid(scene.fill))
    }
}

/** Small, in a raincoat, and in no mood for this. */
private fun Canvas.holder(level: Umbrella) = withTranslation(HOLDER, LINE - THICK / 2 - level.stretch * 12) {
    val scene = level.scene
    scale(SIZE, SIZE)
    withRotation(level.lean * 0.35f + level.wind * level.blow * 4 + sin(scene.time * 2) * 0.8f) {
        // On tiptoe, when the umbrella goes up
        for (side in listOf(-1, 1)) drawLine(side * 9f, -8f, side * 9f, 6 + level.stretch * 8, scene.line(scene.shade(0.6f), 10f))
        part(scene, through(-13f, -48f, 13f, -48f, 22f, -2f, -22f, -2f), scene.fill, 7f)
        for (button in 0..1) drawCircle(1f, -34f + button * 15, 2.6f, scene.solid(scene.ground))
        drawCircle(0f, -66f, 25f, scene.solid(scene.ground))
        drawCircle(0f, -66f, 21f, scene.solid(scene.ink))
        face(level)
        // A hat against the rain, which droops when it is wet
        val droop = level.soaked * 7
        part(scene, from(-27f, -72 + droop) {
            quadTo(-20f, -76f, -17f, -80f)
            cubicTo(-15f, -102f, 15f, -102f, 17f, -80f)
            quadTo(20f, -76f, 27f, -72 + droop)
            quadTo(0f, -82f, -27f, -72 + droop)
            close()
        }, scene.fill, 3f, 3f)
        if (level.soaked > 0.25f) for (side in listOf(-1, 1)) {
            val gone = (scene.time * 1.7f + side * 0.25f) % 1
            drawCircle(side * 27f, -68 + droop + gone * 40, 2.8f * (1 - gone), scene.solid(scene.fill))
        }
    }
}

private fun Canvas.face(level: Umbrella) {
    val scene = level.scene
    val target = level.finger
    val isShocked = level.brimming > 0
    // At the finger that pulls, at the wind to come, or at you
    val lookX = if (target != null) ((target.x - HOLDER) / 90).coerceIn(-1f, 1f) else if (level.pennant > 0.3f) level.wind else 0.25f
    val lookY = if (target != null) ((target.y - 100) / 90).coerceIn(-1f, 1f) else if (level.isBowl) -1f else 0f
    val blink = scene.time % 3.7f < 0.12f && !isShocked
    for (side in listOf(-1, 1)) {
        val x = side * 7.5f + lookX * 2.5f
        val y = -64 + lookY * 2
        if (blink) drawLine(x - 3, y, x + 3, y, scene.line(scene.ground, 2.6f))
        else drawCircle(x, y, if (isShocked) 4.4f else 3.2f, scene.solid(scene.ground))
        // Its brows say it all
        val anger = if (isShocked) -3f else 3.2f
        if (!isShocked) drawLine(x - side * 5, y - 4 + anger * 0.6f, x + side * 5.5f, y - 7.5f, scene.line(scene.ground, 2.8f))
    }
    if (isShocked) drawOval(-3.5f + lookX * 2, -56f, 3.5f + lookX * 2, -48f, scene.solid(scene.ground))
    else drawPath(from(-5 + lookX * 2, -51f) { quadTo(lookX * 2, -56f - 2 * level.soaked, 5 + lookX * 2, -51f) }, scene.line(scene.ground, 2.8f))
}

private const val HOLDER = -43f
private const val SIZE = 1.28f

/** Both on the handle. */
private fun Canvas.hands(level: Umbrella) {
    val scene = level.scene
    val lift = level.stretch * 12
    for (hand in 0..1) {
        val (x, y) = level.onStage(0f, -2f + hand * 13)
        drawPath(from(HOLDER + 13, LINE - THICK / 2 - 52 + hand * 9 - lift) { quadTo((HOLDER + x) / 2 + 6, y + 8 - lift, x - 3, y - lift) }, scene.line(scene.ground, 17f))
        drawPath(from(HOLDER + 13, LINE - THICK / 2 - 52 + hand * 9 - lift) { quadTo((HOLDER + x) / 2 + 6, y + 8 - lift, x - 3, y - lift) }, scene.line(scene.fill, 10f))
        drawCircle(x, y - lift, 7f, scene.solid(scene.ink))
    }
}
