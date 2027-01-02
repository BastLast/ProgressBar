package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Scale
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * The bar lies: it is already full. It is the nose of a wooden puppet: push its end back to the start, without letting go.
 *
 * HARDCORE: on the way he tells other lies. He breathes in, and the nose is stuck; then he speaks, and whoever pushes him
 * meanwhile breaks the bar. Held still, the finger goes on afterwards.
 */
class LyingBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene34, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    override val fuse = 15
    override val hasFuse get() = !isHonest

    private var left = 100f
    private var isPushing = false

    /** Seconds since he has nothing left to hide. */
    private var honestFor = -1f

    @VisibleForTesting
    internal val isHonest get() = honestFor >= 0

    /** Since when he tells another lie, breath included, and how long it is; what is left of the nose at the next one. */
    private var telling = -1f
    private var long = 0f
    private val isTelling get() = telling >= 0
    private var stop = 0f

    /** Where the finger was when he began to speak. */
    private var held: Float? = null

    @VisibleForTesting
    internal val isBreathing get() = isTelling && telling < BREATH

    @VisibleForTesting
    internal val isSpeaking get() = telling >= BREATH

    private var clack = 0f

    /** The nose as it is drawn, in hundredths, and how fast it grows back. */
    private var nose = 100f
    private var speed = 0f
    private var glee = 0f
    private var open = 0f
    private var strain = 0f
    private var bubble = 0f
    private val gaze = PointF(-0.8f, -0.5f)
    private var bird: Float? = null
    private var lift = 0f
    private var side = -1f
    private var started = 0f
    private var poked = 0f

    /** Where the nose starts and ends: the puppet is clear of a camera in the screen. */
    private val end get() = min(scene.reach, scene.edges.right - max(8f, scene.camera) - 4)
    private val face get() = 88 - end
    private fun tip(share: Float) = face + (end - face) * share / 100

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        bar.isInvisible = true
        bar.progress = FULL
        if (isHard) stop = 100 - between(16f, 30f)
    }

    private fun between(least: Float, most: Float) = least + Random.nextFloat() * (most - least)

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> down(finger.x, finger.y)
            MotionEvent.ACTION_MOVE -> if (isPushing) push(finger.x)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> letGo()
        }
    }

    private fun down(x: Float, y: Float) {
        isPushing = !isHonest && abs(x - tip(left)) < GRIP && abs(y) < GRIP
        when {
            isPushing -> Unit
            abs(x - (bird ?: x)) < 34 && y < 10 && y > -50 -> started = 1f
            x < face + 10 && y > -110 -> poked = 1f
        }
    }

    private fun push(x: Float) {
        val from = held
        if (isTelling) {
            // The time for a hand to stop
            if (telling < BREATH + 0.1f) held = x else if (from != null && from - x > SLACK) fall()
            return
        }
        if (from != null && from - x < PUSH) return
        held = null
        left = min(left, max(stop, (x - face) / (end - face) * 100))
        bar.progress = left.toInt()
        if (left <= 2) {
            honestFor = 0f
            isPushing = false
            scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        } else if (left == stop) {
            telling = 0f
            long = between(0.8f, 1.2f)
            held = x
        }
    }

    private fun letGo() {
        if (!isPushing) return
        isPushing = false
        if (left == 100f) return
        if (isHard) {
            fall()
            return
        }
        left = 100f
        started = 1f
        bar.progress = FULL
        shake()
    }

    private fun step(seconds: Float) {
        if (isHonest) {
            honestFor += seconds
            if (honestFor > 0.6f) filled = FULL
        }
        if (isTelling) tell(seconds)
        val goal = if (isHonest) 2f else left
        if (goal > nose || nose > 100) {
            // It shoots out again, a little too far
            speed += ((goal - nose) * 420 - speed * 22) * seconds
            nose += speed * seconds
        } else {
            speed = 0f
            nose = nose.towards(goal, 40f, seconds)
        }
        glee = glee.towards(if (isHonest) 1f else 0f, 9f, seconds)
        strain = strain.towards(if (isPushing && left < 99) 1f else 0f, 8f, seconds)
        open = open.towards(if (isSpeaking) 0.35f + 0.65f * abs(sin(scene.time * 19)) else if (isBreathing) 0.3f else 0f, 24f, seconds)
        bubble = bubble.towards(if (isSpeaking) 1f else if (isTelling) 0.8f else 0f, 16f, seconds)
        poked = max(0f, poked - seconds * 1.6f)
        // Anywhere but at who pushes; until the lie is a small one
        val isSeeing = isBreathing || poked > 0 || nose < 45
        gaze.x = gaze.x.towards(if (isSeeing) 0.7f else -0.85f + 0.3f * sin(scene.time * 0.9f), 10f, seconds)
        gaze.y = gaze.y.towards(if (isSeeing) 0.15f else -0.55f, 10f, seconds)
        fly(seconds)
    }

    private fun tell(seconds: Float) {
        telling += seconds
        if (isSpeaking) clack -= seconds
        if (isSpeaking && clack < 0) {
            clack = 0.16f
            play(Sound.CLICK, Scale.higher(Random.nextInt(6)))
        }
        if (telling > BREATH + long) {
            telling = -1f
            stop = left - between(20f, 34f)
            if (stop < 10) stop = 0f
        }
    }

    /** The bird backs away from the end; then there is a hand. */
    private fun fly(seconds: Float) {
        val perch = if (isHonest) face + 36 else min(tip(74f), tip(nose) - 30)
        val from = bird ?: perch
        val far = perch - from
        bird = if (far < 0 && !isHonest) perch else from.towards(perch, 14f, seconds)
        started = max(0f, started - seconds * 1.5f)
        lift = lift.towards(min(1f, max(abs(far) / 40 - 0.15f, 0f) + sin(started * PI.toFloat())), 12f, seconds)
        if (abs(far) > 8) side = if (far > 0) 1f else -1f else if (isHonest) side = -1f
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val lie = min(1f, nose / 100)
        workbench(scene.edges.right, scene.edges.bottom, tip(nose), lie, if (isSpeaking) 1f else 0f, glee)
        puppet(face, open, glee)
        nose(face, max(6f, tip(nose) - face), end, 1 - glee)
        twig(tip(52f), ((tip(nose) - tip(52f) - 12) / 40).coerceIn(0f, 1f))
        liar(face, strain * 2 + poked * 5 * sin(poked * 20), lie, gaze, open, glee)
        sweat(face, strain * (1 - glee))
        bird(bird ?: tip(74f), -10 + 43 * glee - lift * 26, side, lift)
        boast(face + 26, -82f, bubble, isSpeaking)
    }

    private companion object {
        /** How near its end the nose is taken: it is much thinner than a finger. */
        const val GRIP = 56f

        /** Seconds he takes to breathe in. */
        const val BREATH = 0.5f

        /** How far a finger that holds still may slip, and how far it has to move to be pushing again. */
        const val SLACK = 16f
        const val PUSH = 6f
    }
}
