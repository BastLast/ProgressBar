package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.core.graphics.ColorUtils
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** The button is stuck, already pressed: pull it up, then press. It gets stuck again, once. */
class StuckButton : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene98, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How far the button stands out of its housing. */
    private var lift = 0f
    private var drawnLift = 0f
    private var up = false
    private var from: Float? = null

    /** The finger that pulled it out has to leave before it can press. */
    private var pulling = false
    private var tries = 0
    private var jolt = 0f
    private var clue = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.x) < HOUSE_X + 20 && abs(finger.y - Y) < HOUSE_Y + 34) {
                from = finger.y
                if (up) press() else pulling = false
            }
            MotionEvent.ACTION_MOVE -> from?.let { if (!up) pull(it - finger.y) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (from != null && !up && !pulling && action == MotionEvent.ACTION_UP) resist()
                from = null
                pulling = false
                if (!up) lift = 0f
            }
        }
    }

    private fun press() {
        up = false
        lift = 0f
        // The rest of this touch is neither a pull nor a try
        from = null
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        filled += FULL / 2
    }

    private fun pull(distance: Float) {
        if (distance < 8) {
            return
        }
        pulling = true
        lift = ((distance - 8) * 0.4f).coerceIn(0f, HEIGHT)
        if (lift > HEIGHT * 0.65f) {
            up = true
            lift = HEIGHT
            tries = 0
            play(Sound.CLICK)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        }
    }

    private fun resist() {
        tries++
        jolt = 1f
        shake()
    }

    private fun step(seconds: Float) {
        jolt = (jolt - seconds * 3).coerceAtLeast(0f)
        clue = clue.towards(if (tries > 2 && !up) 1f else 0f, 5f, seconds)
        // Now and then it tries to come out
        val beat = scene.time % NUDGE_EVERY - (NUDGE_EVERY - NUDGE_SECONDS)
        val nudge = if (!up && from == null && beat > 0) sin(beat / NUDGE_SECONDS * PI.toFloat()) * 6 else 0f
        drawnLift = drawnLift.towards(lift + nudge, 30f, seconds)
    }

    private fun Canvas.paint() {
        val shaken = sin(jolt * 40) * jolt * 6
        val left = -HOUSE_X + shaken
        // The housing, then its well, which the button fills when it is down
        drawRoundRect(left, Y - HOUSE_Y, left + 2 * HOUSE_X, Y + HOUSE_Y, 26f, 26f, scene.solid(scene.track))
        drawRoundRect(left, Y - HOUSE_Y, left + 2 * HOUSE_X, Y + HOUSE_Y, 26f, 26f, scene.line(scene.shade(0.6f), 4f))
        drawRoundRect(-KEY_X - 5 + shaken, Y - KEY_Y - 5, KEY_X + 5 + shaken, Y + KEY_Y + 5, 21f, 21f, scene.line(scene.ground, 6f))

        val out = drawnLift / HEIGHT
        val top = Y - drawnLift
        // Its side, only seen when it stands out: thickness is told by shape, not by shade
        if (out > 0.02f) {
            drawRoundRect(-KEY_X, top - KEY_Y, KEY_X, Y + KEY_Y, 17f, 17f, scene.solid(scene.shade(0.5f)))
        }
        val face = ColorUtils.blendARGB(scene.fill, scene.ground, 0.42f * (1 - out.coerceAtMost(1f)))
        if (out > 0.02f) {
            drawRoundRect(-KEY_X, top - KEY_Y, KEY_X, top + KEY_Y, 17f, 17f, scene.line(scene.ground, 5f))
        }
        drawRoundRect(-KEY_X, top - KEY_Y, KEY_X, top + KEY_Y, 17f, 17f, scene.solid(face))
        drawText("+", 0f, top + 10, scene.lettering(scene.onFill, 30f))

        if (clue > 0.02f) {
            val rise = scene.time % 1.4f / 1.4f
            val y = Y - HOUSE_Y - 16 - rise * 12
            drawPath(Path().apply {
                moveTo(-15f, y)
                lineTo(0f, y - 13)
                lineTo(15f, y)
            }, scene.line(scene.ink.faded(clue * sin(rise * PI.toFloat())), 6f))
        }
    }

    private companion object {
        const val Y = 128f
        const val HOUSE_X = 80f
        const val HOUSE_Y = 48f
        const val KEY_X = 62f
        const val KEY_Y = 32f
        const val HEIGHT = 30f
        const val NUDGE_EVERY = 3.5f
        const val NUDGE_SECONDS = 0.3f
    }
}
