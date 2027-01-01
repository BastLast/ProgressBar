package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * The bar is a pipe that fills by itself, and bursts under the pressure: keep a finger on each hole until a clamp holds
 * on it. What gets out makes a puddle, and a duck's day.
 *
 * HARDCORE: what was mended works loose behind one's back. It trembles first: a finger tightens it in time.
 */
class LeakyBar : Level() {
    internal class Hole(val at: Int, /** To which side it spurts, -1 or 1. */ val way: Int) {
        var isShut = false
        var isOpen = false

        /** How long a finger has been on it, and how long it has been leaking, in seconds. */
        var held = 0f
        var age = 0f

        /** From 0 to 1, how much the pipe swells there before it bursts, and how loose its clamp is. */
        var strain = 0f
        var loose = 0f

        /** Seconds since its clamp was closed. */
        var mended = 9f
    }

    internal class Drop(var x: Float, var y: Float, var speedX: Float, var speedY: Float, val size: Float)

    internal val scene: Scene by lazy { Scene(this, R.string.scene41, step = ::step, draw = { leakyScene(this@LeakyBar) }, touch = ::touch) }

    /** They spurt away from the number, and the last one from the gauge. */
    internal val holes by lazy { hard(listOf(35, 62, 86), listOf(18, 35, 58, 71, 88)).map { at -> Hole(at, if (at in 50..75) 1 else -1) } }
    internal val drops = mutableListOf<Drop>()
    internal var level = 0f
    internal var finger: PointF? = null

    /** How high the puddle is, from 0 to 1. */
    internal var puddle = 0.12f

    /** The duck: where it is, which way it looks, and how high it jumps. */
    internal var duck = 0f
    internal var facing = 1f
    internal var hop = 0f
    private var hopping = 0f
    private var looksRight = true

    /** How far the wheel of the tap is turned, in degrees, and seconds since the pipe is full. */
    internal var wheel = 0f
    internal var full = 0f

    /** Before another clamp works loose, in the hard version. */
    private var untilLoose = -1f

    override val fuse = 35

    /** What asks for a finger now, by the hole it is on. */
    @VisibleForTesting
    internal val trouble get() = (holes.firstOrNull { it.loose > 0 } ?: holes.firstOrNull { it.isOpen })?.at

    @VisibleForTesting
    internal fun isMended(at: Int) = holes.any { it.at == at && it.isShut && it.loose == 0f }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        scene
    }

    private fun touch(action: Int, place: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                finger = PointF(place.x, place.y)
                if (hypot(place.x - duck, place.y - (surface - 18)) < 46) {
                    if (hop == 0f) hopping = 230f
                    play(Sound.PRESS, 1.7f, 0.6f)
                } else if (place.y > surface) {
                    repeat(8) { drops += Drop(place.x, surface, (it - 3.5f) * 34, -Random.nextInt(90, 220).toFloat(), 3f) }
                }
            }
            MotionEvent.ACTION_MOVE -> finger?.set(place.x, place.y)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> finger = null
        }
    }

    internal fun x(hole: Hole) = (hole.at / 50f - 1) * scene.reach

    /** Where the puddle ends and the air begins. */
    internal val surface get() = FLOOR - 92 * puddle

    internal fun isHeld(hole: Hole) = finger?.let { abs(it.x - x(hole)) < WITHIN && abs(it.y) < WITHIN } ?: false

    /** How strong what gets out is, from 0 to 1. */
    internal fun force(hole: Hole) = min(1f, 0.45f + hole.age * 0.5f) * (0.97f + 0.03f * sin(scene.time * 40))

    /** Where a jet is after so many seconds, from the pipe; and how long it takes to fall into the puddle. */
    internal fun jet(hole: Hole, time: Float): Pair<Float, Float> {
        val force = force(hole)
        return x(hole) + hole.way * 128 * force * time to -PIPE - RISE * sqrt(force) * time + GRAVITY * time * time / 2
    }

    internal fun falls(hole: Hole): Float {
        val up = RISE * sqrt(force(hole))
        return (up + sqrt(up * up + 2 * GRAVITY * (surface + PIPE))) / GRAVITY
    }

    private fun step(seconds: Float) {
        fillUp(seconds)
        for (hole in holes) {
            hole.mended += seconds
            hole.strain = if (hole.isShut || hole.isOpen) 0f else ((level - hole.at + SWELLS) / SWELLS).coerceIn(0f, 1f)
            if (!hole.isShut && !hole.isOpen && level >= hole.at) burst(hole)
            if (hole.isOpen) leak(hole, seconds)
        }
        if (isHard) loosen(seconds)
        val isLeaking = holes.any { it.isOpen && !isHeld(it) }
        puddle = (puddle + seconds * if (isLeaking) 0.13f else -0.012f).coerceIn(0.12f, 1f)
        swim(seconds)
        for (drop in drops) {
            drop.speedY += GRAVITY * seconds
            drop.x += drop.speedX * seconds
            drop.y += drop.speedY * seconds
        }
        drops.removeAll { it.y > surface && it.speedY > 0 }
        filled = level.toInt()
        if (filled == FULL) {
            if (full == 0f) hopping = 420f
            full += seconds
            wheel -= 1_100 * seconds
        } else if (scene.time < OPENING) {
            wheel += 500 * seconds
        }
    }

    /** Up to where it bursts next; and down again, to a hole that is open lower. */
    private fun fillUp(seconds: Float) {
        val leak = holes.firstOrNull { it.isOpen }
        if (leak != null) {
            if (level > leak.at && !isHeld(leak)) level = max(leak.at.toFloat(), level - LOSS * seconds)
        } else if (scene.time > OPENING) {
            level = min(level + SPEED * seconds, (holes.firstOrNull { !it.isShut }?.at ?: FULL).toFloat())
        }
    }

    private fun burst(hole: Hole) {
        hole.isOpen = true
        hole.age = 0f
        hole.held = 0f
        play(Sound.KNOCK, 1.5f, 0.5f)
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        repeat(12) { drops += Drop(x(hole), -PIPE, (Random.nextFloat() - 0.5f) * 320, -Random.nextInt(120, 340).toFloat(), 3.5f) }
    }

    private fun leak(hole: Hole, seconds: Float) {
        if (!isHeld(hole)) {
            hole.age += seconds
            // Let go too soon, the clamp falls off
            hole.held = max(0f, hole.held - 6 * seconds)
            if (Random.nextFloat() < seconds * 26) {
                val (landing, _) = jet(hole, falls(hole))
                drops += Drop(landing + Random.nextInt(-6, 7), surface - 2, Random.nextInt(-70, 70).toFloat(), -Random.nextInt(60, 170).toFloat(), 3f)
            }
            return
        }
        val before = hole.held / patch
        hole.held += seconds
        val now = hole.held / patch
        // Flattened by the finger, it squirts on both sides, less and less
        if (Random.nextFloat() < seconds * 70 * (1.1f - now)) {
            val side = if (Random.nextBoolean()) 1 else -1
            drops += Drop(x(hole) + side * 24, Random.nextInt(-9, 10).toFloat(), side * Random.nextInt(190, 420) * (1.1f - now * 0.7f), -Random.nextInt(0, 150).toFloat(), 3.2f)
        }
        for (stage in listOf(BOLTS.first, BOLTS.second)) if (before < stage && now >= stage) {
            play(Sound.CLICK, 1f + stage * 0.4f, 0.7f)
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        }
        if (now >= 1) {
            hole.isOpen = false
            hole.isShut = true
            hole.held = 0f
            hole.mended = 0f
            play(Sound.KNOCK, 0.9f, 0.5f)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            if (isHard && holes.count { it.isShut } > 1) untilLoose = 0.8f
        }
    }

    internal val patch get() = hard(PATCH, PATCH_HARD)

    /** One of those that were mended, but the last one. */
    private fun loosen(seconds: Float) {
        if (untilLoose > 0) {
            untilLoose -= seconds
            if (untilLoose <= 0) holes.filter { it.isShut && it.mended > 1 }.randomOrNull()?.let { it.loose = 0.01f }
        }
        for (hole in holes) if (hole.loose > 0) {
            hole.loose += if (isHeld(hole)) -seconds / TIGHTENS else seconds / LOOSENS
            if (hole.loose >= 1) {
                hole.loose = 0f
                hole.isShut = false
                burst(hole)
            } else if (hole.loose <= 0) {
                hole.loose = 0f
                hole.mended = 0f
                play(Sound.CLICK, 1f, 0.8f)
            }
        }
    }

    /** Away from what falls on its head, but never far: it wants to see. */
    private fun swim(seconds: Float) {
        val leak = holes.firstOrNull { it.isOpen }
        val goal = when {
            leak == null -> duck + 26 * sin(scene.time * 0.5f)
            isHeld(leak) -> x(leak)
            else -> jet(leak, falls(leak)).first - leak.way * 92
        }.coerceIn(-scene.reach + 30, scene.reach - 30)
        val speed = ((goal - duck) * 2.4f).coerceIn(-170f, 170f)
        duck += speed * seconds
        // Once there, it looks at the leak
        if (abs(speed) > 30) looksRight = speed > 0 else if (leak != null && abs(x(leak) - duck) > 20) looksRight = x(leak) > duck
        facing = facing.towards(if (looksRight) 1f else -1f, 9f, seconds)
        hop = max(0f, hop + hopping * seconds)
        hopping = if (hop > 0) hopping - 800 * seconds else 0f
    }

    internal companion object {
        /** Half of the pipe, and the floor under it. */
        const val PIPE = 18f
        const val FLOOR = 214f
        const val WITHIN = 46f
        const val SPEED = 26f
        const val LOSS = 12f

        /** Seconds the tap takes to open, and a clamp to hold; when its bolts come, in share of that. */
        const val OPENING = 0.45f
        const val PATCH = 0.9f
        const val PATCH_HARD = 1.1f
        val BOLTS = 0.45f to 0.72f

        /** How soon the pipe swells before it bursts, in parts of the bar. */
        const val SWELLS = 14f
        const val GRAVITY = 900f
        const val RISE = 350f

        /** Seconds a clamp trembles before it gives, and those it takes to tighten it. */
        const val LOOSENS = 2f
        const val TIGHTENS = 0.4f
    }
}
