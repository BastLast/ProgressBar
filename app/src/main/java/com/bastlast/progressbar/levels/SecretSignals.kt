package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.sin

/**
 * A telegraph, whose wire is the bar: send back the short and long vibrations of the phone: three of them, then four,
 * then five. Only the hand can tell them apart, until a clue is asked for: the button then blinks along. They come
 * again after a mistake, or when nothing is answered.
 *
 * While the phone speaks, its paper comes out blank, at an even pace: nothing of the signals may be read there. It
 * only prints what the player sends.
 */
class SecretSignals : Level(R.layout.one_button) {
    override val isStepFelt = false

    override val fuse = 75

    private val vibrator by lazy { getSystemService<Vibrator>() }
    private val button: View by lazy { findViewById(R.id.button) }

    /** The signals to send back, true for the long ones. */
    @VisibleForTesting
    internal var message = emptyList<Boolean>()
        private set

    @VisibleForTesting
    internal var listening = false
        private set
    private var answered = 0
    private var pressedAt = 0L
    private var lastMove = 0L

    private class Mark(val from: Float, var to: Float)

    private val scene: Scene by lazy { Scene(this, R.string.scene35, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How much paper came out, where the strip was last torn, and what is printed on it since. */
    private var fed = 1_000f
    private var torn = 0f
    private val marks = mutableListOf<Mark>()
    private var tornFor = 9f
    private var tilt = 0f

    /** How far up each telegram and the birds are, from 0 to 1. */
    private val sent = FloatArray(3)
    private var flown = 0f
    private var fright = 0f
    private val path = Path()

    /** The middle of the button, which everything stands around. */
    private val middle get() = (8 + scene.edges.bottom) / 2

    /** Nothing is heard while the hand listens. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.PRESS && sound != Sound.HINT && sound != Sound.ACHIEVEMENT) {
            super.play(sound, speed, share)
        }
    }

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        // Not before: how long it is depends on the mode, which nobody knows until now
        message = newMessage()
        button.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> pressedAt = event.eventTime
                MotionEvent.ACTION_UP -> if (listening && pressedAt > 0) answer(event.eventTime - pressedAt > hard(LONG_PRESS_MS, LONG_PRESS_HARD_MS))
            }
            false
        }
        every(500) {
            if (listening && !button.isPressed && SystemClock.uptimeMillis() - lastMove > SILENCE_MS) {
                send()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        send()
    }

    override fun onPause() {
        super.onPause()
        vibrator?.cancel()
    }

    /** Never all alike, so that there is something to tell apart. */
    private fun newMessage(): List<Boolean> {
        val length = hard(FIRST_LENGTH, FIRST_LENGTH + 1) + filled / STEP
        return generateSequence { List(length) { listOf(true, false).random() } }.first { it.distinct().size == 2 }
    }

    private fun send() {
        listening = false
        answered = 0
        pressedAt = 0
        button.alpha = DIM
        val timings = message.flatMap { long -> listOf(GAP_MS, if (long) hard(LONG_MS, LONG_HARD_MS) else SHORT_MS) }.toLongArray()
        timings[0] = PAUSE_MS
        vibrate(timings)
        if (clues > 0) blink(timings)
        after(timings.sum() + GAP_MS) {
            listening = true
            lastMove = SystemClock.uptimeMillis()
            button.alpha = 1f
        }
    }

    /** Lit for as long as the phone vibrates: the [timings] are those of a silence, then a pulse, over and over. */
    private fun blink(timings: LongArray) {
        var at = 0L
        timings.forEachIndexed { index, lasts ->
            at += lasts
            after(at) { button.alpha = if (index % 2 == 0) 1f else DIM }
        }
    }

    /** As a game and not as a touch: phones often silence the vibrations of the touches. */
    private fun vibrate(timings: LongArray) {
        val vibrator = vibrator ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(VibrationEffect.createWaveform(timings, -1), VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA))
            return
        }
        val game = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build()
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(timings, -1), game)
        } else {
            vibrator.vibrate(timings, -1, game)
        }
    }

    private fun answer(long: Boolean) {
        lastMove = SystemClock.uptimeMillis()
        if (long != message[answered]) {
            shake()
            fright = 1f
            tear()
            fall()
            send()
            return
        }
        answered++
        if (answered == message.size) {
            filled += STEP
            tear()
            if (filled < FULL) {
                message = newMessage()
                send()
            }
        }
    }

    private fun touch(action: Int, @Suppress("UNUSED_PARAMETER") finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN) fright = 1f
    }

    private fun tear() {
        torn = fed
        tornFor = 0f
        marks.clear()
    }

    private fun step(seconds: Float) {
        val isDown = button.isPressed
        val isPrinting = isDown && listening && pressedAt > 0
        tilt = tilt.towards(if (isDown) 1f else 0f, 30f, seconds)
        if (isPrinting && (marks.isEmpty() || !wasPrinting)) marks += Mark(fed, fed + DOT)
        wasPrinting = isPrinting
        val last = marks.lastOrNull()
        val goal = last?.let { it.to + DOT * 1.4f } ?: fed
        fed = when {
            !listening -> fed + seconds * 46
            isPrinting -> fed + seconds * 105
            else -> fed.towards(maxOf(goal, fed), 10f, seconds)
        }
        if (isPrinting && last != null) last.to = maxOf(last.to, fed)
        tornFor += seconds
        for (index in sent.indices) sent[index] = sent[index].towards(if (filled >= (index + 1) * STEP || filled == FULL) 1f else 0f, 9f, seconds)
        fright = (fright - seconds * 2).coerceAtLeast(0f)
        if (filled == FULL) flown += seconds
    }

    private var wasPrinting = false

    private fun Canvas.paint() {
        val edges = scene.edges
        for (side in listOf(-1f, 1f)) pole(side * (scene.reach - 14), side, edges.bottom)
        bird(150f, 0f)
        bird(192f, 1.7f)
        withTranslation(0f, middle) {
            strip(edges.left - 10)
            reel()
            cup()
            telegrams()
            drawRect(edges.left, 84f, edges.right, edges.bottom, scene.solid(scene.shade(0.2f)))
            drawRect(edges.left, 84f, edges.right, 89f, scene.solid(scene.shade(0.42f)))
            telegraph()
        }
    }

    private fun Canvas.pole(x: Float, side: Float, ground: Float) {
        val wood = scene.shade(0.22f)
        // Not behind the bar, which may be seen through
        drawRoundRect(x - 7, -34f, x + 7, -8f, 3f, 3f, scene.solid(wood))
        drawRect(x - 7, 8f, x + 7, ground, scene.solid(wood))
        drawRoundRect(x - 34, -24f, x + 34, -14f, 4f, 4f, scene.solid(wood))
        for (pot in listOf(-26f, 26f)) {
            drawRoundRect(x + pot - 5, -38f, x + pot + 5, -23f, 4f, 4f, scene.solid(scene.shade(0.5f)))
            // The other wires go on without the bar
            drawLine(x + pot, -32f, x + pot + side * 90, -22f, scene.line(scene.shade(0.22f), 2.5f))
        }
    }

    /** They sit on the wire, look about, jump at a mistake, and leave with the last message. */
    private fun Canvas.bird(x: Float, late: Float) {
        val time = scene.time + late
        val up = flown * 260 + sin(fright * PI.toFloat()) * 16
        val isUp = up > 1
        withTranslation(x + flown * 300, -8 - up) {
            val feathers = scene.shade(0.66f)
            if (!isUp) for (leg in listOf(-3f, 4f)) drawLine(leg, -5f, leg, 0f, scene.line(feathers, 2f))
            path.rewind()
            path.moveTo(-26f, -5f)
            path.quadTo(-10f, -24f, 4f, -22f)
            path.quadTo(18f, -20f, 13f, -9f)
            path.quadTo(4f, -1f, -10f, -6f)
            path.close()
            drawPath(path, scene.solid(feathers))
            val looks = if (time % 3.1f < 1.9f) 1f else -1f
            drawCircle(9f, -24f, 8f, scene.solid(feathers))
            drawLine(9 + looks * 7, -24f, 9 + looks * 12, -23f, scene.line(scene.fill, 4f))
            drawCircle(9 + looks * 3, -26f, 1.8f, scene.solid(scene.ground))
            if (isUp) {
                val beat = sin(time * 34) * 16
                drawLine(-3f, -16f, -12f, -18 - beat, scene.line(scene.shade(0.45f), 7f))
            } else {
                drawLine(-3f, -14f, -14f, -8f, scene.line(scene.shade(0.45f), 6f))
            }
        }
    }

    /** From the needle to the side of the screen, or to where it was last torn. */
    private fun Canvas.strip(edge: Float) {
        val paper = scene.shade(0.82f)
        val end = maxOf(edge, NEEDLE - (fed - torn))
        drawRect(end, 10f, NEEDLE, 34f, scene.solid(paper))
        var hole = NEEDLE - fed % 14
        while (hole > end + 3) {
            drawCircle(hole, 14f, 1.6f, scene.solid(scene.ground))
            hole -= 14
        }
        for (mark in marks) {
            val from = NEEDLE - (fed - mark.from)
            val to = minOf(NEEDLE, NEEDLE - (fed - mark.to))
            if (to > edge) drawLine(from + 3, 25f, maxOf(from + 3, to - 3), 25f, scene.line(scene.ground, 7f))
        }
        if (tornFor < 0.6f) {
            val seen = 1 - tornFor / 0.6f
            withTranslation(-tornFor * 260, tornFor * tornFor * 300) { drawRect(edge, 10f, NEEDLE - 12, 34f, scene.solid(paper.faded(seen))) }
        }
    }

    private fun Canvas.reel() {
        drawLine(NEEDLE, -34f, NEEDLE, 74f, scene.line(scene.shade(0.3f), 9f))
        drawLine(NEEDLE + 32, -34f, NEEDLE + 5, 20f, scene.line(scene.shade(0.82f), 3f))
        withTranslation(NEEDLE, -34f) {
            drawCircle(0f, 0f, 36f, scene.solid(scene.ground))
            drawCircle(0f, 0f, 33f, scene.solid(scene.shade(0.82f)))
            for (turn in 1..2) drawCircle(0f, 0f, 33f - turn * 6.5f, scene.line(scene.shade(0.55f), 2f))
            drawCircle(0f, 0f, 14f, scene.solid(scene.fill))
            withRotation(fed * 1.75f % 360) { for (way in 0..2) withRotation(way * 60f) { drawLine(-10f, 0f, 10f, 0f, scene.line(scene.onFill, 3f)) } }
        }
        drawCircle(NEEDLE, 22f, 9f, scene.solid(scene.shade(0.45f)))
    }

    /** The button is its knob: its other end goes up and prints. */
    private fun Canvas.telegraph() {
        val brass = scene.shade(0.6f)
        drawRoundRect(NEEDLE - 32, 70f, 62f, 84f, 5f, 5f, scene.solid(scene.shade(0.34f)))
        drawLine(0f, 65f, 0f, 70f, scene.line(brass, 14f))
        path.rewind()
        for (coil in 0..6) if (coil == 0) path.moveTo(-34f, 70f) else path.lineTo(-34f + if (coil % 2 == 0) -6 else 6, 70 - coil * (3.2f - tilt * 0.5f))
        drawPath(path, scene.line(scene.shade(0.45f), 2.5f))
        path.rewind()
        path.moveTo(PIVOT - 15, 70f)
        path.lineTo(PIVOT - 5, 44f)
        path.lineTo(PIVOT + 5, 44f)
        path.lineTo(PIVOT + 15, 70f)
        path.close()
        drawPath(path, scene.solid(scene.shade(0.45f)))
        withRotation(tilt * 5f - 1.5f, PIVOT, 48f) {
            drawLine(NEEDLE + 2, 48f, 2f, 48f, scene.line(scene.ground, 13f))
            drawLine(NEEDLE + 2, 48f, 2f, 48f, scene.line(brass, 8f))
            drawLine(NEEDLE + 2, 48f, NEEDLE + 2, 40f, scene.line(brass, 5f))
            drawLine(0f, 40f, 0f, 48f, scene.line(brass, 14f))
        }
        drawCircle(PIVOT, 48f, 5f, scene.solid(scene.ground))
    }

    private fun Canvas.cup() = withTranslation(122f, 84f) {
        drawOval(16f, -35f, 40f, -13f, scene.line(scene.shade(0.7f), 5f))
        drawRoundRect(-23f, -44f, 25f, 0f, 9f, 9f, scene.solid(scene.shade(0.7f)))
        drawRect(-23f, -30f, 25f, -22f, scene.solid(scene.fill))
        for (wisp in 0..1) {
            path.rewind()
            val x = -7f + wisp * 16
            path.moveTo(x, -52f)
            for (up in 1..6) path.lineTo(x + sin(up * 1.1f - scene.time * 2.4f + wisp) * 1.1f * up, -52f - up * 5)
            drawPath(path, scene.line(scene.ink.faded(0.3f), 3.5f))
        }
    }

    /** One for each message that was sent back whole. */
    private fun Canvas.telegrams() {
        for (index in sent.indices) if (sent[index] > 0.02f) {
            val x = 210f + index * 17
            withTranslation(x, 84 - 6f * index + (1 - sent[index]) * 60) {
                withRotation(-7f + index * 6) {
                    drawRoundRect(-2.5f, -58.5f, 86.5f, 2.5f, 7f, 7f, scene.solid(scene.ground))
                    drawRoundRect(0f, -56f, 84f, 0f, 5f, 5f, scene.solid(scene.shade(0.85f)))
                    path.rewind()
                    path.moveTo(5f, -52f)
                    path.lineTo(42f, -24f)
                    path.lineTo(79f, -52f)
                    drawPath(path, scene.line(scene.ground, 3f))
                    drawCircle(42f, -23f, 7f, scene.solid(scene.fill))
                }
            }
        }
    }

    private companion object {
        /** Where the paper is printed, and the lever turns, left of the button. */
        const val NEEDLE = -168f
        const val PIVOT = -92f
        const val DOT = 13f
        const val FIRST_LENGTH = 3
        const val STEP = 34
        const val SHORT_MS = 90L
        const val LONG_MS = 500L
        const val LONG_HARD_MS = 350L
        const val GAP_MS = 300L
        const val PAUSE_MS = 900L
        const val LONG_PRESS_MS = 280L
        const val LONG_PRESS_HARD_MS = 220L
        const val SILENCE_MS = 7_000L
        const val DIM = 0.25f
    }
}
