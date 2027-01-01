package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.sqrt

/**
 * The bar is the rope of a circus, and it is a rubber band: pull it far, and let go. Not far enough, it fills a little
 * and empties at once. The acrobat who stands on it goes wherever it sends him.
 *
 * HARDCORE: three trapezes, one after the other, to be caught: each at its height, which the band tells on its poles.
 * See RubberBandHard.kt.
 */
class RubberBand : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene79, step = ::step, draw = { paint() }, touch = ::touch) }
    private val acrobat by lazy { Acrobat(scene) }

    @VisibleForTesting
    internal val trapezes by lazy { Trapezes() }

    /** Where the band is held along the bar, how far it is pulled, and how fast it comes back. */
    private var along = PERCH
    private var pulled = 0f
    private var speed = 0f
    private var grip: Float? = null
    private var wasFar = false

    private var amount = 0f
    private var untilTwang = 0.5f

    /** How high the acrobat is over the band, and how fast he goes up; not while he is on it. */
    private var above = 0f
    private var rise: Float? = null
    private var flown = 0f

    /** As high as he is to go: told once and for all when he is let go, however slow the phone is. */
    private var aim = 0f

    override val fuse = 30

    /** Until he is out of sight. */
    override val isWinSeen get() = filled < FULL || flown > FLIGHT_S || rise == null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    /** How far to pull, downwards or upwards: the edges of the screen belong to Android. */
    private fun farEnough() = min(scene.dp(FAR_DP), (if (pulled > 0) scene.edges.bottom else -scene.edges.top) - scene.dp(EDGE_DP))

    private fun strength() = (abs(pulled) / farEnough()).coerceAtMost(1f)

    private fun touch(action: Int, finger: PointF) {
        if (rise != null) return
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.y) < scene.dp(GRIP_DP)) {
                // Caught while it still swings, it starts again from its rest: small pulls must not add up
                grip = finger.y
                pulled = 0f
                speed = 0f
                hold(finger)
            } else {
                acrobat.fright = 1f
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                pulled = (finger.y - it).coerceIn(if (isHard) 0f else scene.edges.top, scene.edges.bottom)
                hold(finger)
            }
            MotionEvent.ACTION_UP -> if (grip != null) letGo()
            MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun hold(finger: PointF) {
        along = finger.x.coerceIn(-scene.reach + 60, scene.reach - 60)
        val isFar = strength() == 1f
        if (isFar && !wasFar && !isHard) bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        wasFar = isFar
    }

    private fun letGo() {
        grip = null
        untilTwang = TWANG_EVERY
        val strength = strength()
        if (strength <= TOUCHED) return
        flown = 0f
        play(Sound.DROP, 1.4f)
        if (isHard) {
            trapezes.waitForHim()
            // As high as it was pulled low
            aim = Trapezes.height(pulled)
            rise = sqrt(2 * GRAVITY * aim)
            return
        }
        rise = if (strength == 1f) SHOT else sqrt(2 * GRAVITY * strength * 75)
        if (strength == 1f) {
            amount = FULL.toFloat()
            filled = FULL
        } else {
            amount = strength * HIGHEST
            filled = amount.toInt()
        }
    }

    private fun step(seconds: Float) {
        acrobat.step(seconds)
        if (isHard) trapezes.step(seconds)
        fly(seconds)
        if (grip != null) {
            return
        }
        // In small steps, or a slow phone would make it swing wider and wider
        repeat(STEPS) {
            speed += (-pulled * STIFFNESS - speed * DAMPING) * seconds / STEPS
            pulled += speed * seconds / STEPS
        }
        if (rise == null) along = along.towards(PERCH, 3f, seconds)
        untilTwang -= seconds
        if (untilTwang <= 0) {
            untilTwang = TWANG_EVERY
            speed += TWANG
        }
        if (amount > 0 && amount < FULL && !isHard) {
            amount = (amount - EMPTYING * seconds).coerceAtLeast(0f)
            filled = amount.toInt()
        }
    }

    private fun fly(seconds: Float) {
        flown += seconds
        val before = rise ?: return
        if (isHard && trapezes.holds) {
            // He lets himself down once the trapeze has taken him along
            if (!trapezes.isSwinging) land()
            return
        }
        above += before * seconds
        rise = before - if (filled == FULL) 0f else GRAVITY * seconds
        if (isHard && before >= 0 && before - GRAVITY * seconds < 0) {
            if (trapezes.isCaught(along, aim)) {
                bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                play(Sound.CLICK)
                filled = trapezes.caught * FULL / Trapezes.COUNT
            } else {
                fall()
            }
        }
        if (above <= 0) {
            speed += 260
            land()
        }
    }

    private fun land() {
        above = 0f
        rise = null
        if (isHard) trapezes.goOn()
    }

    private fun Canvas.paint() {
        circus(scene, acrobat.life, isCheering = filled == FULL)
        val end = scene.reach - 8
        val isHeld = isHard && trapezes.holds
        val feetX = if (isHeld) trapezes.home else along
        val feetY = if (isHeld) trapezes.feet else pulled - above - scene.dp(7)
        spotlight(scene, feetX, feetY)
        if (isHard) trapezes.run { trapeze(scene) }
        val band = Path().apply {
            moveTo(-end, 0f)
            cubicTo((along - end) / 2, pulled * 0.5f, along - (along + end) * 0.3f, pulled, along, pulled)
            cubicTo(along + (end - along) * 0.3f, pulled, (along + end) / 2, pulled * 0.5f, end, 0f)
        }
        // Thinner as it is stretched
        val thickness = scene.dp(16) * (1 - 0.35f * strength())
        drawPath(band, scene.line(scene.ground, thickness + 10))
        drawPath(band, scene.line(scene.track, thickness))
        val share = if (isHard) filled.toFloat() else amount
        if (share > 0) {
            val measure = PathMeasure(band, false)
            val part = Path().also { measure.getSegment(0f, measure.length * share / FULL, it, true) }
            drawPath(part, scene.line(scene.fill, thickness))
        }
        for (side in listOf(-1, 1)) pole(scene, side * end)
        if (isHard) trapezes.run { marks(scene, pulled) }
        val pose = if (isHeld) Acrobat.Pose.HANG else if (rise != null) Acrobat.Pose.FLY else Acrobat.Pose.BALANCE
        withRotation(if (isHeld) trapezes.lean else 0f, feetX, scene.edges.top - Trapezes.HUNG) {
            acrobat.run { stand(feetX, feetY, pose, if (grip != null) strength() else 0f, if (filled == FULL && !isHard) flown * 540 else 0f) }
        }
    }

    internal companion object {
        private const val FAR_DP = 120
        private const val EDGE_DP = 48
        private const val GRIP_DP = 52
        private const val TOUCHED = 0.12f
        private const val HIGHEST = 70
        private const val EMPTYING = 60
        private const val STEPS = 4
        private const val STIFFNESS = 1_600f
        private const val DAMPING = 5f
        private const val TWANG = 420f
        private const val TWANG_EVERY = 3f

        /** Where he stands, away from the number. */
        const val PERCH = -175f
        private const val GRAVITY = 900f
        private const val SHOT = 620f
        private const val FLIGHT_S = 0.75f
    }
}
