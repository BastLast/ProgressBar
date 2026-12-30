package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.Look
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The last level: ten moves learnt on the way, each filling a piece of the bar, then the bar is pulled over the
 * whole screen, in the colours of the hundred levels. The phone does not have to feel anything: what is played
 * with it can be played on its picture too.
 */
class GrandFinale : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    internal enum class Move { PRESS, SWIPE, HOLD, NUMBER, STRETCH, VOLUME, TILT, NOTHING, LEAK, PULL }

    private class Drop(val x: Float, var y: Float, var speed: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene100, step = ::step, draw = { paint() }, touch = ::touch) }

    private val moves by lazy {
        val feels = getSystemService<SensorManager>()?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null
        Move.entries.filter { it != Move.TILT || feels }
    }
    private var index = 0

    @VisibleForTesting
    internal val move get() = moves[index]

    /** How much of the current move is done, from 0 to 1, and how long it has been waited for. */
    private var done = 0f
    private var waited = 0f

    /** The last piece filled, for an instant. */
    private var cheer = 0f
    private var jolt = 0f
    private var pressed = 0f

    private var finger: PointF? = null
    private val from = PointF()

    /** Whether the finger landed on what the move is about. */
    private var holds = false
    private var rolled = false
    private var ball = 0f
    private var spread = 0f
    private val drops = mutableListOf<Drop>()
    private var sinceDrop = 0f

    /** What the phone weighs on each axis, now and when it was asked to tilt. */
    private val gravity = FloatArray(3)
    private var weighed = false
    private var before: FloatArray? = null
    private var turnedByHand = 0f

    /** With the second clue, after which there is no more to ask for, a finger shows the move. */
    private val isShown get() = findViewById<View>(R.id.hints).isVisible && !findViewById<View>(R.id.more).isVisible

    /** The end: from the bar let go to the whole screen filled. */
    private var flood = 0f

    /** One colour for each level, as the look allows. */
    private val colours by lazy {
        List(PALETTES) { palette ->
            val context = look.inflater(this, palette).context
            when (look) {
                Look.COLOUR -> context.paint(R.attr.fill)
                Look.MONO -> scene.shade(1 - palette * 0.09f)
                Look.FULL -> ColorUtils.blendARGB(context.paint(R.attr.ground), scene.ink, 0.1f)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        index = savedInstanceState?.getInt(INDEX) ?: 0
        filled = index * FULL / moves.size
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(INDEX, index)
    }

    override fun onPause() {
        super.onPause()
        weighed = false
        before = null
    }

    // What the player does

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode != KeyEvent.KEYCODE_VOLUME_UP || move != Move.VOLUME) {
            return super.onKeyDown(keyCode, event)
        }
        turnUp()
        return true
    }

    private fun turnUp() {
        pressed = 1f
        done += 0.34f
    }

    override fun onSensorChanged(event: SensorEvent) {
        for (axis in gravity.indices) {
            gravity[axis] = if (weighed) gravity[axis] * 0.85f + event.values[axis] * 0.15f else event.values[axis]
        }
        weighed = true
    }

    /** How far the phone has tilted since it was asked to, in degrees. */
    private fun tilted(): Float {
        val start = before ?: gravity.clone().also { if (weighed) before = it }
        val cosine = gravity.indices.sumOf { (start[it] * gravity[it]).toDouble() } / max(0.01f, length(start) * length(gravity))
        return if (weighed) Math.toDegrees(acos(cosine.coerceIn(-1.0, 1.0))).toFloat() else 0f
    }

    private fun length(vector: FloatArray) = sqrt(vector.fold(0f) { sum, side -> sum + side * side })

    /** The drawing only follows one finger: two are measured here. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (move == Move.STRETCH && event.pointerCount >= 2) {
            val apart = hypot(event.getX(0) - event.getX(1), event.getY(0) - event.getY(1)) / scene.unit
            if (event.actionMasked == MotionEvent.ACTION_POINTER_DOWN) spread = apart
            holds = false
            done = max(done, (apart - spread) / STRETCHED)
        }
        return super.dispatchTouchEvent(event)
    }

    private fun touch(action: Int, at: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                finger = PointF(at.x, at.y)
                from.set(at)
                land(at)
            }
            MotionEvent.ACTION_MOVE -> {
                finger?.set(at)
                if (holds) drag(at)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (move == Move.SWIPE && action == MotionEvent.ACTION_UP) swipe(at)
                finger = null
                holds = false
            }
        }
    }

    private fun land(at: PointF) {
        val onKey = abs(at.x) < 90 && abs(at.y - Y) < 60
        holds = when (move) {
            Move.PRESS, Move.HOLD, Move.TILT -> onKey
            Move.NUMBER -> abs(at.x - scene.numberX) < 160 && at.y < -20
            Move.STRETCH -> abs(at.x) < 130 && abs(at.y - Y) < 60
            Move.VOLUME -> onKey
            Move.LEAK -> hypot(at.x - LEAK_X, at.y) < 66
            Move.PULL -> abs(at.y) < 70
            Move.SWIPE, Move.NOTHING -> false
        }
        when (move) {
            Move.PRESS, Move.NUMBER -> if (holds) {
                pressed = 1f
                done += 0.34f
            }
            Move.VOLUME -> if (holds) turnUp()
            // A moment of grace: the finger may still be on its way from the move before
            Move.NOTHING -> if (waited > 0.5f) {
                done = 0f
                jolt = 1f
                shake()
            }
            else -> Unit
        }
    }

    private fun drag(at: PointF) {
        when (move) {
            Move.STRETCH -> done = max(done, abs(at.x - from.x) / STRETCHED)
            Move.TILT -> turnedByHand = max(turnedByHand, hypot(at.x - from.x, at.y - from.y) / TURNED)
            Move.PULL -> done = abs(at.y - from.y) / PULLED
            else -> Unit
        }
    }

    private fun swipe(at: PointF) {
        val way = at.x - from.x
        if (way > 40 && way > abs(at.y - from.y)) {
            rolled = true
        } else if (way < -40) {
            jolt = 1f
        }
    }

    // What it does

    private fun step(seconds: Float) {
        waited += seconds
        cheer = (cheer - seconds * 2.5f).coerceAtLeast(0f)
        jolt = (jolt - seconds * 3).coerceAtLeast(0f)
        pressed = (pressed - seconds * 6).coerceAtLeast(0f)
        if (flood > 0) {
            // Nothing is left to be asked
            listOf(R.id.help, R.id.hints).forEach { findViewById<View>(it).isVisible = false }
            flood += seconds / FLOOD_SECONDS
            if (flood >= 1) filled = FULL
            return
        }
        when (move) {
            Move.PRESS, Move.NUMBER, Move.VOLUME -> Unit
            Move.SWIPE -> {
                ball = ball.towards(if (rolled) 1f else 0f, 12f, seconds)
                if (ball > 0.97f) done = 1f
            }
            Move.HOLD -> keep(holds, 1.2f, seconds)
            Move.STRETCH -> if (finger == null) done = done.towards(0f, 10f, seconds)
            Move.TILT -> {
                if (!holds) turnedByHand = turnedByHand.towards(0f, 6f, seconds)
                // A hand is never quite still
                done = max((tilted() - 4) / TILTED, turnedByHand).coerceAtLeast(0f)
            }
            Move.NOTHING -> done += seconds / 2.2f
            Move.LEAK -> {
                keep(holds, 1f, seconds)
                leak(seconds)
            }
            Move.PULL -> if (!holds) done = done.towards(0f, 10f, seconds)
        }
        if (done >= 1) next()
    }

    /** Goes on while the finger stays, and back when it leaves. */
    private fun keep(isHeld: Boolean, long: Float, seconds: Float) {
        done = (done + if (isHeld) seconds / long else -seconds * 2.5f).coerceAtLeast(0f)
    }

    private fun leak(seconds: Float) {
        sinceDrop += seconds
        if (!holds && sinceDrop > 0.13f) {
            sinceDrop = 0f
            drops += Drop(LEAK_X + sin(waited * 50) * 2, THICK, 30f)
        }
        drops.forEach {
            it.speed += 600 * seconds
            it.y += it.speed * seconds
        }
        drops.removeAll { it.y > scene.edges.bottom + 10 }
    }

    private fun next() {
        if (move == Move.PULL) {
            done = 1f
            flood = 0.001f
            return
        }
        index++
        done = 0f
        waited = 0f
        cheer = 1f
        holds = false
        before = null
        filled = index * FULL / moves.size
    }

    // What is seen

    /** A player who hesitates sees the drawing move more. */
    private val beat get() = sin(scene.time * 5).coerceAtLeast(0f) * (0.3f + 0.7f * ((waited - 3) / 4).coerceIn(0f, 1f))

    private fun Canvas.paint() {
        number.alpha = if (flood > 0) 0f else 1f
        val growth = if (move == Move.NUMBER) 1 + beat * 0.07f + pressed * 0.1f else 1f
        number.scaleX = growth
        number.scaleY = growth
        if (move == Move.PULL && (done > 0.01f || flood > 0)) {
            hundred()
        } else {
            pieces()
        }
        if (flood > 0) {
            return
        }
        val enter = min(1f, waited * 5)
        withTranslation(sin(jolt * 40) * jolt * 8, Y + (1 - enter) * 16) {
            when (move) {
                Move.PRESS -> key(0f)
                Move.SWIPE -> slide()
                Move.HOLD -> key(done)
                Move.STRETCH -> elastic()
                Move.VOLUME -> phone(0f, true)
                Move.TILT -> phone(-62 * (1 - done) + beat * 14, false)
                Move.NOTHING -> key(0f)
                Move.NUMBER, Move.LEAK, Move.PULL -> Unit
            }
        }
        if (move == Move.PULL && done <= 0.01f) arrows()
        if (isShown) show()
    }

    private fun Canvas.pieces() {
        val wide = 2 * scene.reach / moves.size
        for (piece in moves.indices) {
            val left = -scene.reach + piece * wide + 3
            val right = left + wide - 6
            val high = THICK + if (piece == index - 1) cheer * 7 else 0f
            drawRoundRect(left, -high, right, high, 7f, 7f, scene.solid(scene.track))
            val full = if (piece < index) 1f else if (piece == index && move != Move.PULL) done.coerceIn(0f, 1f) else 0f
            if (full > 0) drawRoundRect(left, -high, max(left + 6, left + (right - left) * full), high, 7f, 7f, scene.solid(scene.fill))
        }
        if (move == Move.LEAK) {
            drops.forEach { drawOval(it.x - 4, it.y - 5 - it.speed * 0.012f, it.x + 4, it.y + 5, scene.solid(scene.fill)) }
            drawCircle(LEAK_X, 0f, 10f + beat * 3, scene.solid(scene.ground))
            drawCircle(LEAK_X, 0f, 10f + beat * 3, scene.line(scene.ink, 3f))
            if (done > 0) ring(LEAK_X, 0f, 46f)
        }
    }

    private fun Canvas.ring(x: Float, y: Float, size: Float) {
        drawCircle(x, y, size, scene.line(scene.track, 6f))
        drawArc(x - size, y - size, x + size, y + size, -90f, 360 * done.coerceAtMost(1f), false, scene.line(scene.ink, 6f))
    }

    /** The button of the first levels, with a ring around it that closes while it is held. */
    private fun Canvas.key(held: Float) {
        val down = max(pressed, if (held > 0) 1f else 0f)
        val size = 1 + beat * 0.08f - down * 0.09f
        withScale(size, size) {
            drawRoundRect(-60f, -36f, 60f, 36f, 20f, 20f, scene.solid(if (move == Move.NOTHING) ColorUtils.blendARGB(scene.fill, scene.ground, 0.35f) else scene.fill))
            drawText("+", 0f, 10f, scene.lettering(scene.onFill, 30f))
        }
        if (move == Move.HOLD) {
            val outline = Path().apply { addRoundRect(-72f, -48f, 72f, 48f, 30f, 30f, Path.Direction.CW) }
            drawPath(outline, scene.line(scene.track, 6f))
            if (held > 0) {
                val measure = PathMeasure(outline, false)
                val part = Path().also { measure.getSegment(0f, measure.length * held.coerceAtMost(1f), it, true) }
                drawPath(part, scene.line(scene.ink, 6f))
            }
        }
    }

    private fun Canvas.slide() {
        drawRoundRect(-150f, -32f, 150f, 32f, 32f, 32f, scene.line(scene.ink, 4f))
        drawCircle(-118 + 236 * ball + if (rolled) 0f else beat * 20, 0f, 22f, scene.solid(scene.fill))
    }

    /** A short bar with a handle at each end. */
    private fun Canvas.elastic() {
        val half = 56 + 110 * done.coerceIn(0f, 1f) + beat * 12
        drawLine(-half, 0f, half, 0f, scene.line(scene.fill, 20f))
        for (side in listOf(-1f, 1f)) {
            drawCircle(side * half, 0f, 20f, scene.solid(scene.ground))
            drawCircle(side * half, 0f, 18f, scene.solid(scene.fill))
            chevron(side * (half + 38 + beat * 6), 0f, if (side > 0) 0f else 180f)
        }
    }

    private fun Canvas.phone(angle: Float, asksForVolume: Boolean) = withRotation(angle) {
        drawRoundRect(-32f, -58f, 32f, 58f, 11f, 11f, scene.solid(scene.ground))
        drawRoundRect(-32f, -58f, 32f, 58f, 11f, 11f, scene.line(scene.ink, 5f))
        drawLine(-8f, 46f, 8f, 46f, scene.line(scene.ink, 4f))
        if (asksForVolume) {
            // The upper key stands out, and goes in when it is pressed
            val key = 40 + beat * 5 - pressed * 6
            drawLine(key, -36f, key, -14f, scene.line(scene.fill, 10f))
            drawLine(38f, 2f, 38f, 22f, scene.line(scene.shade(0.45f), 6f))
            for (bar in 0..2) {
                val lit = bar < done * 3
                drawLine(-16f + bar * 16, 16f, -16f + bar * 16, 6f - bar * 12, scene.line(if (lit) scene.fill else scene.shade(0.3f), 9f))
            }
            chevron(66f, -25f - beat * 8, -90f)
        } else {
            drawLine(-16f, 0f, 16f, 0f, scene.line(scene.shade(0.3f), 9f))
            if (done > 0) drawLine(-16f, 0f, -16 + 32 * done.coerceAtMost(1f), 0f, scene.line(scene.fill, 9f))
        }
    }

    private fun Canvas.chevron(x: Float, y: Float, angle: Float) = withRotation(angle, x, y) {
        drawPath(Path().apply {
            moveTo(x - 5, y - 11)
            lineTo(x + 6, y)
            lineTo(x - 5, y + 11)
        }, scene.line(scene.ink, 5f))
    }

    private fun Canvas.arrows() {
        val away = 38 + beat * 12
        for (x in listOf(-1, 0, 1)) chevron(x * 90f, away, 90f)
    }

    /**
     * The bar made of a hundred thin ones, one for each level. They follow the finger that pulls, the nearest
     * first, then grow over the whole screen like a wave.
     */
    private fun Canvas.hundred() {
        val edges = scene.edges
        val wide = edges.width() / LEVELS.size
        val centre = finger?.x ?: from.x
        val melt = ((flood - 0.72f) / 0.2f).coerceIn(0f, 1f)
        for (level in LEVELS.indices) {
            val x = edges.left + level * wide
            val away = abs(x - centre) / edges.width()
            val inBar = abs(x + wide / 2) < scene.reach
            val pulled = done.coerceIn(0f, 1f) * PULLED * (1 - 0.75f * min(1f, away * 1.6f))
            val wave = ((flood * 2.4f - away) * 1.6f).coerceIn(0f, 1f).let { it * it * (3 - 2 * it) }
            val ripple = if (flood > 0) sin(flood * 26 - away * 14) * 12 * (1 - wave) else 0f
            val high = (if (inBar) THICK + pulled + ripple else 0f) * (1 - wave) + edges.bottom * wave
            val own = colours[(level + 1) % PALETTES]
            val colour = ColorUtils.blendARGB(ColorUtils.blendARGB(scene.fill, own, max(done.coerceIn(0f, 1f), min(1f, flood * 8))), scene.fill, melt)
            if (high > 0) drawRect(x, max(-high, edges.top), x + wide + 0.6f, high, scene.solid(colour))
        }
        if (flood > 0) {
            val size = 1 + 0.12f * sin(min(1f, flood * 1.4f) * PI.toFloat())
            withScale(size, size, scene.numberX, scene.baseline - 40) {
                drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(if (scene.isInkDark) ColorUtils.blendARGB(scene.ink, scene.onFill, melt) else scene.onFill))
            }
        }
    }

    /** The second clue: a finger makes the move. */
    private fun Canvas.show() {
        val phase = scene.time % SHOWN_SECONDS / SHOWN_SECONDS
        val along = ((phase - 0.2f) / 0.5f).coerceIn(0f, 1f).let { it * it * (3 - 2 * it) }
        val taps = phase in 0.25f..0.4f || phase in 0.6f..0.75f
        when (move) {
            Move.PRESS -> finger(14f, Y + 12, taps)
            Move.SWIPE -> finger(-100 + 200 * along, Y + 12, phase in 0.15f..0.75f)
            Move.HOLD -> finger(14f, Y + 12, phase > 0.15f)
            Move.NUMBER -> finger(scene.numberX + 10, scene.baseline - 22, taps)
            Move.STRETCH -> for (side in listOf(-1, 1)) finger(side * (50 + 110 * along), Y + 8, phase in 0.15f..0.8f)
            Move.VOLUME -> finger(56f, Y - 22, taps)
            Move.TILT -> withTranslation(150f, Y) { phone(-62 * (1 - along), false) }
            Move.NOTHING -> {
                finger(120f, Y, false)
                drawLine(120f - 26, Y + 26, 120f + 26, Y - 26, scene.line(scene.ground, 14f))
                drawLine(120f - 26, Y + 26, 120f + 26, Y - 26, scene.line(scene.ink, 6f))
            }
            Move.LEAK -> finger(LEAK_X, 6f, phase > 0.15f)
            Move.PULL -> finger(0f, 6 + 120 * along, phase in 0.15f..0.75f)
        }
    }

    private fun Canvas.finger(x: Float, y: Float, down: Boolean) {
        val size = if (down) 19f else 25f
        drawCircle(x, y, size + 4, scene.line(scene.ground, 4f))
        drawCircle(x, y, size, scene.solid(scene.ink.faded(if (down) 0.75f else 0.25f)))
        drawCircle(x, y, size, scene.line(scene.ink, 4f))
    }

    private companion object {
        const val INDEX = "index"
        const val PALETTES = 7

        /** The middle of the drawings, and half the thickness of the bar. */
        const val Y = 118f
        const val THICK = 13f
        const val LEAK_X = -108f
        const val STRETCHED = 130f
        const val TILTED = 38f
        const val TURNED = 90f
        const val PULLED = 125f
        const val FLOOD_SECONDS = 2.4f
        const val SHOWN_SECONDS = 2.2f
    }
}
