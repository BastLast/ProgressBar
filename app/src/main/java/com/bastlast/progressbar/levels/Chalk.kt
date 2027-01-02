package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Screen
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** A colour of a drawing. */
internal typealias Ink = Int

internal fun floats(count: Int, value: Float) = FloatArray(count) { value }

/**
 * What the characters of a few levels are drawn with: the same words, and the same numbers, as in Chalk.swift, for one
 * drawing to be read beside the other. Its origin is the middle of the bar.
 */
internal abstract class Chalk(protected val scene: Scene) {
    /** Something small that flies for a while. */
    class Bit(var x: Float, var y: Float, var speedX: Float, var speedY: Float, val lasts: Float, val size: Float) {
        var age = 0f

        /** How much of its life is gone. */
        val gone get() = age / lasts
    }

    protected lateinit var canvas: Canvas
    protected val ground: Ink get() = scene.ground
    protected val ink: Ink get() = scene.ink
    protected val fill: Ink get() = scene.fill
    protected val onFill: Ink get() = scene.onFill
    protected val track: Ink get() = scene.track
    protected val both = listOf(-1f, 1f)
    protected val pi = PI.toFloat()

    /** From the middle of the bar to one of its ends, and to the edges of the screen. */
    protected val reach get() = scene.reach
    protected val top get() = scene.edges.top
    protected val low get() = scene.edges.bottom
    protected val right get() = scene.edges.right

    /** Seconds it has lived, still when what moves for nothing has to. */
    protected var time = 0f
        private set
    protected val calm by lazy { com.bastlast.progressbar.isCalm }
    protected val bits = mutableListOf<Bit>()

    /** How fast what flies falls faster. */
    protected var weight = 0f

    /** What something drawn is seen to say. */
    protected fun noise(sound: Sound, share: Float = 1f, semitones: Int = 0) {
        (scene.context as? Screen)?.play(sound, Scale.higher(semitones), share)
    }

    protected abstract fun picture()
    protected abstract fun live(seconds: Float)

    fun draw(on: Canvas) {
        canvas = on
        picture()
    }

    fun step(seconds: Float) {
        time += seconds
        for (bit in bits) {
            bit.age += seconds
            bit.speedY += weight * seconds
            bit.x += bit.speedX * seconds
            bit.y += bit.speedY * seconds
        }
        bits.removeAll { it.age > it.lasts }
        live(seconds)
    }

    protected fun bit(x: Float, y: Float, speedX: Float, speedY: Float, lasts: Float, size: Float) {
        bits += Bit(x, y, speedX, speedY, lasts, size)
    }

    protected fun f(number: Int) = number.toFloat()
    protected fun whole(number: Float) = number.toInt()
    protected fun pick(isSo: Boolean, yes: Float, no: Float) = if (isSo) yes else no
    protected fun tint(isSo: Boolean, yes: Ink, no: Ink): Ink = if (isSo) yes else no
    protected fun within(number: Float, low: Float, high: Float) = max(low, min(high, number))
    protected fun mod(number: Float, by: Float) = number % by

    /** A wave between -1 and 1, so many times a second; 0 when nothing should move for nothing. */
    protected fun wave(times: Float, late: Float = 0f) = if (calm) 0f else sin(time * times * 2 * pi + late)
    protected fun ease(way: Float): Float = within(way, 0f, 1f).let { it * it * (3 - 2 * it) }
    protected fun near(value: Float, goal: Float, speed: Float, seconds: Float) = value.towards(goal, speed, seconds)

    protected fun shade(amount: Float): Ink = scene.shade(amount)
    protected fun faded(colour: Ink, amount: Float): Ink = colour.faded(amount)

    protected fun Path.to(x: Float, y: Float) = lineTo(x, y)
    protected fun Path.bend(x1: Float, y1: Float, x: Float, y: Float) = quadTo(x1, y1, x, y)
    protected fun Path.curve(x1: Float, y1: Float, x2: Float, y2: Float, x: Float, y: Float) = cubicTo(x1, y1, x2, y2, x, y)
    protected fun start(x: Float, y: Float, build: Path.() -> Unit) = Path().apply { moveTo(x, y); build() }
    protected fun round(left: Float, top: Float, right: Float, bottom: Float, round: Float) = Path().apply { addRoundRect(left, top, right, bottom, round, round, Path.Direction.CW) }
    protected fun disc(x: Float, y: Float, wide: Float, high: Float) = Path().apply { addOval(x - wide, y - high, x + wide, y + high, Path.Direction.CW) }

    protected fun paint(path: Path, colour: Ink) = canvas.drawPath(path, scene.solid(colour))
    protected fun trace(path: Path, colour: Ink, width: Float) = canvas.drawPath(path, scene.line(colour, width))
    protected fun line(x: Float, y: Float, toX: Float, toY: Float, colour: Ink, width: Float) = canvas.drawLine(x, y, toX, toY, scene.line(colour, width))
    protected fun circle(x: Float, y: Float, radius: Float, colour: Ink) = canvas.drawCircle(x, y, radius, scene.solid(colour))
    protected fun ring(x: Float, y: Float, radius: Float, colour: Ink, width: Float) = canvas.drawCircle(x, y, radius, scene.line(colour, width))
    protected fun oval(x: Float, y: Float, wide: Float, high: Float, colour: Ink) = canvas.drawOval(x - wide, y - high, x + wide, y + high, scene.solid(colour))
    protected fun box(left: Float, top: Float, right: Float, bottom: Float, round: Float, colour: Ink) = canvas.drawRoundRect(left, top, right, bottom, round, round, scene.solid(colour))

    /** A part of a circle, in degrees from its right and clockwise. */
    protected fun arc(x: Float, y: Float, radius: Float, from: Float, over: Float, colour: Ink, width: Float) =
        canvas.drawArc(x - radius, y - radius, x + radius, y + radius, from, over, false, scene.line(colour, width))

    /** A flat part, cut out from what is behind it. */
    protected fun part(path: Path, colour: Ink, gap: Float = 4f) {
        if (gap > 0) trace(path, ground, 2 * gap)
        paint(path, colour)
    }

    /** A limb, or a rope: cut out from what is behind it too. */
    protected fun limb(path: Path, colour: Ink, width: Float, gap: Float = 4f) {
        if (gap > 0) trace(path, ground, width + 2 * gap)
        trace(path, colour, width)
    }

    /** Drawn from there, turned by some degrees, and wider or higher. */
    protected fun at(x: Float, y: Float, turn: Float = 0f, wide: Float = 1f, high: Float = 1f, build: () -> Unit) = canvas.withTranslation(x, y) {
        rotate(turn)
        scale(wide, high)
        build()
    }

    protected fun clip(path: Path, build: () -> Unit) = canvas.withClip(path) { build() }

    /** Everywhere but there. */
    protected fun around(left: Float, top: Float, right: Float, bottom: Float, holes: List<Path>, build: () -> Unit) {
        val whole = Path().apply {
            fillType = Path.FillType.EVEN_ODD
            addRect(left, top, right, bottom, Path.Direction.CW)
            holes.forEach { addPath(it) }
        }
        canvas.withClip(whole) { build() }
    }
}
