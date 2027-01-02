package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

/**
 * The button is stuck, already pressed, in the throat of the robot that holds the bar: pull it up, then press. It gets
 * stuck again, once.
 *
 * HARDCORE: more often, and it has to be pulled the way the robot leans its head; left alone, it is swallowed again.
 */
class StuckButton : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene98, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How its head leans, in degrees, and how it is going to; seconds the button has been out. */
    private var lean = 0f
    private var leans = 0f

    @VisibleForTesting
    internal val way get() = leans
    private var outFor = 0f
    private var start = PointF()

    /** What makes its eyes what they are: where the finger is, how relieved it is, from 0 to 1, and how hard it coughs. */
    private var finger: PointF? = null
    private var relief = 0f
    private var cough = 0f

    /** How far the button stands out of its housing. */
    private var lift = 0f
    private var drawnLift = 0f
    @VisibleForTesting
    internal var up = false
        private set
    private var from: Float? = null

    /** The finger that pulled it out has to leave before it can press. */
    private var pulling = false
    private var tries = 0
    private var jolt = 0f
    private var clue = 0f

    override val fuse = 25

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        this.finger = finger.takeIf { action != MotionEvent.ACTION_UP && action != MotionEvent.ACTION_CANCEL }?.let { PointF(it.x, it.y) }
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.x) < HOUSE_X + 20 && abs(finger.y - Y) < HOUSE_Y + 34) {
                from = finger.y
                start.set(finger)
                if (up) press() else pulling = false
            }
            MotionEvent.ACTION_MOVE -> from?.let { if (!up) pull(along(finger)) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (from != null && !up && !pulling && action == MotionEvent.ACTION_UP) resist()
                from = null
                pulling = false
                if (!up) lift = 0f
            }
        }
    }

    /** How far it is pulled its own way; straight up, unless the head leans. */
    private fun along(finger: PointF): Float {
        if (leans == 0f) return start.y - finger.y
        val turn = leans * PI.toFloat() / 180
        val (x, y) = finger.x - start.x to finger.y - start.y
        val pulled = x * sin(turn) - y * cos(turn)
        // Pulled askew, it jams
        return if (abs(x * cos(turn) + y * sin(turn)) > pulled * ASKEW) 0f else pulled
    }

    private fun press() {
        up = false
        lift = 0f
        // The rest of this touch is neither a pull nor a try
        from = null
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        filled += hard(FULL / 2, FULL / 5)
        if (isHard) leans = listOf(-TURNED, 0f, TURNED).filter { it != leans }.random()
    }

    private fun pull(distance: Float) {
        if (distance < 8) {
            return
        }
        pulling = true
        lift = ((distance - 8) * 0.7f).coerceIn(0f, HEIGHT)
        if (lift > HEIGHT * 0.65f) {
            up = true
            outFor = 0f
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
        cough = cough.towards(if (beat > -0.25f && !up && from == null) 1f else 0f, 14f, seconds)
        relief = relief.towards(if (up || filled == FULL) 1f else 0f, 10f, seconds)
        lean = lean.towards(leans, 9f, seconds)
        // Not under the finger that holds it
        if (isHard && up && from == null) swallow(seconds)
        // What it holds trembles with it
        bar.translationY = (sin(scene.time * 38) * cough * 2.2f - if (filled == FULL) 7 else 0) * scene.unit
    }

    private fun swallow(seconds: Float) {
        outFor += seconds
        // It trembles, then it goes
        if (outFor > SINKS_AFTER / 2) lift = HEIGHT + sin(scene.time * 60) * 2.4f
        if (outFor > SINKS_AFTER) {
            up = false
            lift = 0f
            from = null
            play(Sound.PRESS, 0.6f)
        }
    }

    private fun Canvas.paint() {
        body()
        withTranslation(sin(jolt * 40) * jolt * 6, Y) {
            withRotation(lean + sin(scene.time * 1.6f) * 1.2f + sin(scene.time * 40) * cough * 1.5f) { head() }
        }
        hands()
        arrow()
    }

    /** Its arms go up to the bar. */
    private fun Canvas.body() {
        val iron = scene.shade(0.3f)
        part(scene, through(-46f, 196f, 46f, 196f, 96f, 250f, -96f, 250f), iron, 10f, 0f)
        for (side in listOf(-1, 1)) {
            val arm = from(side * 78f, 226f) { cubicTo(side * 150f, 236f, side * 206f, 170f, side * ARMS, 6f) }
            drawPath(arm, scene.line(iron, 17f))
            // Its joints
            for ((x, y) in listOf(137f to 214f, 184f to 148f, 206f to 74f)) drawCircle(side * x, y, 4f, scene.solid(scene.shade(0.6f)))
        }
        drawRoundRect(-26f, 180f, 26f, 206f, 6f, 6f, scene.solid(scene.shade(0.45f)))
    }

    private fun Canvas.hands() {
        val held = bar.translationY / scene.unit
        for (side in listOf(-1, 1)) withTranslation(side * ARMS, held) {
            drawRoundRect(-17f, -14f, 17f, 15f, 9f, 9f, scene.solid(scene.ground))
            for (claw in listOf(-8f, 8f)) drawLine(claw, -8f, claw, 9f, scene.line(scene.shade(0.6f), 11f))
        }
    }

    /** Seen from the middle of its mouth, which is the housing of the button. */
    private fun Canvas.head() {
        for (side in listOf(-1, 1)) drawRoundRect(side * 112f - 9, -34f, side * 112f + 9, 18f, 6f, 6f, scene.solid(scene.shade(0.45f)))
        part(scene, through(-104f, -96f, 104f, -96f, 104f, 62f, -104f, 62f), scene.shade(0.3f), 16f)
        for (side in listOf(-1, 1)) eye(side)
        // The housing, then its well, which the button fills when it is down
        val (wide, high) = HOUSE_X to HOUSE_Y
        drawRoundRect(-wide, -high, wide, high, 26f, 26f, scene.solid(scene.ground))
        drawRoundRect(-wide, -high, wide, high, 26f, 26f, scene.line(scene.shade(0.6f), 4f))
        button()
    }

    /** They water when it coughs, look at the finger that helps, and smile once it breathes. */
    private fun Canvas.eye(side: Int) = withTranslation(side * 44f, -75f) {
        if (relief > 0.5f) {
            drawPath(from(-13f, 5f) { quadTo(0f, -16f, 13f, 5f) }, scene.line(scene.ink, 6f))
            return@withTranslation
        }
        if (cough > 0.5f || jolt > 0.3f) {
            drawPath(through(side * -10f, -9f, side * 8f, 0f, side * -10f, 9f, isClosed = false), scene.line(scene.ink, 5.5f))
            return@withTranslation
        }
        drawCircle(0f, 0f, 15f, scene.solid(scene.ink))
        val look = finger
        val x = if (look != null) ((look.x - side * 44f) / 18).coerceIn(-6f, 6f) else -side * 3f
        val y = if (look != null) ((look.y - Y + 75) / 18).coerceIn(-6f, 6f) else 6f
        if (scene.time % 4.1f > 0.14f) drawCircle(x, y, 6.5f, scene.solid(scene.ground)) else drawRect(-16f, -16f, 16f, 11f, scene.solid(scene.shade(0.3f)))
        // Worried
        drawLine(side * -12f, -22f, side * 13f, -15f, scene.line(scene.ink, 4.5f))
    }

    private fun Canvas.button() {
        val out = drawnLift / HEIGHT
        val top = -drawnLift
        // Its side, only seen when it stands out: thickness is told by shape, not by shade
        if (out > 0.02f) {
            drawRoundRect(-KEY_X, top - KEY_Y, KEY_X, KEY_Y, 17f, 17f, scene.solid(scene.shade(0.5f)))
        }
        val face = ColorUtils.blendARGB(scene.fill, scene.ground, 0.42f * (1 - out.coerceAtMost(1f)))
        if (out > 0.02f) {
            drawRoundRect(-KEY_X, top - KEY_Y, KEY_X, top + KEY_Y, 17f, 17f, scene.line(scene.ground, 5f))
        }
        drawRoundRect(-KEY_X, top - KEY_Y, KEY_X, top + KEY_Y, 17f, 17f, scene.solid(face))
        drawLine(-8f, top, 8f, top, scene.line(scene.onFill, 5f))
        drawLine(0f, top - 8, 0f, top + 8, scene.line(scene.onFill, 5f))
    }

    private fun Canvas.arrow() {
        if (clue > 0.02f) {
            val rise = scene.time % 1.4f / 1.4f
            val y = Y - HOUSE_Y - 16 - rise * 12
            val arrow = through(-15f, y, 0f, y - 13, 15f, y, isClosed = false)
            drawPath(arrow, scene.line(scene.ground.faded(clue * sin(rise * PI.toFloat())), 13f))
            drawPath(arrow, scene.line(scene.ink.faded(clue * sin(rise * PI.toFloat())), 6f))
        }
    }

    private companion object {
        const val Y = 128f
        const val HOUSE_X = 80f
        const val HOUSE_Y = 48f
        const val KEY_X = 62f
        const val KEY_Y = 32f
        const val HEIGHT = 30f
        /** Where it holds the bar. */
        const val ARMS = 214f

        /** How far its head leans in the hard version, in degrees, how askew it may be pulled, and what it waits. */
        const val TURNED = 42f
        const val ASKEW = 0.55f
        const val SINKS_AFTER = 1.1f
        const val NUDGE_EVERY = 3.5f
        const val NUDGE_SECONDS = 0.3f
    }
}
