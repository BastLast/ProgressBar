package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Path
import android.graphics.PointF
import android.graphics.Shader
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.widget.ImageView
import android.widget.SeekBar
import android.widget.TextView
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.AccessibilityDelegateCompat
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat.AccessibilityActionCompat
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.tan

/**
 * The bar itself glows in the dark: it keeps the light it is given, and shows it only once the lamp is off. The lamp
 * slides along a rail and lights a fifth of the bar; its chain is pulled, or touched, to switch it. It is taken all
 * along the bar, then switched off. The glow lasts [GLOW] seconds, far more than a quiet stroll of the lamp: too late,
 * the lamp comes back on and lights again what has faded.
 *
 * HARDCORE: its light is narrower and the glow does not last: too slow, the first end is out before the last is lit, and
 * too fast, nothing is stored.
 */
class GlowInTheDark : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene94, step = ::step, draw = { paint() }, touch = ::touch) }

    private val wide get() = hard(WIDE, 0.16f)
    private val lasting get() = hard(GLOW, 4.5f)
    private val charging get() = hard(CHARGING, 0.3f)
    override val fuse = 30

    /** The wall is lit or dark in any look; the light and the darkness are those of the theme. */
    private val night by lazy { if (scene.isInkDark) scene.ink else scene.ground }
    private val white by lazy { if (scene.isInkDark) scene.onFill else scene.ink }
    private val glow by lazy { if (scene.isInkDark) scene.ground else scene.fill }
    private val wall by lazy { if (scene.isInkDark) scene.shade(0.2f) else scene.shade(0.24f) }
    private val beam by lazy { if (scene.isInkDark) mix(scene.ground, white, 0.3f) else scene.shade(0.46f) }

    @VisibleForTesting
    internal var isLit = true
        private set

    /** How bright the room is, from 0 to 1. It never changes fast, however the chain is pulled: nothing flashes. */
    private var light = 1f

    /** Along the rail, from the middle of the bar: where the lamp is, and where the finger wants it. */
    @VisibleForTesting
    internal var lamp = Float.NaN
        private set
    private var goal = 0f

    /** How far the lamp and its chain hang from upright, to the right, and how fast that changes. */
    private var tilt = 0f
    private var tilting = 0f
    private var chain = 0f
    private var chaining = 0f

    /** The seconds each piece of the bar still glows, from its left end. */
    private val left = FloatArray(PIECES)

    /** All of the bar glows: how long it has been enjoyed. */
    private var enjoyed = 0f

    private enum class Hold { NONE, TAKEN, SLIDES, PULLS }

    private var hold = Hold.NONE
    private val from = PointF()
    private var grabbed = 0f

    /** How far the chain is pulled down. */
    private var pull = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
        bar.isInvisible = true
        // There has to be room for the lamp between the number and the bar: what overflows starts from there too
        scene.doOnLayout { bar.translationY = BAR_Y * scene.unit }
        ViewCompat.setAccessibilityDelegate(scene, Slider())
    }

    private fun mix(from: Int, to: Int, share: Float) = ColorUtils.blendARGB(from, to, share)

    /** A colour of the dark room, and what it is in the lit one. */
    private fun lit(dark: Int, bright: Int) = mix(dark, bright, light)

    /** The farthest the lamp goes: its light then reaches a little beyond the end of the bar. */
    private val farthest get() = scene.reach * (1 - wide * 0.7f)

    /** Where the light falls on the bar, the lamp hanging as it does. */
    private val spot get() = lamp + tan(tilt) * (BAR_Y - RAIL_Y)

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                from.set(finger)
                grabbed = finger.x - lamp
                val isOnLamp = abs(grabbed) < GRIP && finger.y > RAIL_Y - 40 && finger.y < BAR_Y + 40
                hold = if (isOnLamp) Hold.TAKEN else Hold.NONE
                // Touched elsewhere, the lamp shivers: that is what moves here
                if (!isOnLamp) chaining += 1.6f
            }
            MotionEvent.ACTION_MOVE -> drag(finger)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (hold == Hold.TAKEN && action == MotionEvent.ACTION_UP && from.y < BAR_Y - 24) {
                    pull = PULLED
                    switch()
                }
                hold = Hold.NONE
            }
        }
    }

    private fun drag(finger: PointF) {
        val down = finger.y - from.y
        if (hold == Hold.TAKEN && hypot(finger.x - from.x, down) > SLOP) {
            hold = if (down > abs(finger.x - from.x)) Hold.PULLS else Hold.SLIDES
            grabbed = finger.x - lamp
        }
        if (hold == Hold.SLIDES) {
            goal = (finger.x - grabbed).coerceIn(-farthest, farthest)
        }
        if (hold == Hold.PULLS) {
            pull = min(down, PULLED)
            if (down > PULLED) {
                hold = Hold.NONE
                switch()
            }
        }
    }

    private fun switch() {
        isLit = !isLit
        chaining += 2f
        play(Sound.CLICK)
        scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        tellState()
    }

    private fun step(seconds: Float) {
        if (lamp.isNaN()) {
            goal = -scene.reach * START
            lamp = goal
            shine(1f)
        }
        val before = lamp
        val lightBefore = spot
        lamp = lamp.towards(goal, 20f, seconds)
        swing(lamp - before, seconds)
        light = (light + (if (isLit) seconds else -seconds) / DIMMING).coerceIn(0f, 1f)
        if (hold != Hold.PULLS) pull = pull.towards(0f, 12f, seconds)

        for (piece in left.indices) left[piece] = max(0f, left[piece] - seconds)
        if (isLit) {
            // All the way between two frames, however fast the hand
            val lightAfter = spot
            val steps = ceil(abs(lightAfter - lightBefore) / 6).toInt().coerceAtLeast(1)
            for (step in 1..steps) shine(seconds / steps, lightBefore + (lightAfter - lightBefore) * step / steps)
        }
        fill(seconds)
        recolour()
    }

    private fun shine(seconds: Float, at: Float = spot) {
        for (piece in left.indices) {
            if (abs(middle(piece) - at) < scene.reach * wide) left[piece] = min(lasting, left[piece] + seconds * lasting / charging)
        }
    }

    private fun middle(piece: Int) = scene.reach * (2 * (piece + 0.5f) / PIECES - 1)

    private fun swing(moved: Float, seconds: Float) {
        // In small steps, for the slow phones
        val speed = moved / seconds.coerceAtLeast(0.001f)
        val push = (speed - this.speed).coerceIn(-900f, 900f)
        this.speed = speed
        tilting -= push * 0.0011f
        chaining -= push * 0.002f
        repeat(4) {
            val time = seconds / 4
            tilting += (-46 * tilt - 4.5f * tilting + 1.1f * sin(scene.time * 1.9f)) * time
            tilt = (tilt + tilting * time).coerceIn(-0.2f, 0.2f)
            chaining += (-90 * chain - 3 * chaining + 9f * sin(scene.time * 2.7f)) * time
            chain = (chain + chaining * time).coerceIn(-0.7f, 0.7f)
        }
    }

    private var speed = 0f

    /** What the dark shows; the light shows an empty bar. */
    private fun fill(seconds: Float) {
        val share = if (isLit || light > 0.5f) 0f else left.count { it > FADED } / PIECES.toFloat()
        if (share >= NEARLY || (enjoyed > 0 && !isLit)) enjoyed += seconds else enjoyed = 0f
        val now = if (enjoyed > ENJOYING) FULL else min((share * FULL).roundToInt(), FULL - 1)
        if (now != filled) filled = now
    }

    /** What is written on the wall has to be read in the dark too, where the ink may be as dark as the room. */
    private fun recolour() {
        val ink = if (scene.isInkDark) lit(scene.ground, scene.ink) else scene.ink
        WORDS.forEach { findViewById<TextView>(it).setTextColor(ink) }
        if (!scene.isInkDark) return
        // So does what is behind it, and the way back
        findViewById<View>(R.id.hints).background.mutate().setTint(lit(scene.ink, scene.ground).faded(BEHIND))
        findViewById<ImageView>(R.id.back).setColorFilter(ink)
    }

    /** From 0 to 1, how brightly a piece of the bar glows. It is seen to go out when it no longer counts. */
    private fun glowOf(piece: Int): Float {
        val seconds = left[piece]
        val own = ((seconds - FADED / 2) / FADED).coerceIn(0f, 1f) * (0.45f + 0.55f * seconds / lasting)
        return max(own, (enjoyed / ENJOYING * 1.6f).coerceAtMost(1f))
    }

    private fun Canvas.paint() {
        if (lamp.isNaN()) return
        val dark = night
        drawRect(scene.edges.apply { inset(-2f, -2f) }, scene.solid(lit(dark, wall)))
        drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(lit(mix(dark, white, 0.13f), scene.ink)))
        beam()
        plastic()
        glow()
        lamp()
    }

    /** It stops at the bar, which takes it all. */
    private fun Canvas.beam() {
        val mouth = lamp + sin(tilt) * (MOUTH_Y - RAIL_Y)
        val half = scene.reach * wide
        PATH.run {
            rewind()
            moveTo(mouth - MOUTH, MOUTH_Y)
            lineTo(mouth + MOUTH, MOUTH_Y)
            lineTo(spot + half, BAR_Y - THICK)
            lineTo(spot - half, BAR_Y - THICK)
            close()
        }
        drawPath(PATH, scene.solid(beam.faded(light)))
    }

    /** Pale and empty, whatever light it holds. */
    private fun Canvas.plastic() {
        val reach = scene.reach
        // Its shadow on the wall
        drawRoundRect(-reach + 5, BAR_Y - THICK + 9, reach + 5, BAR_Y + THICK + 9, THICK, THICK, scene.solid(mix(wall, night, 0.35f).faded(light)))
        val off = lit(mix(night, white, 0.13f), mix(wall, white, 0.16f))
        val on = lit(off, mix(beam, white, 0.5f))
        val start = ((spot - reach * wide + reach) / (2 * reach)).coerceIn(0f, 1f)
        val end = ((spot + reach * wide + reach) / (2 * reach)).coerceIn(0f, 1f)
        stripe(0f, intArrayOf(off, off, on, on, off, off), floatArrayOf(0f, start, start, end, end, 1f))
    }

    /** Laid over the bar, then wider and fainter around it. */
    private fun Canvas.glow() {
        val shown = (1 - light) * (1 - light)
        if (shown == 0f) return
        val glows = FloatArray(PIECES, ::glowOf)
        for ((wide, strength) in HALOS) {
            // As far beyond what glows as above it
            val around = (wide / (2 * scene.reach) * PIECES).roundToInt()
            stripe(wide, IntArray(PIECES) { glow.faded(glows.around(it, around) * shown * strength) }, null)
        }
    }

    private fun FloatArray.around(middle: Int, far: Int): Float {
        val pieces = max(0, middle - far)..min(size - 1, middle + far)
        return pieces.sumOf { get(it).toDouble() }.toFloat() / pieces.count()
    }

    /** As long as the bar and this much wider on every side, in colours that follow one another. */
    private fun Canvas.stripe(wider: Float, colours: IntArray, places: FloatArray?) {
        val reach = scene.reach
        val round = THICK + wider
        val paint = scene.solid(-0x1000000).apply { shader = LinearGradient(-reach, 0f, reach, 0f, colours, places, Shader.TileMode.CLAMP) }
        drawRoundRect(-reach - wider, BAR_Y - round, reach + wider, BAR_Y + round, round, round, paint)
        paint.shader = null
    }

    private fun Canvas.lamp() {
        val metal = lit(mix(night, white, 0.24f), night)
        // As long as the lamp goes
        drawLine(-farthest - 30, RAIL_Y, farthest + 30, RAIL_Y, scene.line(lit(mix(night, white, 0.14f), mix(wall, night, 0.55f)), 5f))
        withTranslation(lamp, RAIL_Y) {
            drawRoundRect(-13f, -6f, 13f, 6f, 6f, 6f, scene.solid(metal))
            withRotation(-Math.toDegrees(tilt.toDouble()).toFloat()) {
                val mouth = MOUTH_Y - RAIL_Y
                drawLine(0f, 0f, 0f, mouth - 30, scene.line(metal, 4f))
                drawCircle(0f, mouth, 11f, scene.solid(lit(mix(night, white, 0.3f), white)))
                PATH.run {
                    rewind()
                    moveTo(-9f, mouth - 32)
                    lineTo(9f, mouth - 32)
                    lineTo(MOUTH, mouth)
                    lineTo(-MOUTH, mouth)
                    close()
                }
                drawPath(PATH, scene.solid(metal))
                drawPath(PATH, scene.line(metal, 4f))
                withTranslation(CHAIN_X, mouth) { chain(metal) }
            }
        }
    }

    private fun Canvas.chain(metal: Int) = withRotation(-Math.toDegrees(chain.toDouble()).toFloat()) {
        val long = CHAIN + pull * 0.7f
        drawLine(0f, 0f, 0f, long, scene.line(metal, 2.5f))
        drawCircle(0f, long + 5, 6.5f, scene.solid(metal))
    }

    /** Who hears the screen is told a slider that can be switched, and what the dark shows. */
    private inner class Slider : AccessibilityDelegateCompat() {
        override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfoCompat) {
            super.onInitializeAccessibilityNodeInfo(host, info)
            info.className = SeekBar::class.java.name
            info.isClickable = true
            info.addAction(AccessibilityActionCompat.ACTION_CLICK)
            info.addAction(AccessibilityActionCompat.ACTION_SCROLL_FORWARD)
            info.addAction(AccessibilityActionCompat.ACTION_SCROLL_BACKWARD)
            info.stateDescription = state()
        }

        override fun performAccessibilityAction(host: View, action: Int, args: Bundle?): Boolean {
            when (action) {
                AccessibilityNodeInfoCompat.ACTION_CLICK -> switch()
                AccessibilityNodeInfoCompat.ACTION_SCROLL_FORWARD -> slide(1)
                AccessibilityNodeInfoCompat.ACTION_SCROLL_BACKWARD -> slide(-1)
                else -> return super.performAccessibilityAction(host, action, args)
            }
            return true
        }
    }

    private fun slide(way: Int) {
        goal = (goal + way * farthest / 3).coerceIn(-farthest, farthest)
        tellState()
    }

    private fun state(): String {
        val place = ((goal / farthest + 1) * 50).roundToInt()
        val glowing = left.count { it > FADED } * FULL / PIECES
        return if (isLit) getString(R.string.scene94_on, place) else getString(R.string.scene94_off, glowing)
    }

    private fun tellState() = ViewCompat.setStateDescription(scene, state())

    internal companion object {
        /** The rail and the bar, from where the bar of the other levels is. */
        const val RAIL_Y = -16f
        const val BAR_Y = 132f
        private const val MOUTH_Y = 38f
        private const val MOUTH = 27f
        private const val THICK = 10f

        /** Beside the bulb, long enough to be seen in its light. */
        private const val CHAIN_X = 17f
        private const val CHAIN = 26f

        /** The share of the bar that is lit at once. */
        private const val WIDE = 0.2f

        /** Where the lamp first hangs, to the left. */
        private const val START = 0.46f

        private const val PIECES = 96

        /** How long the light takes to be stored, and how long it is given back; under [FADED], a piece is out. */
        private const val CHARGING = 0.2f
        private const val GLOW = 13f
        private const val FADED = 1f

        /** What counts as the whole bar, and the seconds it is looked at. */
        private const val NEARLY = 0.95f
        private const val ENJOYING = 0.9f
        private const val DIMMING = 0.4f

        /** How far from the lamp a finger takes it, and how far it goes before it slides or pulls. */
        private const val GRIP = 74f
        private const val SLOP = 9f
        private const val PULLED = 26f

        private val HALOS = listOf(38f to 0.04f, 30f to 0.05f, 23f to 0.06f, 16f to 0.08f, 10f to 0.1f, 5f to 0.14f, 0f to 1f)
        private val WORDS = listOf(R.id.help, R.id.hint_before, R.id.hint, R.id.more, R.id.skip)

        /** As in behind_clues. */
        private const val BEHIND = 0.82f
        private val PATH = Path()
    }
}
