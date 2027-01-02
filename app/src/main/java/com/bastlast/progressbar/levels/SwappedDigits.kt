package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/**
 * The two digits of the number have swapped places, and the bar is as full as the number says. Put them back, by
 * dragging one onto the other or touching them in turn: what is still missing is the last digit, to be dropped into
 * the bar. The number is that of the place of the level: only 95 lacks its own units to reach 100. They are two bathers
 * on a diving board, and the bar is the water of the pool under them.
 *
 * HARDCORE: the pool rolls to and fro, and the digit has to fall right into what is still empty, where a rubber ring is.
 * Anywhere else on it is a fall.
 */
class SwappedDigits : Level() {
    private inner class Digit(val text: String, var place: Int) {
        var x = 0f
        var y = 0f
        var hop = 0f
    }

    private val pool: Scene by lazy { Scene(this, R.string.scene71, behind = true, draw = { paint() }) }

    /** What is over the bar: the digits, and what they throw up. */
    private val scene: Scene by lazy { Scene(this, R.string.scene71, step = ::step, draw = { paintOver() }, touch = ::touch).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO } }
    private val crayon by lazy { Crayon(pool) }
    private val over by lazy { Crayon(scene) }

    /** The middles of the two places, once the number is laid out. */
    private val places by lazy { listOf(0, 1).map { scene.digit(it).centerX() } }
    private val digits by lazy {
        listOf(0, 1).map { index ->
            val place = if (isRight) index else 1 - index
            Digit(number.text[index].toString(), place).apply { x = places[place] }
        }
    }

    /** Whether the digits are where they should be. */
    private var isRight = false

    /** What the number says, as it is written now. */
    private val written get() = number.text.toString().let { if (isRight) it else it.reversed() }.toInt()

    /** The digit that dives, for how long, and from where. */
    private var drunk: Digit? = null
    private var diving = -1f
    private val divesFrom = PointF()

    /** How full the pool is seen to be. */
    private var full = -1f

    /** Who swims where, from 0 to 1, how much of each is out of the water, and how long ago one was teased. */
    private val swimmers by lazy { if (isHard) List(17) { 0.04f + it * 0.0553f } else listOf(0.07f, 0.25f, 0.34f, 0.68f, 0.9f) }
    private val seen by lazy { FloatArray(swimmers.size) }
    private var teased = 0
    private var teasedFor = 9f
    private var chosen: Digit? = null
    private var dragged: Digit? = null
    private val grip = PointF()
    private var moved = false
    private var quiet = 0f

    override val fuse = 30

    /** How far the bar has swayed in the HARDCORE mode, now or in so many seconds. */
    private fun swayed(seconds: Float = 0f) = if (isHard) SWAY * sin((scene.time + seconds) * 1.7f) else 0f

    /** The middle of the last twentieth of the bar. */
    @VisibleForTesting
    internal fun hole(seconds: Float = 0f) = scene.reach * 0.95f + swayed(seconds)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isRight = savedInstanceState?.getBoolean(RIGHT) ?: false
        pool
        scene.takeNumber()
        filled = written
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(RIGHT, isRight)
    }

    /** What the bar opens with is no step. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.STEP || scene.time > 0) super.play(sound, speed, share)
    }

    /** The middle of the digits at rest. */
    private val middle get() = scene.baseline - scene.digit(0).height() / 2

    private fun touch(action: Int, finger: PointF) {
        if (drunk != null) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                dragged = digits.minBy { abs(it.x - finger.x) }.takeIf { abs(it.x - finger.x) < 62 && abs(finger.y - middle) < 70 }
                dragged?.let { grip.set(finger.x - it.x, finger.y - it.y) }
                if (dragged == null) tease(finger)
                moved = false
                quiet = 0f
            }
            MotionEvent.ACTION_MOVE -> dragged?.let {
                val x = finger.x - grip.x
                val y = finger.y - grip.y
                moved = moved || hypot(x - places[it.place], y) > STILL
                if (moved) {
                    it.x = x
                    it.y = y
                }
            }
            MotionEvent.ACTION_UP -> dragged?.let { drop(it) }
            MotionEvent.ACTION_CANCEL -> dragged = null
        }
    }

    /** Who is teased goes under for a while. */
    private fun tease(finger: PointF) {
        val x = ((finger.x - swayed()) / scene.reach + 1) / 2
        val near = swimmers.indices.minBy { abs(swimmers[it] - x) }
        if (abs(finger.y - 20) > 60 || abs(swimmers[near] - x) > 0.05f || seen[near] < 0.5f) return
        teased = near
        teasedFor = 0f
        play(Sound.DROP, Scale.speed(near % 4 * 15))
    }

    private fun drop(digit: Digit) {
        dragged = null
        val other = places[1 - digit.place]
        when {
            moved && isInBar(digit) -> {
                chosen = null
                if (written + digit.text.toInt() == FULL && (!isHard || abs(digit.x - hole()) < NEAR)) dive(digit) else if (isHard) fall() else shake()
            }
            moved -> {
                chosen = null
                if (abs(digit.x - other) < abs(digit.x - places[digit.place])) swap()
            }
            chosen != null && chosen != digit -> swap()
            else -> {
                digit.hop = 1f
                chosen = digit
            }
        }
    }

    private fun isInBar(digit: Digit) = scene.baseline + digit.y > -TOUCHING && middle + digit.y < scene.dp(56) && abs(digit.x - swayed()) < scene.reach + scene.dp(28)

    private fun dive(digit: Digit) {
        drunk = digit
        diving = 0f
        divesFrom.set(digit.x, digit.y)
    }

    private fun swap() {
        digits.forEach { it.place = 1 - it.place }
        chosen = null
        isRight = !isRight
        filled = written
    }

    private fun step(seconds: Float) {
        quiet += seconds
        if (isHard && drunk == null) bar.translationX = swayed() * scene.unit
        digits.forEach {
            it.hop = (it.hop - seconds * 2.6f).coerceAtLeast(0f)
            if (it != dragged && it != drunk) {
                it.x = it.x.towards(places[it.place], 11f, seconds)
                it.y = it.y.towards(0f, 11f, seconds)
            }
        }
        if (quiet > CHOICE_SECONDS) {
            chosen = null
        }
        drunk?.let {
            // Head first, into what is still empty
            if (diving < DIVE_SECONDS && diving + seconds >= DIVE_SECONDS) play(Sound.DROP)
            diving += seconds
            val way = min(1f, diving / DIVE_SECONDS)
            it.x = divesFrom.x + (scene.reach * written / FULL + bar.translationX / scene.unit - divesFrom.x) * way
            it.y = divesFrom.y + (-middle - divesFrom.y) * way * way - 46 * sin(way * PI.toFloat())
            if (diving >= DIVE_SECONDS + SPLASH_SECONDS && filled < FULL) filled = FULL
        }
        if (full < 0) {
            full = filled / 100f
            for (one in seen.indices) seen[one] = if (swimmers[one] > full - 0.03f) 0f else 1f
        }
        teasedFor += seconds
        full = full.towards(filled / 100f, 11f, seconds)
        for (one in seen.indices) {
            val isUnder = swimmers[one] > full - 0.03f || one == teased && teasedFor < 0.9f
            seen[one] = seen[one].towards(if (isUnder) 0f else 1f, 9f, seconds)
        }
    }

    /** The water comes near enough for the ring or the duck to float. */
    private val afloat get() = ((full - 0.8f) * 8).coerceIn(0f, 1f)

    /** How high the wave of the dive lifts who is there. */
    private fun surge(place: Float): Float {
        val since = diving - DIVE_SECONDS - (1 - place) * 0.3f
        return if (diving < 0 || since < 0 || since > 0.45f) 0f else 30 * sin(since / 0.45f * PI.toFloat())
    }

    /** Light in any look. */
    private val foam get() = if (scene.isInkDark) scene.onFill else scene.ink

    /** How large the digits are written, for a hundred on the iPhone. */
    private val size get() = number.textSize / scene.unit / 100

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val reach = scene.reach
        val roll = bar.translationX / scene.unit
        poolside(scene.edges.right + 4, scene.edges.bottom, middle + 49 * size)
        lifeguard(-reach * 0.62f)
        at(roll, 0f) {
            pool(reach, roll, isHard)
            if (isHard) rubberRing(reach * 0.95f, afloat, true) else duck(reach * DUCK, afloat, surge((1 + DUCK) / 2))
            for ((one, place) in swimmers.withIndex()) if (seen[one] > 0.02f) swimmer(-reach + 2 * reach * place, one.toFloat(), seen[one], surge(place))
            water(reach, full, foam)
        }
    }

    private fun Canvas.paintOver() = over.run {
        canvas = this@paintOver
        val hole = bar.translationX / scene.unit + scene.reach * 0.95f
        if (isHard) rubberRing(hole, afloat, false)
        // The one that moves passes over the other
        for (digit in digits.sortedBy { it == dragged || it == drunk }) {
            // They go round each other
            val side = if (digit.place == 0) 1 else -1
            val between = (digit.x - places[0]) / (places[1] - places[0])
            val isHeld = digit == dragged || digit == drunk
            val crossing = if (isHeld) 0f else sin(between.coerceIn(0f, 1f) * PI.toFloat()) * side * -30
            val way = if (digit == drunk) min(1f, diving / DIVE_SECONDS) else 0f
            if (way == 1f) continue
            val shown = size * (1 - 0.6f * way)
            at(digit.x, middle + digit.y + crossing - sin(digit.hop * PI.toFloat()) * 20, turn = way * 180, wide = shown, high = shown) {
                val held = if (isHeld) 1f else 0f
                bather(digit.text, side.toFloat(), held, held, shade(if (digit == chosen) 0.55f else 1f), if (digit.text == number.text.takeLast(1).toString()) fill else shade(0.55f))
            }
        }
        if (diving > DIVE_SECONDS) splash(hole, diving - DIVE_SECONDS, foam)
    }

    private companion object {
        const val RIGHT = "right"
        const val STILL = 9f
        const val CHOICE_SECONDS = 3f

        /** How long a dive takes, then how long it splashes before the pool is full. */
        const val DIVE_SECONDS = 0.3f
        const val SPLASH_SECONDS = 0.12f

        /** Where the rubber duck is, from the middle of the pool to its end. */
        const val DUCK = 0.6f

        /** In the HARDCORE mode: how far the bar sways, and how far from the middle of the hole is still in it. */
        const val SWAY = 44f
        const val NEAR = 20f

        /** Half the bar, and a little more. */
        const val TOUCHING = 10f
    }
}
