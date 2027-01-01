package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.Path
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** The lift of [ExactSum], its landing, and everybody in it. The origin of each of them is between its feet. */
internal class LiftDrawing(private val level: ExactSum) {
    private val scene get() = level.scene
    private val floor get() = level.floor
    private val left get() = level.doorLeft
    private val right get() = level.doorRight
    private val path = Path()
    private val dashes = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 3f
        pathEffect = DashPathEffect(floatArrayOf(6f, 5f), 0f)
    }

    private val top get() = floor - TALL

    fun paint(canvas: Canvas) = canvas.run {
        landing()
        val rise = rise()
        val shaken = if (level.alarm >= 0 && !level.isCalm) sin(level.alarm * 70) * 3 else 0f
        withTranslation(shaken, level.sink - rise) {
            cabin()
            level.riders.forEach { if (it.isAboard) rider(it) }
            doors()
        }
        level.riders.forEach { if (!it.isAboard) rider(it) }
        gap()
    }

    /** Away once the doors are shut, faster and faster. */
    private fun rise(): Float {
        val gone = max(0f, level.leaving - ExactSum.DOORS_SECONDS - 0.1f)
        return if (level.isCalm) 0f else 820 * gone * gone
    }

    private fun Canvas.landing() {
        val (edge, low) = scene.edges.right + 4 to scene.edges.bottom + 4
        // The shaft, behind the lift, from the bar that it hangs from
        drawRect(left - 8, scene.dp(8), right + 8, low, scene.solid(scene.shade(0.07f)))
        drawRect(-edge, floor, left - 8, low, scene.solid(scene.shade(0.2f)))
        drawRect(right + 8, floor, edge, low, scene.solid(scene.shade(0.2f)))
        for (tile in 0..7) (-edge + tile * 66).let { if (it < left - 12) drawLine(it, floor + 2, it - 14, low, scene.line(scene.ground.faded(0.5f), 2f)) }
        // The button that nobody needs to press
        val x = left - 24
        drawRoundRect(x - 9, floor - 92, x + 9, floor - 58, 6f, 6f, scene.solid(scene.shade(0.22f)))
        drawPath(through(x - 5, floor - 72, x, floor - 79, x + 5, floor - 72), scene.solid(if (level.leaving >= 0) scene.fill else scene.shade(0.6f)))
    }

    private fun Canvas.cabin() {
        for (side in listOf(left + 60, right - 60)) drawLine(side, scene.dp(8) + 2 - level.sink, side, top, scene.line(scene.shade(0.4f), 4f))
        drawRoundRect(left, top, right, floor + 7, 8f, 8f, scene.solid(scene.shade(0.3f)))
        drawRect(left + 7, top + HEAD, right - 7, floor, scene.solid(scene.shade(0.12f)))
        // The rail at the back
        drawLine(left + 16, floor - 52, right - 16, floor - 52, scene.line(scene.shade(0.22f), 5f))
    }

    /** Over those who are in: they shut on exactly 100, and only mean to otherwise. */
    private fun Canvas.doors() {
        val (from, to) = left + 7 to right - 7
        val half = (to - from) / 2
        val shut = when {
            level.leaving >= 0 -> min(1f, level.leaving / ExactSum.DOORS_SECONDS)
            level.alarm >= 0 -> 0.1f + if (level.isCalm) 0f else 0.06f * sin(level.alarm * 40)
            else -> 0.05f + 0.17f * sin(level.poked * PI.toFloat())
        }
        for (side in 0..1) {
            val (x, x2) = if (side == 0) from to from + half * shut else to - half * shut to to
            drawRect(x, top + HEAD, x2, floor, scene.solid(scene.shade(0.45f)))
            val edge = if (side == 0) x2 else x
            drawLine(edge, top + HEAD + 2, edge, floor - 2, scene.line(scene.shade(0.62f), 3f))
        }
        // What it has to weigh, and the lamps
        drawRoundRect(left, top, right, top + HEAD, 8f, 8f, scene.solid(scene.shade(0.3f)))
        val isLit = level.alarm >= 0 && level.alarm % 0.26f < 0.15f || level.leaving >= 0
        val middle = (left + right) / 2
        drawRoundRect(middle - 31, top + 2, middle + 31, top + HEAD - 2, 5f, 5f, scene.solid(if (isLit) scene.fill else scene.ground))
        drawText("100", middle, top + HEAD - 6.5f, scene.lettering(if (isLit) scene.onFill else scene.ink, 20f))
        if (level.isHard) for (lamp in 0 until ExactSum.LAMPS) {
            val isOn = level.waited < ExactSum.COUNTDOWN * (ExactSum.LAMPS - lamp) / ExactSum.LAMPS
            val x = middle + (if (lamp < 2) -1 else 1) * (if (lamp == 0 || lamp == 3) 78 else 54)
            drawCircle(x, top + HEAD / 2, 7f, scene.solid(if (isOn) scene.fill else scene.ground))
            drawCircle(x, top + HEAD / 2, 7f, scene.line(scene.shade(0.55f), 2f))
        } else if (isLit) for (side in listOf(-54f, 54f)) drawCircle(middle + side, top + HEAD / 2, 6f, scene.solid(scene.fill))
    }

    /** What is missing on the bar, once the right ones are in. */
    private fun Canvas.gap() {
        if (level.hoping < 0.4f) return
        val from = -scene.reach + 2 * scene.reach * level.load / Level.FULL
        val half = scene.dp(8)
        dashes.color = scene.fill.faded(if (level.isCalm) 0.9f else 0.55f + 0.45f * sin(level.hoping * 5))
        drawRoundRect(from + 2, -half + 1.5f, scene.reach - 1.5f, half - 1.5f, half, half, dashes)
    }

    // Who takes it

    private fun Canvas.rider(one: Rider) {
        val isWalking = one.way > 0 && one.way < 1 && !one.isThrown
        val gait = if (isWalking && !level.isCalm) level.scene.time * if (one.kind == Kind.PENGUIN) 24 else 17 else 0f
        val step = if (isWalking && !level.isCalm) sin(gait) else 0f
        // It breathes, each at its own pace
        val breath = if (level.isCalm) 0f else sin(scene.time * 2.2f + one.kind.ordinal * 1.7f) * 0.012f
        val flat = if (level.isCalm) 0f else one.squash * 0.2f
        withTranslation(one.x, one.y - abs(step) * 4) {
            if (one.isThrown && !level.isCalm) rotate((1 - one.way) * -360 * if (one.kind == Kind.GIRAFFE) 0 else 1, 0f, -40f)
            rotate(step * if (one.kind == Kind.PENGUIN) 9 else 3)
            val (lookX, lookY) = look(one)
            save()
            scale(1 + flat - breath, 1 - flat + breath)
            when (one.kind) {
                Kind.HIPPO -> hippo(one, step, lookX, lookY)
                Kind.GIRAFFE -> giraffe(one, step, lookX, lookY)
                Kind.TURTLE -> turtle(one, step, lookX, lookY)
                Kind.PENGUIN -> penguin(one, step, lookX, lookY)
                Kind.NUMBER -> number(one, step, lookX, lookY)
            }
            restore()
            if (one.sorry > 0) sweat(one)
        }
    }

    /** At the lift, or at whoever moves; up at the number, by those who only wait for it; down, by the sorry ones. */
    private fun look(one: Rider): Pair<Float, Float> {
        if (one.sorry > 0) return 0f to 2.6f
        val someone = level.riders.firstOrNull { it.way > 0 && it.way < 1 && it != one }
        val (x, y) = when {
            level.hoping > 0.5f && one.isAboard -> scene.numberX to -80f
            level.hoping > 0.5f && one.kind == Kind.NUMBER -> level.doorRight - 90 to floor
            someone != null -> someone.x to someone.y - 50
            one.isAboard -> one.x - 60 to one.y - 50
            else -> left + 60 to floor - 60
        }
        val (awayX, awayY) = x - one.x to y - (one.y - 90)
        val far = hypot(awayX, awayY).coerceAtLeast(1f)
        return awayX / far * 2.6f to awayY / far * 2.6f
    }

    private fun Canvas.eye(x: Float, y: Float, lookX: Float, lookY: Float, size: Float = 6.5f) {
        drawCircle(x, y, size + 1.5f, scene.solid(scene.ground))
        drawCircle(x, y, size, scene.solid(scene.ink))
        drawCircle(x + lookX * size / 6.5f, y + lookY * size / 6.5f, size * 0.46f, scene.solid(scene.ground))
    }

    private fun Canvas.weight(one: Rider, x: Float, y: Float, size: Float, colour: Int) = drawText(one.weight.toString(), x, y, scene.lettering(colour, size))

    private fun Canvas.leg(x: Float, from: Float, step: Float, colour: Int, width: Float) = drawLine(x, from, x + step * 5, -width / 2, scene.line(colour, width))

    private fun Canvas.hippo(one: Rider, step: Float, lookX: Float, lookY: Float) {
        val body = scene.shade(0.36f)
        for (side in SIDES) leg(side * 24, -16f, step * side, body, 22f)
        // It holds its breath to make room
        val thin = if (level.hoping > 0.5f && one.isAboard) 4f else 0f
        drawRoundRect(-46f + thin, -78f, 46f - thin, -8f, 32f, 32f, scene.solid(body))
        weight(one, 0f, -17f, 30f, scene.ink)
        for (side in SIDES) {
            drawCircle(side * 27, -99f, 6.5f, scene.solid(body))
            drawCircle(side * 15, -95f, 12f, scene.solid(body))
        }
        drawRoundRect(-30f, -98f, 30f, -66f, 16f, 16f, scene.solid(body))
        for (side in SIDES) eye(side * 14, -97f, lookX, lookY)
        drawRoundRect(-36f, -84f, 36f, -50f, 17f, 17f, scene.line(scene.ground, 4f))
        drawRoundRect(-36f, -84f, 36f, -50f, 17f, 17f, scene.solid(scene.shade(0.55f)))
        for (side in SIDES) drawOval(side * 13 - 3.5f, -77f, side * 13 + 3.5f, -72f, scene.solid(scene.ground))
        drawArc(-12f, -72f, 12f, -56f, 30f, 120f, false, scene.line(scene.ground, 2.5f))
    }

    private fun Canvas.giraffe(one: Rider, step: Float, lookX: Float, lookY: Float) {
        for ((index, x) in floatArrayOf(-18f, -8f, 9f, 19f).withIndex()) leg(x, -42f, if (index % 2 == 0) step else -step, scene.fill, 6.5f)
        drawLine(-25f, -66f, -31f, -50f + step * 2, scene.line(scene.fill, 3.5f))
        drawRoundRect(-28f, -74f, 28f, -36f, 15f, 15f, scene.solid(scene.fill))
        // Its neck, longer when it looks up
        val stretch = if (level.hoping > 0.5f && one.isAboard) 6f else 0f
        drawPath(through(6f, -64f, 15f, -122f - stretch, 27f, -122f - stretch, 28f, -58f), scene.solid(scene.fill))
        for ((x, y) in SPOTS) drawCircle(x, y, 3.6f, scene.solid(scene.onFill.faded(0.35f)))
        withTranslation(20f, -124f - stretch) {
            for (horn in floatArrayOf(-3f, 5f)) {
                drawLine(horn, -6f, horn, -14f, scene.line(scene.fill, 3f))
                drawCircle(horn, -15f, 3f, scene.solid(scene.ink))
            }
            drawOval(-18f, -9f, -4f, -2f, scene.solid(scene.fill))
            drawRoundRect(-8f, -9f, 24f, 8f, 8.5f, 8.5f, scene.solid(scene.fill))
            eye(4f, -4f, lookX, lookY, 5f)
            drawCircle(19f, -2f, 1.5f, scene.solid(scene.onFill))
        }
        weight(one, -1f, -46f, 24f, scene.onFill)
    }

    private fun Canvas.penguin(one: Rider, step: Float, lookX: Float, lookY: Float) {
        for (side in SIDES) drawOval(side * 10 - 9, -6 - max(0f, step * side) * 6, side * 10 + 9, 1 - max(0f, step * side) * 6, scene.solid(scene.fill))
        val coat = scene.shade(0.4f)
        val wave = if (level.leaving >= 0 && one.way == 0f && !level.isCalm) sin(scene.time * 16) * 0.5f + 1.2f else abs(step) * 0.4f
        for (side in SIDES) withRotation(-side * (12 + wave * 50), side * 18, -40f) { drawLine(side * 20, -38f, side * 20, -20f, scene.line(coat, 8f)) }
        drawRoundRect(-22f, -70f, 22f, -3f, 22f, 22f, scene.solid(coat))
        drawRoundRect(-17f, -46f, 17f, -5f, 16f, 16f, scene.solid(scene.ink))
        for (side in SIDES) eye(side * 8, -56f, lookX, lookY, 5.5f)
        drawPath(through(-5f, -50f, 5f, -50f, 0f, -43f), scene.solid(scene.fill))
        weight(one, 0f, -16f, 20f, scene.ground)
    }

    private fun Canvas.turtle(one: Rider, step: Float, lookX: Float, lookY: Float) {
        val skin = scene.shade(0.66f)
        for (side in SIDES) leg(side * 22 - 4, -12f, step * side, skin, 12f)
        drawLine(-38f, -12f, -44f, -8f, scene.line(skin, 5f))
        drawLine(28f, -16f, 37f, -28f, scene.line(skin, 11f))
        drawCircle(36f, -32f, 9.5f, scene.solid(skin))
        eye(38f, -35f, lookX, lookY, 4.5f)
        path.rewind()
        path.moveTo(-38f, -12f)
        path.cubicTo(-36f, -66f, 24f, -66f, 28f, -12f)
        path.close()
        drawPath(path, scene.line(scene.ground, 6f))
        drawPath(path, scene.solid(scene.fill))
        drawLine(-38f, -12f, 28f, -12f, scene.line(scene.onFill.faded(0.3f), 3f))
        weight(one, -5f, -21f, 23f, scene.onFill)
    }

    private val writing by lazy { scene.lettering(scene.ink) }

    /** The number of the level. In its place it is only a number, but for a look down now and then, when it is waited for. */
    private fun Canvas.number(one: Rider, step: Float, lookX: Float, lookY: Float) {
        val digit = scene.digit(0)
        val out = if (one.way > 0 || one.sorry > 0) 1f else peek()
        val walks = one.way > 0
        if (walks) for (side in SIDES) {
            leg(side * 13, -18f, step * side, scene.ink, 6f)
            drawLine(side * 13 + step * side * 5, -3f, side * 13 + step * side * 5 + 6, -3f, scene.line(scene.fill, 6f))
        }
        val small = 1 - 0.12f * min(1f, one.way * 4)
        withTranslation(0f, if (walks) -12f else 2f) {
            scale(small, small)
            if (out > 0) for (side in SIDES) eye(side * 11, -digit.height() + 5 - 9 * out, lookX, lookY, 9f)
            drawText(level.riders.last().weight.toString(), 0f, scene.baseline - digit.bottom, writing)
        }
    }

    private fun peek(): Float {
        val since = (level.hoping - 2.5f).takeIf { it > 0 } ?: return 0f
        return if (level.isCalm) 1f else min(1f, max(0f, sin(since % 5 / 5 * 2 * PI.toFloat()) * 3))
    }

    private fun Canvas.sweat(one: Rider) {
        val fallen = (1 - one.sorry) * 2.2f % 1
        val (x, y) = when (one.kind) {
            Kind.HIPPO -> 42f to -104f
            Kind.GIRAFFE -> 46f to -138f
            Kind.TURTLE -> 52f to -46f
            Kind.PENGUIN -> 28f to -66f
            Kind.NUMBER -> 38f to -76f
        }
        withTranslation(x, y + if (level.isCalm) 0f else fallen * 14) {
            path.rewind()
            path.moveTo(0f, -8f)
            path.cubicTo(6f, 0f, 5f, 6f, 0f, 6f)
            path.cubicTo(-5f, 6f, -6f, 0f, 0f, -8f)
            drawPath(path, scene.solid(scene.ink.faded(if (level.isCalm) 1f else 1 - fallen)))
        }
    }

    private companion object {
        const val TALL = 172f
        const val HEAD = 26f
        val SIDES = floatArrayOf(-1f, 1f)
        val SPOTS = listOf(22f to -84f, 17f to -98f, 24f to -108f, 15f to -76f)
    }
}
