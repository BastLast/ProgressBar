package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.View
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.sin
import kotlin.random.Random

/**
 * Swipe to the right: the ball rolls along the bar, which is a bowling lane, into the first skittle, and comes back for the
 * next one.
 *
 * HARDCORE: only one skittle at a time, at either end of the lane. The wrong way is a fall.
 */
class RollingBall : SwipeLevel() {
    private val scene: Scene by lazy { Scene(this, R.string.scene4, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }
    override val fuse = 25

    /** Which end the ball waits at, and where it will after this roll. */
    @androidx.annotation.VisibleForTesting
    internal var side = -1f
        private set
    private var next = -1f
    private var x = Float.NaN
    private var turn = 0f

    /** Seconds since it was sent, and how far along it hits. */
    private var rolling = Float.NaN
    private var goal = 0f
    private var hasHit = true

    /** Seconds since each skittle was hit, or since it stands again, below 0. */
    private val hit = FloatArray(SKITTLES) { -1f }
    private var knocked = 0
    private var shock = 9f
    private var shockX = 0f

    /** Whether the ball waits for a finger. */
    @androidx.annotation.VisibleForTesting
    internal val isReady get() = rolling.isNaN()
    private val start get() = scene.reach - 34

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        findViewById<View>(R.id.level).doOnLayout { bar.translationY = LANE * scene.unit }
    }

    override fun swiped(toTheRight: Boolean) {
        if (isHard && !isReady) return
        if (toTheRight != side < 0) {
            fail()
            return
        }
        // In a hurry, the one before is down already
        if (!hasHit) strike()
        filled += hard(20, 13)
        goal = if (isHard) -side * (start - 22) else place(knocked) - 40
        rolling = 0f
        hasHit = false
        if (isHard) next = if (Random.nextBoolean()) -1f else 1f
    }

    private fun place(skittle: Int) = start - (SKITTLES - 1 - skittle) * APART

    private fun strike() {
        hasHit = true
        if (isHard) hit[0] = 0f else if (knocked < SKITTLES) hit[knocked++] = 0f
        shock = 0f
        shockX = goal + 24 * -side
        play(Sound.KNOCK)
        scene.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
    }

    private fun step(seconds: Float) {
        if (x.isNaN()) x = side * start
        val before = x
        shock += seconds
        if (!rolling.isNaN()) {
            rolling += seconds
            if (rolling >= OUT && !hasHit) strike()
            val way = -side * start
            x = when {
                rolling < OUT -> side * start + (goal - side * start) * rolling / OUT
                // Back where it came from, or on to where the skittle was
                else -> goal + ((if (next == side) side * start else way) - goal) * ((rolling - OUT) / BACK).coerceAtMost(1f).let { 1 - (1 - it) * (1 - it) }
            }
            if (rolling > OUT + BACK) {
                rolling = Float.NaN
                side = next
                if (isHard) hit[0] = -RISING
            }
        } else {
            // It rocks, eager to go, and follows the finger a little
            val eager = -side * max(0f, sin(scene.time * 3)) * 5
            x = x.towards(side * start + eager + (pull * 0.12f).coerceIn(-14f, 22f), 14f, seconds)
        }
        turn += (x - before) / RADIUS * 180 / PI.toFloat()
        for (one in hit.indices) if (hit[one] >= 0 || hit[one] < -1) hit[one] = (hit[one] + seconds).let { if (hit[one] < -1 && it >= -1) -1f else it }
        // After a mistake they all stand up again
        if (!isHard && filled == 0 && knocked > 0 && hasHit) {
            knocked = 0
            hit.fill(-RISING)
        }
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        lane(scene.reach, LANE, -side)
        val top = LANE - 9
        for (one in 0 until hard(SKITTLES, 1)) {
            val age = hit[one]
            val stands = if (isHard) -side * start else place(one)
            val fear = if (!rolling.isNaN() && !hasHit) 1f else 0f
            if (age < 0) {
                val rise = if (age < -1) 1 - (-1 - age) / (RISING - 1) else 1f
                at(stands, top, high = rise) { skittle(0f, 0f, 1f, sin(time * 2 + one) * 2, if (x > stands) 1f else -1f, fear, 1f) }
            } else if (age < 0.7f) {
                // Up in the air, turning over and over
                val fly = -side
                skittle(stands + fly * age * 190, top - age * 330 + age * age * 560, 1f, fly * age * 620, 0f, 1f, 1 - max(0f, age - 0.35f) * 2.9f)
            }
        }
        bowl(x, top - RADIUS, RADIUS, turn)
        if (shock < 0.25f) shock(shockX, top - 26, shock)
    }

    private companion object {
        /** How far under its usual place the bar is. */
        const val LANE = 54f
        const val SKITTLES = 5
        const val APART = 34f
        const val RADIUS = 23f

        /** Seconds to go, and to come back. */
        const val OUT = 0.17f
        const val BACK = 0.26f

        /** From there to -1, a skittle stands up. */
        const val RISING = 1.25f
    }
}
