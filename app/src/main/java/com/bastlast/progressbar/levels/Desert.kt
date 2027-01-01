package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** Where [BlindSearch] is played: the bar is the horizon, and somebody, out of sight, holds a metal detector over the sand. */
internal class Desert(private val scene: Scene, private val hasMoles: Boolean) {
    private class Wave(val x: Float, val y: Float, val size: Float, val life: Float, var age: Float = 0f)

    private val waves = mutableListOf<Wave>()
    private val still = Stamp(scene, { scene.edges }, isGround = true) { desert(scene) }

    /** The middle of the plate, which glides to the finger; left alone, it goes on looking by itself. */
    private val plate = PointF(150f, 158f)
    private var lean = 1f
    private var light = 0f
    private var found = 0
    private val rubbish = PointF()
    private var since = 9f
    private var which = 0

    fun live(seconds: Float, finger: PointF?, beat: Float) {
        val goalX = finger?.x ?: (150 + sin(scene.time * 1.1f) * 60)
        val goalY = finger?.y ?: (158 - cos(scene.time * 2.2f) * 5)
        val speed = if (finger == null) 3f else 22f
        plate.set(plate.x.towards(goalX, speed, seconds), plate.y.towards(goalY, speed, seconds))
        lean = lean.towards(if (plate.x > 60) -1f else if (plate.x < -60) 1f else lean.compareTo(0f).toFloat(), 4f, seconds)
        light = max(beat, light - seconds * 5)
        since += seconds
        waves.forEach { it.age += seconds }
        waves.removeAll { it.age > it.life }
    }

    fun wave(finger: PointF, size: Float, life: Float) {
        waves += Wave(finger.x, finger.y, size, life)
    }

    fun find() {
        found++
    }

    fun rubbish(finger: PointF) {
        rubbish.set(finger.x, finger.y)
        since = 0f
        which = (which + 1) % 3
    }

    fun ground(canvas: Canvas) = canvas.run {
        still.lay(this)
        for (wave in waves) {
            val way = wave.age / wave.life
            val wide = 24 + (wave.size - 24) * way
            drawOval(wave.x - wide, wave.y - wide * 0.55f, wave.x + wide, wave.y + wide * 0.55f, scene.line(scene.ink.faded(1 - way), 6f - 3 * way))
        }
        if (since < RUBBISH_SECONDS) withTranslation(rubbish.x, rubbish.y) {
            val way = since / RUBBISH_SECONDS
            val seen = min(1f, (1 - way) * 4)
            drawOval(-34f, -13f, 34f, 15f, scene.solid(scene.ground.faded(seen)))
            withTranslation(0f, -44 * sin(min(1f, way * 1.6f) * PI.toFloat() * 0.75f)) {
                withRotation(way * 160 - 30) { drawPath(RUBBISH[which], scene.line(scene.ground.faded(seen), 7f)); drawPath(RUBBISH[which], scene.solid(scene.shade(0.6f).faded(seen))) }
            }
        }
    }

    /** What is there comes out of it as it is [dug], then leaves. */
    fun hole(canvas: Canvas, place: PointF, dug: Float, leaving: Float) = canvas.withTranslation(place.x, place.y) {
        val seen = 1 - leaving
        val wide = 16 + 38 * dug
        for ((x, y, size) in HEAPS) drawOval(x * wide - size * dug, y * wide * 0.4f - size * 0.6f * dug, x * wide + size * dug, y * wide * 0.4f + size * 0.5f * dug, scene.solid(scene.shade(0.3f).faded(seen)))
        drawOval(-wide, -wide * 0.4f, wide, wide * 0.44f, scene.solid(scene.ground.faded(seen)))
        save()
        clipRect(-90f, -200f, 90f, wide * 0.3f)
        translate(0f, 52 * (1 - dug) - 42 - leaving * 40)
        if (hasMoles) mole(seen) else if (found % 2 == (if (leaving > 0) 1 else 0)) chest(seen) else crown(seen)
        restore()
        if (leaving == 0f) drawArc(-RING, -RING, RING, RING, -90f, 360 * dug, false, scene.line(scene.ink, 6f))
    }

    private fun Canvas.chest(seen: Float) {
        drawRoundRect(-36f, -24f, 36f, 26f, 8f, 8f, scene.solid(scene.ground.faded(seen)))
        drawRoundRect(-32f, -20f, 32f, 22f, 6f, 6f, scene.solid(scene.fill.faded(seen)))
        drawLine(-32f, -3f, 32f, -3f, scene.line(scene.ground.faded(seen), 4f))
        drawRoundRect(-7f, -9f, 7f, 7f, 3f, 3f, scene.solid(scene.ink.faded(seen)))
        for (x in listOf(-20f, 20f)) drawLine(x, -18f, x, 20f, scene.line(scene.onFill.faded(seen * 0.4f), 4f))
    }

    private fun Canvas.crown(seen: Float) {
        drawPath(CROWN, scene.line(scene.ground.faded(seen), 9f))
        drawPath(CROWN, scene.solid(scene.fill.faded(seen)))
        for ((x, y) in listOf(-32f to -16f, 0f to -26f, 32f to -16f)) drawCircle(x, y, 5f, scene.solid(scene.ink.faded(seen)))
        drawLine(-24f, 14f, 24f, 14f, scene.line(scene.onFill.faded(seen * 0.5f), 4f))
    }

    /** Caught, with its helmet on. */
    private fun Canvas.mole(seen: Float) {
        drawRoundRect(-29f, -28f, 29f, 60f, 28f, 28f, scene.solid(scene.ground.faded(seen)))
        drawRoundRect(-25f, -24f, 25f, 60f, 25f, 25f, scene.solid(scene.shade(0.45f).faded(seen)))
        drawOval(-9f, 0f, 9f, 12f, scene.solid(scene.ink.faded(seen)))
        drawOval(-5f, 0f, 5f, 6f, scene.solid(scene.fill.faded(seen)))
        for (x in listOf(-11f, 11f)) drawCircle(x, -4f, 3f, scene.solid(scene.ground.faded(seen)))
        drawArc(-25f, -36f, 25f, 10f, 180f, 180f, true, scene.solid(scene.fill.faded(seen)))
        drawLine(-27f, -13f, 27f, -13f, scene.line(scene.fill.faded(seen), 5f))
        drawCircle(0f, -26f, 6f, scene.solid(scene.ink.faded(seen)))
    }

    fun detector(canvas: Canvas) = canvas.run {
        val endX = plate.x + lean * 120
        val endY = max(scene.edges.bottom + 10, plate.y + 120)
        for ((colour, width) in listOf(scene.ground to 15f, scene.shade(0.6f) to 8f)) drawLine(plate.x, plate.y - 4, endX, endY, scene.line(colour, width))
        // Its box, where a lamp beats too
        val boxX = plate.x + (endX - plate.x) * 0.42f
        val boxY = plate.y + (endY - plate.y) * 0.42f
        withTranslation(boxX, boxY) {
            box.lay(this)
            drawCircle(9f, 0f, 5.5f, scene.solid(if (light > 0.05f) scene.fill else scene.shade(0.45f)))
            drawLine(-11f, 5f, -11 + 9 * cos(-2.4f + light * 1.6f) + 4, 5 + 11 * sin(-2.4f + light * 1.6f), scene.line(scene.ground, 2.5f))
        }
        withTranslation(plate.x, plate.y) { ring.lay(this) }
    }

    private val box = Stamp(scene, 22f) {
        drawRoundRect(-21f, -15f, 21f, 15f, 7f, 7f, scene.solid(scene.ground))
        drawRoundRect(-18f, -12f, 18f, 12f, 5f, 5f, scene.solid(scene.shade(0.8f)))
    }
    private val ring = Stamp(scene, { RectF(-48f, -25f, 48f, 25f) }) {
        drawOval(-40f, -17f, 40f, 17f, scene.line(scene.ground, 15f))
        drawOval(-40f, -17f, 40f, 17f, scene.line(scene.ink, 8f))
        withScale(1f, 0.42f) { drawLine(-34f, 0f, 34f, 0f, scene.line(scene.ink, 7f)) }
    }

    private companion object {
        const val RING = 66f
        const val RUBBISH_SECONDS = 1f
        val HEAPS = listOf(Triple(-1.05f, 0.5f, 17f), Triple(1f, 0.6f, 19f), Triple(-0.5f, 1.15f, 15f), Triple(0.45f, 1.2f, 16f), Triple(-0.9f, -0.5f, 11f), Triple(0.95f, -0.4f, 12f))
        val CROWN = through(-30f, 22f, -34f, -12f, -14f, 4f, 0f, -22f, 14f, 4f, 34f, -12f, 30f, 22f)

        /** A boot, a tin and a bone. */
        val RUBBISH = listOf(
            through(-10f, -22f, 8f, -22f, 9f, 2f, 24f, 8f, 24f, 18f, -10f, 18f),
            Path().apply { addRoundRect(-12f, -18f, 12f, 18f, 4f, 4f, Path.Direction.CW); addRoundRect(-12f, -25f, 9f, -20f, 2f, 2f, Path.Direction.CW) },
            Path().apply {
                addRect(-16f, -4f, 16f, 4f, Path.Direction.CW)
                for (x in listOf(-18f, 18f)) for (y in listOf(-6f, 6f)) addCircle(x, y, 7f, Path.Direction.CW)
            }
        )
    }
}

private fun Canvas.desert(scene: Scene) {
    val edges = scene.edges
    // The sun goes down behind the bar
    drawArc(scene.reach * 0.68f - 46, -46f, scene.reach * 0.68f + 46, 46f, 180f, 180f, true, scene.solid(scene.fill))
    drawRect(edges.left, 0f, edges.right, edges.bottom, scene.solid(scene.shade(0.12f)))
    drawPath(from(edges.left, 74f) {
        cubicTo(edges.left * 0.5f, 20f, edges.left * 0.1f, 96f, edges.right * 0.3f, 62f)
        cubicTo(edges.right * 0.6f, 38f, edges.right * 0.8f, 78f, edges.right, 54f)
        lineTo(edges.right, edges.bottom)
        lineTo(edges.left, edges.bottom)
        close()
    }, scene.solid(scene.shade(0.16f)))
    drawPath(from(edges.left, 190f) {
        cubicTo(edges.left * 0.4f, 130f, edges.right * 0.2f, 220f, edges.right, 150f)
        lineTo(edges.right, edges.bottom)
        lineTo(edges.left, edges.bottom)
        close()
    }, scene.solid(scene.shade(0.2f)))
    for ((x, y) in listOf(-210f to 118f, -60f to 92f, 90f to 130f, 250f to 104f, -140f to 204f, 30f to 196f)) for (row in 0..1) drawLine(x + row * 14, y + row * 8, x + 26 + row * 14, y + row * 8, scene.line(scene.shade(0.27f), 3f))
    // A cactus, and somebody who did not find anything
    withTranslation(-scene.reach + 46, 62f) {
        for ((colour, width) in listOf(scene.ground to 27f, scene.shade(0.48f) to 20f)) {
            drawLine(0f, -2f, 0f, -96f, scene.line(colour, width))
            drawPath(through(0f, -38f, -32f, -38f, -32f, -66f, isClosed = false), scene.line(colour, width * 0.7f))
            drawPath(through(0f, -54f, 30f, -54f, 30f, -84f, isClosed = false), scene.line(colour, width * 0.7f))
        }
        for (y in listOf(-88f, -66f, -24f)) drawLine(-3f, y, -3f, y + 9, scene.line(scene.shade(0.25f), 3f))
        drawCircle(0f, -108f, 6f, scene.solid(scene.fill))
        // Its foot is in the sand
        drawOval(-26f, 2f, 26f, 18f, scene.solid(scene.shade(0.16f)))
    }
    withTranslation(-20f, 206f) {
        drawOval(-15f, -14f, 15f, 12f, scene.solid(scene.shade(0.75f)))
        drawRoundRect(-8f, 4f, 8f, 18f, 4f, 4f, scene.solid(scene.shade(0.75f)))
        for (side in -1..1 step 2) {
            drawCircle(side * 6f, -1f, 4f, scene.solid(scene.shade(0.16f)))
            drawPath(from(side * 13f, -6f) { quadTo(side * 30f, -6f, side * 30f, -22f) }, scene.line(scene.shade(0.75f), 6f))
        }
    }
}
