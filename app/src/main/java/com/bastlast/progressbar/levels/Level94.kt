package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.widget.TextView
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin

/**
 * A plastic star on the wall of a room, which has to take the light before it glows: switch it off, touch the
 * star. It fades, so the light has to come back for a while before the last one.
 */
class Level94 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene94, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The room is bright or dark in any look: the lightest and the darkest of the two shades of the theme. */
    private val bright by lazy { if (scene.isInkDark) scene.ground else scene.shade(0.88f) }
    private val dark by lazy { if (scene.isInkDark) scene.ink else scene.ground }
    private val glow by lazy { if (scene.isInkDark) scene.ground else scene.fill }

    @VisibleForTesting
    internal var lit = true
        private set
    private var light = 1f

    /** How much light the star still gives, from 0 to 1. */
    private var charge = 1f
    private var touched = 0

    /** The star just touched flies to the bar. */
    private var flight = 0f
    private var wiggle = 0f
    private var drawnFilled = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
        bar.isInvisible = true
        recolour()
    }

    /** What is written over the room has to be read in the light as in the dark. */
    private fun recolour() = listOf(R.id.help, R.id.hint, R.id.more, R.id.skip).forEach {
        findViewById<TextView>(it).setTextColor(if (lit) dark else bright)
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN) {
            return
        }
        if (hypot(finger.x, finger.y - SWITCH_Y) < SWITCH_REACH) {
            lit = !lit
            play(Sound.CLICK)
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
            recolour()
            return
        }
        val (x, y) = STARS.getOrNull(touched) ?: return
        if (hypot(finger.x - x, finger.y - y) > STAR_REACH || flight > 0) {
            return
        }
        if (lit || charge < DIMMEST) {
            wiggle = 1f
        } else {
            flight = 0.01f
        }
    }

    private fun step(seconds: Float) {
        light = light.towards(if (lit) 1f else 0f, 18f, seconds)
        charge = (charge + if (lit) seconds / CHARGING_SECONDS else -seconds / GLOWING_SECONDS).coerceIn(0f, 1f)
        wiggle = (wiggle - seconds * 2.5f).coerceAtLeast(0f)
        drawnFilled = drawnFilled.towards(filled.toFloat(), 14f, seconds)
        if (flight > 0) {
            flight += seconds * 2.4f
            if (flight >= 1) {
                flight = 0f
                touched++
                // What is left does not last long: the last star needs more light
                charge = charge.coerceAtMost(0.45f)
                filled = if (touched == STARS.size) FULL else touched * 33
            }
        }
    }

    private fun mix(inTheDark: Int, inTheLight: Int) = ColorUtils.blendARGB(inTheDark, inTheLight, light)

    private fun Canvas.paint() {
        drawRect(scene.edges.apply { inset(-2f, -2f) }, scene.solid(mix(dark, bright)))
        drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(mix(ColorUtils.blendARGB(dark, bright, 0.16f), dark)))
        val reach = scene.reach
        val thick = scene.dp(8)
        drawRoundRect(-reach, -thick, reach, thick, thick, thick, scene.solid(mix(ColorUtils.blendARGB(dark, bright, 0.2f), ColorUtils.blendARGB(bright, dark, 0.22f))))
        if (drawnFilled > 1) {
            drawRoundRect(-reach, -thick, -reach + 2 * reach * drawnFilled / FULL, thick, thick, thick, scene.solid(mix(glow, dark)))
        }
        withTranslation(0f, SWITCH_Y) { switch() }
        STARS.getOrNull(touched)?.let { (x, y) ->
            val on = flight * flight * (3 - 2 * flight)
            withTranslation(x + (-reach + 2 * reach * (touched * 33 + 16) / FULL - x) * on, y * (1 - on)) {
                withRotation(sin(wiggle * 25) * wiggle * 14 + on * 200) {
                    withScale(1 - on * 0.6f, 1 - on * 0.6f) { star() }
                }
            }
        }
    }

    private fun Canvas.star() {
        val shining = (if (flight > 0) 1f else charge) * (1 - light)
        for (halo in 3 downTo 1) {
            drawPath(STAR, scene.line(glow.faded(shining * 0.13f), halo * 15f))
        }
        // Off, it is pale plastic: just seen against the wall
        drawPath(STAR, scene.solid(ColorUtils.blendARGB(mix(dark, bright), dark, 0.09f * light)))
        drawPath(STAR, scene.solid(glow.faded(shining)))
        drawPath(STAR, scene.line(mix(ColorUtils.blendARGB(dark, bright, 0.12f), ColorUtils.blendARGB(bright, dark, 0.38f)).faded(1 - shining), 3f))
    }

    private fun Canvas.switch() {
        val edge = mix(ColorUtils.blendARGB(dark, bright, 0.45f), dark)
        drawRoundRect(-34f, -48f, 34f, 48f, 13f, 13f, scene.solid(mix(dark, bright)))
        drawRoundRect(-34f, -48f, 34f, 48f, 13f, 13f, scene.line(edge, 4f))
        drawRoundRect(-17f, -31f, 17f, 31f, 8f, 8f, scene.line(edge, 3f))
        val y = 14 - 28 * light
        drawRoundRect(-13f, y - 13, 13f, y + 13, 5f, 5f, scene.solid(edge))
    }

    internal companion object {
        /** Away from the clue, which comes at the top right. */
        val STARS = listOf(-240f to 112f, 262f to 108f, -262f to -88f)
        const val SWITCH_Y = 122f
        private const val SWITCH_REACH = 66f
        private const val STAR_REACH = 58f
        private const val DIMMEST = 0.1f
        private const val CHARGING_SECONDS = 0.9f
        private const val GLOWING_SECONDS = 6f

        private val STAR = Path().apply {
            for (point in 0 until 10) {
                val away = if (point % 2 == 0) 34f else 16f
                val angle = point * PI.toFloat() / 5 - PI.toFloat() / 2
                if (point == 0) moveTo(cos(angle) * away, sin(angle) * away) else lineTo(cos(angle) * away, sin(angle) * away)
            }
            close()
        }
    }
}
