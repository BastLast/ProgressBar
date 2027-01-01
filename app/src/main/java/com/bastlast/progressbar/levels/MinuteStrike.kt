package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.os.SystemClock
import android.view.View
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import java.util.TimeZone
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * The bar follows the seconds of the clock: press when the minute strikes. A little man walks along with them to the
 * bell of the clock tower, gets there just in time and lifts his mallet: it is for the player to have him strike. Too
 * early, his own blow knocks him over, and he sees stars for a moment.
 *
 * HARDCORE: it strikes every twenty seconds, but fog hides the clock for the last ones: they are to be counted. Too
 * early or too late is a fall.
 */
class MinuteStrike : Level(R.layout.clock) {
    private val scene: Scene by lazy { Scene(this, R.string.scene32, behind = true, step = ::step, draw = { paint() }) }
    private val clock: View by lazy { findViewById(R.id.time) }
    private val button: View by lazy { findViewById(R.id.button) }

    /** Where the man is, which way he looks, and how far he has walked. */
    private var x = Float.NaN
    private var face = 1f
    private var walked = 0f

    /** From 0 on the shoulder to 1 above the head; seconds since it came down, if it did, and on what. */
    private var lift = 0f
    private var struck: Float? = null
    private var isRung = false

    /** Seconds he is still dizzy, where that blow sent him, and how far he lies, from 0 to 1. */
    private var stars = 0f
    private var starsUntil = 0L
    private var sent = 0f
    private var fallen = 0f

    /** How far the fog is over the tower, in the HARDCORE mode. */
    private var fog = 0f
    private val crayon by lazy { Crayon(scene) }
    private val period by lazy { hard(MINUTE, 20) }
    override val hasFuse = false

    /** Whether the clock was seen for long enough to count from it, and then hidden. */
    private var isCounting = false
    private var wasHidden = false

    private val tower get() = scene.reach - 70
    private val bell get() = tower - 112

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Room for the button above the bar, which goes down
        findViewById<View>(R.id.controls).updateLayoutParams<ConstraintLayout.LayoutParams> {
            topToBottom = ConstraintLayout.LayoutParams.UNSET
            topToTop = ConstraintLayout.LayoutParams.PARENT_ID
        }
        scene.doOnLayout { bar.translationY = GROUND * scene.unit }
        every(100) { bar.setProgress(if (isHidden()) HIDDEN_FROM * FULL / period else if (strikes()) FULL else second() * FULL / period, true) }
    }

    override fun press(view: View) {
        if (stars > 0) return
        struck = 0f
        isRung = strikes()
        if (isRung) {
            // Out of the fog, he is there
            if (isHard) x = bell - 54
            filled = FULL
            return
        }
        if (isHard) {
            fall()
            return
        }
        stars = DIZZY
        starsUntil = SystemClock.uptimeMillis() + (DIZZY * 1_000).toLong()
        sent = maxOf(-scene.reach + 16, (if (x.isNaN()) 0f else x) - 60)
        shake()
    }

    private fun second(): Int = (System.currentTimeMillis() / 1_000 % period).toInt()

    /** One second more than what the clock shows, and one less: who misses it waits for a whole minute. */
    private fun strikes(): Boolean = second().let { it <= 1 || it >= period - 1 }

    /** Whether the fog is there, which lifts once it is too late. */
    private fun isHidden() = isHard && filled < FULL && second().let { it <= 1 || it >= HIDDEN_FROM }

    /** The fog lifts on a bell nobody rang: that is a fall, for who had the time to count. */
    private fun watchTheBell(isHidden: Boolean) {
        if (!isHidden && filled < FULL) {
            if (wasHidden && isCounting) fall()
            if (second() <= HIDDEN_FROM - 3) isCounting = true
        }
        wasHidden = isHidden
    }

    private fun step(seconds: Float) {
        // The hour is on the tower, and the button in the middle
        clock.place(tower, PANEL, 0.62f)
        button.place(0f, BUTTON, 1f)
        val isHidden = isHidden()
        if (isHard) watchTheBell(isHidden)
        // Its first wisps come before it
        fog = fog.towards(if (isHidden) 1f else if (isHard && second() >= HIDDEN_FROM - 2) 0.25f else 0f, if (filled == FULL) 12f else 3f, seconds)
        clock.alpha = if (fog > 0.6f) 0f else 1f
        val now = if (isHidden) HIDDEN_FROM else second()
        val ready = bell - 54
        // By the clock, as the minute is: on a phone that lags, they would outlast the bell
        stars = ((starsUntil - SystemClock.uptimeMillis()) / 1_000f).coerceAtLeast(0f)
        button.alpha = if (stars > 0) 0.35f else 1f
        fallen = fallen.towards(if (stars > 0.5f) 1f else 0f, 12f, seconds)
        // He gets there when it is time, and not before
        val start = -scene.reach + 16
        val goal = if (stars > 0) sent else if (strikes() && !isHidden) ready else start + (ready - start) * now / (period - 1)
        if (x.isNaN()) x = goal
        val before = x
        // A step each second, and running when he has to start again
        x = if (stars == 0f && goal < x - 30) maxOf(goal, x - 620 * seconds) else x.towards(goal, 7f, seconds)
        walked += abs(x - before)
        face = face.towards(if (stars == 0f && goal < x - 30) -1f else 1f, 16f, seconds)
        lift = lift.towards(if (stars > 0) 0f else if (strikes() && !isHidden) 1f else ((now - period + 6) / 5f).coerceIn(0f, 0.9f), 6f, seconds)
        struck = struck?.plus(seconds)?.takeIf { it < 0.9f || filled == FULL }
    }

    /** The middle of a view, in the drawing. */
    private fun View.place(x: Float, y: Float, size: Float) {
        val controls = this@MinuteStrike.findViewById<View>(R.id.controls)
        val row = parent as View
        val unit = scene.unit
        translationX = bar.left + bar.width / 2f + x * unit - controls.left - row.left - left - width / 2f
        translationY = bar.top + bar.height / 2f + y * unit - controls.top - row.top - top - height / 2f
        val fit = if (size == 1f) 1f else min(size, 112 * unit / width.coerceAtLeast(1))
        scaleX = fit
        scaleY = fit
    }

    private fun Canvas.paint() {
        bell()
        tower()
        withTranslation(x, FEET) {
            scale(if (abs(face) < 0.25f) 0.25f else face, 1f)
            if (fallen > 0.5f) for (index in 0..2) {
                val turn = scene.time * 5 + index * 2 * PI.toFloat() / 3
                drawCircle(-56 + 24 * cos(turn), -34 + 7 * sin(turn), 3.5f, scene.solid(scene.fill))
            }
            translate(0f, -8 * fallen)
            rotate(-82 * fallen)
            man()
        }
        if (fog > 0.01f) crayon.run {
            canvas = this@paint
            fog(bell - 40, tower + 74, fog)
        }
        if (isRung) struck?.let { rings(it) }
    }

    private fun Canvas.tower() = withTranslation(tower, 0f) {
        val stone = scene.shade(0.3f)
        part(scene, through(-58f, 58f, 58f, 58f, 64f, FEET, -64f, FEET), stone)
        part(scene, through(-66f, 18f, 66f, 18f, 66f, 62f, -66f, 62f), stone)
        part(scene, through(-52f, -62f, 52f, -62f, 52f, 14f, -52f, 14f), stone)
        part(scene, through(-62f, -66f, 62f, -66f, 0f, -112f), scene.fill)
        drawLine(0f, -114f, 0f, -130f, scene.line(scene.shade(0.6f), 3.5f))
        drawCircle(0f, -133f, 5f, scene.solid(scene.shade(0.6f)))
        drawRoundRect(-60f, PANEL - 15, 60f, PANEL + 15, 5f, 5f, scene.solid(scene.ground))
        // Its door
        drawPath(from(-15f, FEET) {
            lineTo(-15f, 104f)
            cubicTo(-15f, 84f, 15f, 84f, 15f, 104f)
            lineTo(15f, FEET)
            close()
        }, scene.solid(scene.ground))
        withTranslation(0f, DIAL) { dial() }
    }

    private fun Canvas.dial() {
        drawCircle(0f, 0f, 33f, scene.solid(scene.ground))
        drawCircle(0f, 0f, 29f, scene.solid(scene.ink))
        for (hour in 0 until 12) {
            val at = hour * PI.toFloat() / 6
            drawLine(25 * sin(at), 25 * cos(at), 22 * sin(at), 22 * cos(at), scene.line(scene.ground, if (hour % 3 == 0) 3.4f else 1.8f))
        }
        val millis = System.currentTimeMillis()
        val now = ((millis + TimeZone.getDefault().getOffset(millis)) / 1_000 % 43_200).toInt()
        hand(now / 43_200f, 13f, 4.4f, scene.ground)
        hand(now / 60 / 60f, 20f, 3.4f, scene.ground)
        hand(now % MINUTE / 60f, 23f, 2.4f, if (scene.fill == scene.ink) scene.shade(0.45f) else if (scene.isInkDark) scene.ground else scene.fill)
        drawCircle(0f, 0f, 3.4f, scene.solid(scene.ground))
    }

    private fun Canvas.hand(turn: Float, long: Float, width: Float, colour: Int) =
        withRotation(turn * 360) { drawLine(0f, 0f, 0f, -long, scene.line(colour, width)) }

    /** It hangs from the tower, and quivers when it is time. */
    private fun Canvas.bell() {
        drawPath(from(tower - 60, 46f) { lineTo(bell, 46f) }, scene.line(scene.shade(0.3f), 7f))
        drawLine(tower - 60, 76f, tower - 84, 48f, scene.line(scene.shade(0.3f), 5f))
        val since = struck?.takeIf { isRung }
        val swing = if (since != null && since > SWING) 16 * sin((since - SWING) * 24) else if (strikes()) 2.5f * sin(scene.time * 46) else sin(scene.time * 1.4f)
        withRotation(swing, bell, 46f) {
            drawCircle(bell, 102f, 6.5f, scene.solid(scene.shade(0.6f)))
            part(scene, from(bell - 27, 97f) {
                quadTo(bell - 17, 89f, bell - 16, 72f)
                cubicTo(bell - 15, 50f, bell + 15, 50f, bell + 16, 72f)
                quadTo(bell + 17, 89f, bell + 27, 97f)
                close()
            }, scene.fill, 5f)
        }
    }

    private fun Canvas.man() {
        val stride = sin(walked * 0.3f) * 8
        val hop = abs(sin(walked * 0.3f)) * 2
        val since = struck
        // How far down the mallet is: on the bell, or through the air and on with it
        val blow = if (since == null) 0f else if (since < SWING) since / SWING else if (isRung) 1f else maxOf(0f, 1 - (since - SWING) * 2.4f)
        for (side in listOf(-1, 1)) {
            drawLine(side * 4f, -20f, side * (4 + stride), -3f, scene.line(scene.shade(0.6f), 7f))
            drawLine(side * (4 + stride), -3f, side * (4 + stride) + 5, -3f, scene.line(scene.shade(0.6f), 6f))
        }
        withTranslation(0f, -hop) {
            val arm = (-52 + 40 * lift) * (1 - blow) + 66 * blow + if (lift > 0.85f && since == null) sin(scene.time * 30) * 2 else 0f
            part(scene, through(-9f, -42f, 9f, -42f, 14f, -16f, -14f, -16f), scene.fill, 5f, 3f)
            drawCircle(0f, -53f, 15f, scene.solid(scene.ground))
            drawCircle(0f, -53f, 12f, scene.solid(scene.ink))
            drawCircle(6f, -54f, 2f, scene.solid(scene.ground))
            drawPath(from(3f, -47.5f) { quadTo(6f, -46f, 9f, -48f) }, scene.line(scene.ground, 1.8f))
            // His hat jumps when he hits nothing
            val jump = if (since != null && !isRung) 14 * sin(min(1f, since * 2) * PI.toFloat()) else 0f
            drawLine(-13f, -61 - jump, 14f, -61 - jump, scene.line(scene.shade(0.45f), 4.5f))
            drawRoundRect(-8f, -76 - jump, 9f, -60 - jump, 3f, 3f, scene.solid(scene.shade(0.45f)))
            // Lifted behind his head, so as to be seen from in front
            val up = lift * (1 - blow)
            val (handX, handY) = 2 - 16 * up to -36 - 16 * up
            withTranslation(handX, handY) {
                withRotation(arm) {
                    drawLine(0f, 0f, 0f, -44f, scene.line(scene.ground, 9f))
                    drawLine(0f, 0f, 0f, -44f, scene.line(scene.shade(0.6f), 4.5f))
                    part(scene, through(-10f, -52f, 10f, -52f, 10f, -40f, -10f, -40f), scene.shade(0.75f), 4f, 3f)
                    drawCircle(0f, -8f, 4.5f, scene.solid(scene.ink))
                }
            }
        }
    }

    private fun Canvas.rings(since: Float) {
        if (since < SWING) return
        for (ring in 0..2) {
            val far = (since - SWING) * 260 - ring * 22
            if (far > 0) drawCircle(bell, 80f, 30 + far, scene.line(scene.fill.faded(1 - far / 110), 5f))
        }
    }

    private companion object {
        /** The second of each twenty from which the fog hides everything. */
        const val HIDDEN_FROM = 11
        const val MINUTE = 60

        /** From the place of a bar, down to the one he walks on, his feet, and the parts of the tower. */
        const val GROUND = 158f
        const val FEET = 149f
        const val PANEL = 40f
        const val DIAL = -24f
        const val BUTTON = 26f

        /** Seconds the mallet takes to come down. */
        const val SWING = 0.1f

        /** Seconds he sees stars: less than the bell leaves to ring it, so that one blow too early never costs a minute. */
        const val DIZZY = 2.5f
    }
}
