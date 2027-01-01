package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import java.text.NumberFormat
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot

/**
 * An 8 that cannot sleep counts sheep, eight by eight: a million is for tomorrow. Laid on its side, it is asleep, and
 * it is infinity: then a single press will do.
 *
 * HARDCORE: it sleeps badly, and is soon up again. It has to be laid down three times, for a thousand, a million, then
 * all of them.
 */
class InfinityEight : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene88, behind = true, step = ::step, draw = { bedroom.draw(this) }, touch = ::touch) }
    private val bedroom by lazy { Bedroom(scene) }
    override val fuse = 25

    /** The thousands are told apart as in the language of the player. */
    private val figures by lazy { NumberFormat.getIntegerInstance(resources.configuration.locales[0]) }
    private var count = 0

    /** How far the 8 is turned, where it goes back to, and where the finger took it. */
    private var angle = 0f
    private var rest = 0f
    private var start: PointF? = null
    private var isOnEight = false
    private var angleBefore = 0f
    private var isTurning = false

    /** The press of somebody asleep, from 0 to 1, and how many sheep there are at the end of it. */
    private var rush = 0f
    private var countBefore = 0
    private var goal = MILLION
    private var nextSheep = 0f

    /** In the HARDCORE mode: how many times it slept enough, and for how long it has been lying. */
    private var naps = 0
    private var asleep = 0f

    private val isLying get() = abs(rest) % 180 == 90f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        show()
    }

    private fun touch(action: Int, finger: PointF) {
        if (rush > 0) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> if (Bedroom.contains(finger)) {
                start = PointF(finger.x, finger.y)
                isOnEight = finger.x > Bedroom.EIGHT_X - EIGHT_GRIP
                isTurning = false
                angleBefore = angle
            }
            MotionEvent.ACTION_MOVE -> start?.let { turn(it, finger) }
            MotionEvent.ACTION_UP -> if (start != null) {
                start = null
                if (isTurning) settle() else press()
            }
            MotionEvent.ACTION_CANCEL -> {
                start = null
                settle()
            }
        }
    }

    private fun turn(from: PointF, finger: PointF) {
        if (!isOnEight || !isTurning && hypot(finger.x - from.x, finger.y - from.y) < SLACK) {
            return
        }
        isTurning = true
        // Taken by its middle, it turns as a wheel rolling under the finger
        val turned = if (hypot(from.x - Bedroom.EIGHT_X, from.y - Bedroom.MIDDLE) < 18) (finger.x - from.x) * 0.9f else
            (direction(finger) - direction(from) + 540) % 360 - 180
        angle = angleBefore + turned
    }

    private fun direction(finger: PointF) = Math.toDegrees(atan2(finger.y - Bedroom.MIDDLE, finger.x - Bedroom.EIGHT_X).toDouble()).toFloat()

    /** Drawn to its side from far away: only close to upright does it stand up again. */
    private fun settle() {
        val quarters = Math.floorMod(angle.toInt(), 180)
        val upright = Math.floorDiv(angle.toInt(), 180) * 180f
        rest = when {
            abs(quarters - 90) < DRAWN -> upright + 90
            quarters < 90 -> upright
            else -> upright + 180
        }
        asleep = 0f
        if (isLying) play(Sound.CLICK, 0.8f)
    }

    private fun press() {
        bedroom.press()
        if (isLying) {
            countBefore = count
            goal = if (isHard && naps == 0) THOUSAND else MILLION
            rush = 0.001f
        } else {
            count += 8
            bedroom.leap()
            show()
        }
    }

    /** In the HARDCORE mode, each nap is a third of the bar: a few sheep are worth nothing there. */
    private fun show() {
        bedroom.score = if (naps == 2 && rush == 1f) "∞" else "${figures.format(count)} / ${figures.format(MILLION)}"
        filled = when {
            isHard -> ((naps + rush) * FULL / 3).toInt()
            count >= MILLION -> FULL
            else -> (count.toLong() * FULL / MILLION).toInt()
        }
    }

    private fun step(seconds: Float) {
        if (start == null) angle = angle.towards(rest, 14f, seconds)
        if (rush > 0) {
            rush = (rush + seconds / RUSH_SECONDS).coerceAtMost(1f)
            count = countBefore + ((goal - countBefore) * rush * rush).toInt()
            if (rush == 1f) count = goal
            nextSheep -= seconds
            if (nextSheep <= 0) {
                nextSheep = 0.06f
                bedroom.leap()
            }
            show()
            if (rush == 1f && isHard && naps < 2) {
                naps++
                rush = 0f
                wake()
            }
        } else if (isHard && isLying && start == null) {
            asleep += seconds
            if (asleep > NAP_SECONDS) wake()
        }
        bedroom.live(seconds, angle, isLying && !isTurning, start != null, isWaking = isHard && asleep > NAP_SECONDS * 0.6f && rush == 0f)
    }

    private fun wake() {
        rest = Math.round(rest / 180) * 180f
        asleep = 0f
        play(Sound.KNOCK, 1.4f, 0.4f)
    }

    private companion object {
        const val MILLION = 1_000_000
        const val THOUSAND = 1_000
        const val EIGHT_GRIP = 60f
        const val SLACK = 12f
        const val DRAWN = 50
        const val RUSH_SECONDS = 0.8f
        const val NAP_SECONDS = 1.2f
    }
}
