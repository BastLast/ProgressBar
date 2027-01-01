package com.bastlast.progressbar.levels

import android.graphics.Camera
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.core.graphics.withMatrix
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * A duel: one card each. That of the fox is hidden under his paws; that of the player, this very screen, is face up, and
 * he will not play as long as he sees it. It is to be laid face down, as his. He then pushes his card forward as the bar
 * fills; turned up again, both are shown, and that of the player is worth one more.
 *
 * HARDCORE: three hands in a row against him, of any length. The phone buzzes at the end of each, and the card is to be
 * shown at once, or he has had a look at it. See CardHands.
 */
class CardGame : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val back: Scene by lazy { Scene(this, R.string.scene27, behind = true, step = ::step, draw = { fox.run { body() } }) }
    private val front: Scene by lazy { Scene(this, R.string.scene27, draw = { paint() }, touch = ::touch) }
    private val fox by lazy { CardFox(back) }
    private val hands by lazy { CardHands() }
    private var faceDown = false

    /** How far the screen is from facing the floor, in degrees, and how far the card has turned over, from 0 to 180. */
    private var lean = 180f
    private var turned = 0f

    /** Seconds since the win can be seen, and those spent waiting for it. */
    private var won = 0f
    private var waited = 0f

    /** Seconds his card is still seen, between two hands. */
    private var shown = 0f
    private val camera = Camera()
    private val slant = Matrix()
    private val mine by lazy { CardBack(front, WIDE, HIGH) }
    private val his by lazy { CardBack(front, HIS_WIDE, HIS_HIGH) }
    private val middle get() = minOf(front.edges.bottom - 64, 170f)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        back.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        front.takeNumber()
        front.keepScreenOn = true
        if (!isHard) every(50) { filled += if (faceDown) 3 else -3 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        faceDown = z < FACE_DOWN
        val weight = sqrt(x * x + y * y + z * z)
        if (weight > 0) {
            lean = Math.toDegrees(acos((-z / weight).coerceIn(-1f, 1f)).toDouble()).toFloat()
        }
    }

    /** Nobody sees a phone that faces the table: the win waits for it to be up again, but not for ever. */
    override val isWinSeen get() = filled < FULL || won > SCENE_S || waited > PATIENCE_S

    private fun step(seconds: Float) {
        val before = turned
        turned = turned.towards(((RISES - lean) / (RISES - LIES)).coerceIn(0f, 1f) * 180, 10f, seconds)
        if (before < 90 && turned >= 90) moan()
        shown = (shown - seconds).coerceAtLeast(0f)
        if (isHard && filled < FULL) playHands(seconds)
        if (filled == FULL) {
            if (won > 0 || lean > SEEN) won += seconds else waited += seconds
        }
        val played = if (isHard) filled * CardHands.COUNT / FULL.toFloat() % 1 else filled / FULL.toFloat()
        fox.step(seconds, seen = (1 - turned / 90).coerceIn(0f, 1f), pushes = if (won > 0) 1f else played, isShowing = won > 0.25f || shown > 0, creeps = if (isHard) hands.haste else 0f)
    }

    private fun playHands(seconds: Float) {
        val event = hands.step(seconds, faceDown, isUp = lean > SEEN)
        filled = (hands.share * FULL).toInt()
        when (event) {
            CardHands.Event.BUZZ -> {
                front.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                play(Sound.HINT)
            }
            CardHands.Event.TICK -> {
                front.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
                play(Sound.KNOCK, 1.6f, 0.4f)
            }
            CardHands.Event.SHOWN -> shown = SHOWN_S
            CardHands.Event.PEEKED -> {
                fox.hasThrown = true
                fall()
            }
            null -> Unit
        }
    }

    /** Two notes going down, for who is no longer looking. */
    private fun moan() {
        play(Sound.DROP, 1.26f)
        after(170) { play(Sound.DROP) }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE -> {
                fox.covered = finger.x.takeIf { abs(finger.x) < WIDE / 2 && abs(finger.y - middle) < HIGH / 2 }
                if (action == MotionEvent.ACTION_DOWN && fox.isOnHisCard(finger)) {
                    fox.tight = 1f
                    front.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> fox.covered = null
        }
    }

    private fun Canvas.paint() {
        drawRect(front.edges.left, front.toY(bar.bottom.toFloat()), front.edges.right, front.edges.bottom, front.solid(front.shade(0.09f)))
        // One less than the player has; in the hard version, one less again for each hand that is left
        val left = if (!isHard || filled == FULL) 0 else CardHands.COUNT - 1 - hands.won + if (shown > 0) 1 else 0
        val worth = (number.text.toString().toInt() - 1 - left).toString()
        fox.run { paws { card(HIS_WIDE, HIS_HIGH, fox.cardTurned, worth) } }
        // Higher over the table while it turns over, and a hop once it has won
        val lift = sin(turned * PI.toFloat() / 180) * 30 + sin((won / 0.35f).coerceAtMost(1f) * PI.toFloat()) * 14
        withTranslation(0f, middle - lift) { card(WIDE, HIGH, turned, number.text.toString()) }
    }

    /** From its face, 0, to its back, 180. */
    private fun Canvas.card(wide: Float, high: Float, turn: Float, worth: String) {
        camera.save()
        camera.setLocation(0f, 0f, -9f)
        camera.rotateX(turn)
        camera.getMatrix(slant)
        camera.restore()
        withMatrix(slant) {
            val round = high * 0.1f
            drawRoundRect(-wide / 2, -high / 2, wide / 2, high / 2, round, round, front.line(front.ground, 6f))
            drawRoundRect(-wide / 2, -high / 2, wide / 2, high / 2, round, round, front.solid(front.ink))
            if (turn < 90) face(wide, high, worth) else (if (wide == WIDE) mine else his).run { paint() }
        }
    }

    private fun Canvas.face(wide: Float, high: Float, worth: String) {
        if (wide == WIDE) number.foreground?.run { setBounds(-wide.toInt() / 2, -high.toInt() / 2, wide.toInt() / 2, high.toInt() / 2); draw(this@face) }
        drawText(worth, 0f, high * 0.24f, front.lettering(front.ground, high * 0.67f))
        for (half in 0..1) withRotation(180f * half) {
            drawText(worth, -wide / 2 + high * 0.15f, -high / 2 + high * 0.18f, front.lettering(front.ground, high * 0.125f))
            drawCircle(-wide / 2 + high * 0.15f, -high / 2 + high * 0.265f, high * 0.032f, front.solid(front.ground))
        }
    }

    private companion object {
        const val FACE_DOWN = -8.5f

        /** Between which slopes of the phone the card turns over, and from which one the screen is seen again. */
        const val RISES = 105f
        const val LIES = 30f
        const val SEEN = 75f
        const val WIDE = 186f
        const val HIGH = 118f
        const val HIS_WIDE = 122f
        const val HIS_HIGH = 70f
        const val SHOWN_S = 1f
        const val SCENE_S = 1.6f
        const val PATIENCE_S = 4f
    }
}
