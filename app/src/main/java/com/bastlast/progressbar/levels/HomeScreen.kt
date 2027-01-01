package com.bastlast.progressbar.levels

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Path
import android.graphics.RectF
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** The home screen of a phone, where [AppShortcut] is played: nothing is alive on it but the icon of the game, in the middle. */
internal class HomeScreen(private val scene: Scene, private val icon: Bitmap, private val isHard: Boolean) {
    private val still = Stamp(scene, { scene.edges }, isGround = true) { home(scene) }
    private val hand = Stamp(scene, { RectF(-26f, -26f, 40f, 250f) }) { hand(scene) }
    private val round = Path().apply { addCircle(0f, 0f, SIZE / 2, Path.Direction.CW) }

    /** The icon is [gone] down from 0 to 1, or [pressed]; the bar is [full] from 0 to 1, as the battery is. */
    fun draw(canvas: Canvas, gone: Float, isPressed: Boolean, full: Float) = canvas.run {
        still.lay(this)
        battery(full)
        val way = scene.time % CYCLE_SECONDS
        val isShown = gone == 0f && !isPressed
        // A finger comes down, stays there, and goes up again
        val up = when {
            way < 0.3f -> 1 - way / 0.3f
            way < CYCLE_SECONDS - 0.7f -> 0f
            else -> ((way - CYCLE_SECONDS + 0.7f) / 0.3f).coerceAtMost(1f)
        }
        withTranslation(0f, MIDDLE + gone * (scene.edges.bottom - MIDDLE + 40)) {
            val held = if (isShown && way > 0.3f) (1 - up) else 0f
            val size = (if (isPressed) 0.92f else 1 - 0.05f * held) * (1 - 0.75f * gone)
            withRotation(sin(scene.time * 30) * 1.4f * held) {
                scale(size, size)
                // Round whatever the home screen makes of it, with an edge: it is as black as most grounds of the game
                withClip(round) { drawBitmap(icon, null, RectF(-SIZE / 2, -SIZE / 2, SIZE / 2, SIZE / 2), scene.solid(scene.ink)) }
                drawCircle(0f, 0f, SIZE / 2, scene.line(scene.shade(0.55f), 4f))
                badge()
            }
        }
        if (isShown) {
            bubble(((way - 1.25f) * 6).coerceIn(0f, 1f) * (1 - up))
            if (up == 0f) rings(way)
            withTranslation(TIP_X + up * 24, TIP_Y + up * 18) { withRotation(-32f) { hand.lay(this) } }
        }
    }

    /** Something is waiting there. */
    private fun Canvas.badge() {
        drawCircle(40f, -42f, 17f, scene.solid(scene.ground))
        drawCircle(40f, -42f, 14f, scene.solid(scene.fill))
        drawPath(ONE, scene.line(scene.onFill, 4f))
    }

    private fun Canvas.rings(way: Float) {
        for (ring in 0..2) {
            val age = way - 0.3f - ring * 0.5f
            if (age in 0f..1f) {
                drawCircle(TIP_X, TIP_Y, 14 + age * 66, scene.line(scene.ground.faded(1 - age), 11f))
                drawCircle(TIP_X, TIP_Y, 14 + age * 66, scene.line(scene.ink.faded(1 - age), 5f))
            }
        }
    }

    /** What a long press is for: too small to be read, and gone with the finger. */
    private fun Canvas.bubble(open: Float) {
        if (open == 0f) return
        withTranslation(-62f, MIDDLE - 10) {
            withScale(0.3f + 0.7f * open, 0.3f + 0.7f * open) {
                val all = Path().apply {
                    addRoundRect(-170f, -46f, -12f, 46f, 14f, 14f, Path.Direction.CW)
                    addPath(through(-16f, -12f, 0f, 0f, -16f, 12f))
                }
                drawPath(all, scene.line(scene.ground, 8f))
                drawPath(all, scene.solid(scene.ink))
                for (row in 0..2) {
                    val isOurs = isHard || row == 0
                    val y = -28f + row * 28
                    drawCircle(-152f, y, 7f, scene.solid(if (!isOurs) scene.shade(0.45f) else if (isHard || scene.fill == scene.ink) scene.ground else scene.fill))
                    if (isHard) {
                        // Three of them, which are to be told apart
                        drawText("? × ?", -92f, y + 8, scene.lettering(scene.ground, 21f))
                    } else {
                        drawLine(-132f, y, if (isOurs) -44f else -66f - row * 12, y, scene.line(if (isOurs) scene.ground else scene.shade(0.6f), 7f))
                    }
                    if (row > 0) drawLine(-158f, y - 14, -24f, y - 14, scene.line(scene.shade(0.75f), 1.5f))
                }
            }
        }
    }

    private fun Canvas.battery(full: Float) = withTranslation(scene.reach - 24, scene.edges.top + 26) {
        val edge = scene.line(scene.shade(0.55f), 3f)
        drawRoundRect(-17f, -8f, 15f, 8f, 4f, 4f, edge)
        drawLine(19f, -3f, 19f, 3f, edge)
        if (full > 0 || scene.time % 1.6f < 0.8f) drawRoundRect(-13.5f, -4.5f, -13.5f + 4 + 21 * full, 4.5f, 1.5f, 1.5f, scene.solid(if (full > 0) scene.fill else scene.shade(0.55f)))
        for (arc in 1..3) drawArc(-44f - arc * 5.5f, 7f - arc * 5.5f, -44f + arc * 5.5f, 7f + arc * 5.5f, 225f, 90f, false, scene.line(scene.shade(0.55f), 3f))
    }

    internal companion object {
        const val MIDDLE = 96f
        const val SIZE = 112f
        private const val TIP_X = 24f
        private const val TIP_Y = 126f
        private const val CYCLE_SECONDS = 3.2f
        private val ONE = through(36.5f, -46f, 41f, -49f, 41f, -35f, isClosed = false)
    }
}

private fun Canvas.hand(scene: Scene) {
    for (gap in listOf(true, false)) {
        val colour = if (gap) scene.ground else scene.ink
        fun Path.show() = if (gap) drawPath(this, scene.line(colour, 9f)) else drawPath(this, scene.solid(colour))
        Path().apply { addRoundRect(-19f, -19f, 19f, 200f, 19f, 19f, Path.Direction.CW) }.show()
    }
    drawRoundRect(-10f, -13f, 10f, 11f, 10f, 10f, scene.solid(scene.shade(0.7f)))
    for (y in listOf(52f, 60f)) drawLine(-9f, y, 9f, y, scene.line(scene.shade(0.6f), 3f))
    // Its sleeve
    drawRoundRect(-27f, 112f, 27f, 250f, 6f, 6f, scene.solid(scene.ground))
    drawRoundRect(-24f, 116f, 24f, 250f, 5f, 5f, scene.solid(scene.fill))
}

private fun Canvas.home(scene: Scene) {
    val edges = scene.edges
    // The picture behind the icons: hills, and the sun going down
    drawCircle(-scene.reach * 0.55f, 150f, 74f, scene.solid(scene.shade(0.09f)))
    drawPath(from(edges.left, 170f) {
        cubicTo(edges.left * 0.5f, 90f, edges.left * 0.2f, 190f, 40f, 160f)
        cubicTo(edges.right * 0.4f, 110f, edges.right * 0.7f, 140f, edges.right, 120f)
        lineTo(edges.right, edges.bottom)
        lineTo(edges.left, edges.bottom)
        close()
    }, scene.solid(scene.shade(0.06f)))
    for ((index, x) in listOf(-300f, -215f, -130f, 130f, 215f, 300f).withIndex()) for (row in 0..1) withTranslation(x, 54f + row * 88) {
        drawRoundRect(-29f, -29f, 29f, 29f, 15f, 15f, scene.solid(scene.shade(0.17f)))
        glyph(scene, (index * 5 + row * 3) % 6)
    }
    for (dot in -1..1) drawCircle(dot * 16f, 212f, 4f, scene.solid(scene.shade(if (dot == 0) 0.7f else 0.25f)))
}

/** What the other icons are of: a camera, a letter, the sun, a tune, the time, a word. */
private fun Canvas.glyph(scene: Scene, which: Int) {
    val grey = scene.shade(0.45f)
    val line = scene.line(grey, 4f)
    when (which) {
        0 -> {
            drawRoundRect(-16f, -9f, 16f, 13f, 5f, 5f, line)
            drawCircle(0f, 2f, 5.5f, line)
            drawLine(-5f, -13f, 5f, -13f, line)
        }
        1 -> {
            drawRoundRect(-16f, -11f, 16f, 11f, 4f, 4f, line)
            drawPath(through(-13f, -8f, 0f, 3f, 13f, -8f, isClosed = false), line)
        }
        2 -> {
            for (ray in 0..7) (ray * PI.toFloat() / 4).let { drawLine(cos(it) * 12, sin(it) * 12, cos(it) * 17, sin(it) * 17, line) }
            drawCircle(0f, 0f, 7f, scene.solid(grey))
        }
        3 -> {
            drawPath(through(-7f, 10f, -7f, -11f, 11f, -14f, 11f, 7f, isClosed = false), line)
            drawCircle(-11f, 11f, 5f, scene.solid(grey))
            drawCircle(7f, 8f, 5f, scene.solid(grey))
        }
        4 -> {
            drawCircle(0f, 0f, 15f, line)
            drawPath(through(0f, -8f, 0f, 1f, 6f, 5f, isClosed = false), line)
        }
        else -> {
            drawRoundRect(-16f, -13f, 16f, 8f, 8f, 8f, line)
            drawPath(through(-8f, 9f, -10f, 17f, 0f, 9f, isClosed = false), line)
        }
    }
}
