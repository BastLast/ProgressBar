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
import kotlin.math.sin

/**
 * Sheep to be counted, eight by eight: a million is for tomorrow. But the 8 of the sign is held by a single nail: laid on
 * its side it is infinity, and then a single press will do.
 *
 * HARDCORE: there is a spring in the nail. The 8 has to be held down with a finger, and the sign pressed with another.
 */
class InfinityEight : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene88, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }

    /** How old each sheep on its way is; what is left of a press, and of the shake it gives to the 8. */
    private var flock = listOf<Float>()
    private var pressed = 0f
    private var shaken = 0f
    override val fuse = 15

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
    private var nextSheep = 0f

    private val isLying get() = abs(abs(if (isHard) angle else rest) % 180 - 90) < 35

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        show()
    }

    private fun touch(action: Int, finger: PointF) {
        if (rush > 0) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> if (isOnSign(finger)) {
                start = PointF(finger.x, finger.y)
                isOnEight = finger.x > EIGHT_X - EIGHT_GRIP
                isTurning = false
                angleBefore = angle
            }
            MotionEvent.ACTION_MOVE -> start?.let { turn(it, finger) }
            // Another finger, while the first one holds the 8
            MotionEvent.ACTION_POINTER_DOWN -> if (start != null && isOnEight && isOnSign(scene.another)) press()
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

    private fun isOnSign(finger: PointF) = abs(finger.x) < 116 && finger.y > 54 && finger.y < 190

    private fun turn(from: PointF, finger: PointF) {
        if (!isOnEight || !isTurning && hypot(finger.x - from.x, finger.y - from.y) < SLACK) {
            return
        }
        isTurning = true
        // Taken by its middle, it turns as a wheel rolling under the finger
        val turned = if (hypot(from.x - EIGHT_X, from.y - MIDDLE) < 18) (finger.x - from.x) * 0.9f else
            (direction(finger) - direction(from) + 540) % 360 - 180
        angle = angleBefore + turned
    }

    private fun direction(finger: PointF) = Math.toDegrees(atan2(finger.y - MIDDLE, finger.x - EIGHT_X).toDouble()).toFloat()

    /** Drawn to its side from far away: only close to upright does it stand up again. */
    private fun settle() {
        val quarters = Math.floorMod(angle.toInt(), 180)
        val upright = Math.floorDiv(angle.toInt(), 180) * 180f
        if (isHard) {
            // The spring, as soon as it is let go
            rest = Math.round(angle / 180) * 180f
            play(Sound.KNOCK, 1.4f, 0.4f)
            return
        }
        rest = when {
            abs(quarters - 90) < DRAWN -> upright + 90
            quarters < 90 -> upright
            else -> upright + 180
        }
        if (isLying) play(Sound.CLICK, 0.8f)
    }

    private fun press() {
        pressed = 1f
        shaken = if (isLying) 0f else 1f
        if (isLying) {
            countBefore = count
            rush = 0.001f
        } else {
            count += 8
            flock += 0f
            show()
        }
    }

    private fun show() {
        filled = if (count >= MILLION) FULL else (count.toLong() * FULL / MILLION).toInt()
    }

    private fun step(seconds: Float) {
        if (start == null && !(isHard && rush > 0)) angle = angle.towards(rest, 14f, seconds)
        if (rush > 0) {
            rush = (rush + seconds / RUSH_SECONDS).coerceAtMost(1f)
            count = if (rush == 1f) MILLION else countBefore + ((MILLION - countBefore) * rush * rush).toInt()
            nextSheep -= seconds
            if (nextSheep <= 0) {
                nextSheep = 0.06f
                flock += 0f
            }
            show()
        }
        pressed = (pressed - seconds * 6).coerceAtLeast(0f)
        shaken = (shaken - seconds * 1.6f).coerceAtLeast(0f)
        flock = flock.map { it + seconds }.filter { it < CROSSING }
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        meadow(scene.reach, scene.edges.right, scene.edges.bottom)
        write(if (rush == 1f) "∞" else "${figures.format(count)} / ${figures.format(MILLION)}", 104 - scene.reach, 44f, 23f, ink)
        signOfEight(angle + sin(shaken * 20) * shaken * 9, pressed)
        // They run along the bar, and leap over the number
        for (age in flock) {
            val x = -scene.edges.right - 30 + age / CROSSING * (scene.edges.right * 2 + 60)
            val over = (1 - abs(x) / 150).coerceAtLeast(0f)
            sheep(x, -24 - 128 * over * (2 - over) - if (over == 0f) abs(sin(age * 22)) * 4 else 0f, if (over > 0) x * 0.16f else 0f)
        }
    }

    private companion object {
        const val MILLION = 1_000_000
        const val EIGHT_GRIP = 60f
        const val SLACK = 12f
        const val DRAWN = 50
        const val RUSH_SECONDS = 0.8f
        const val CROSSING = 1.5f
        const val EIGHT_X = 44f
        const val MIDDLE = 118f
    }
}
