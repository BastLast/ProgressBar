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
 * A game of cards for biscuits. Everybody keeps theirs face down, but for the player, whose card is this very screen:
 * the others lean over it and snigger. It is to be laid face down, as theirs. The card turns over as the phone does, and
 * the less they see of it, the less they laugh; no finger turns it. The biscuits are won once the phone is up again.
 *
 * HARDCORE: three hands, of any length. The phone buzzes at the end of each, and the card is to be shown at once: a mouse
 * steals those left too long. See CardGameHard.kt.
 */
class CardGame : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val back: Scene by lazy { Scene(this, R.string.scene27, behind = true, step = ::step, draw = { players.run { heads() } }) }
    private val front: Scene by lazy { Scene(this, R.string.scene27, draw = { paint() }, touch = ::touch) }
    private val players by lazy { CardPlayers(back, front) }
    private var faceDown = false

    /** How far the screen is from facing the floor, in degrees. */
    private var lean = 180f

    /** How far the card has turned over, from 0 to 180. */
    private var turned = 0f
    private val hands by lazy { CardHands() }

    /** How far out the mouse is: it shows itself at first. */
    private var thief = 1f
    private val camera = Camera()
    private val slant = Matrix()

    /** Seconds since the biscuits are won, once that can be seen, and those spent waiting for it. */
    private var won = 0f
    private var waited = 0f

    private val middle get() = minOf(front.edges.bottom - 80, 150f)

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
        if (isHard && filled < FULL) playHands(seconds)
        if (filled == FULL) {
            if (won > 0 || lean > SEEN) won += seconds else waited += seconds
        }
        players.step(seconds, seen = (1 - turned / 90).coerceIn(0f, 1f), filled / FULL.toFloat(), won)
    }

    private fun playHands(seconds: Float) {
        thief = thief.towards(if (back.time < SHOWN_S) 0.5f else turned / 180, 8f, seconds)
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
            CardHands.Event.STOLEN -> fall()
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
                val isOnCard = abs(finger.x) < WIDE / 2 && abs(finger.y - middle) < HIGH / 2
                players.covered = if (isOnCard) finger.x else null
                if (action == MotionEvent.ACTION_DOWN && !isOnCard && players.touch(finger)) {
                    front.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> players.covered = null
        }
    }

    private fun Canvas.paint() {
        players.run { table(front.toY(bar.bottom.toFloat())) }
        val angle = turned * PI.toFloat() / 180
        // Higher over the table while it turns over, and a hop once it has won
        val hop = sin((won / 0.35f).coerceAtMost(1f) * PI.toFloat()) * 14
        val lift = sin(angle) * 34 + hop
        drawOval(-WIDE / 2 + lift / 2, middle + HIGH / 2 - 12, WIDE / 2 - lift / 2, middle + HIGH / 2 + 7, front.solid(front.ground.faded(0.5f)))
        camera.save()
        camera.setLocation(0f, 0f, -9f)
        camera.rotateX(turned)
        camera.getMatrix(slant)
        camera.restore()
        withTranslation(0f, middle - lift) {
            withMatrix(slant) { if (turned < 90) face() else players.run { cardBack(WIDE, HIGH) } }
        }
        if (isHard) {
            hands(front)
            thief(front, WIDE / 2 + 46, front.edges.bottom, WIDE / 2 - 6, if (won > 0) 0f else thief)
        }
        players.run { biscuits(middle) }
    }

    private fun Canvas.face() {
        players.run { cardPaper(WIDE, HIGH) }
        // The falls crack the whole card
        number.foreground?.run { setBounds(-WIDE.toInt() / 2, -HIGH.toInt() / 2, WIDE.toInt() / 2, HIGH.toInt() / 2); draw(this@face) }
        drawText(number.text.toString(), 0f, 33f, front.lettering(front.ground, 92f))
        for (half in 0..1) withRotation(180f * half) {
            drawText(number.text.toString(), -WIDE / 2 + 20, -HIGH / 2 + 25, front.lettering(front.ground, 17f))
            drawCircle(-WIDE / 2 + 20, -HIGH / 2 + 37, 4.5f, front.solid(front.ground))
        }
    }

    internal companion object {
        private const val FACE_DOWN = -8.5f

        /** Between which slopes of the phone the card turns over, and from which one the screen is seen again. */
        private const val RISES = 105f
        private const val LIES = 30f
        private const val SEEN = 75f
        const val WIDE = 212f
        const val HIGH = 138f
        private const val SHOWN_S = 1.5f
        private const val SCENE_S = 1.3f
        private const val PATIENCE_S = 4f
    }
}
