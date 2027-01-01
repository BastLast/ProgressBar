package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/**
 * Keep the phone perfectly flat: the bubble of a spirit level has to stay in its ring. It goes every way the phone
 * leans, and the bar fills whenever it is seen inside, never otherwise. The two small vials tell one way each.
 *
 * HARDCORE: the ring does not stay in the middle either: it wanders, and the phone has to lean along.
 */
class SpiritLevel : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene28, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var flat = false

    /** How far the phone leans to the right and to the top, in g, without the trembling of the hand. */
    private var right = 0f
    private var top = 0f

    /** Where the bubble is in its glass, how fast it goes, and how it was last disturbed. */
    private val bubble = PointF()
    private val speed = PointF()
    private var stir = 0f
    private var calm = 0f
    private var ripple = 1f
    private val ripplesFrom = PointF()

    /** How far the phone has to lean for the bubble to be in the ring: not at all, but in the hard version. */
    @VisibleForTesting
    internal fun aim(): PointF {
        if (!isHard) return PointF()
        val far = WANDERS * (scene.time / 2).coerceAtMost(1f)
        return PointF(cos(scene.time * 0.5f) * far, sin(scene.time * 0.8f) * far)
    }

    override val fuse = 40

    private val middle get() = (scene.edges.bottom - 14 + 18) / 2
    private val round = Path()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        every(50) {
            filled += if (flat) hard(2, 1) else hard(-5, -1)
            // Won: a last wave
            if (filled == FULL) ripple(0f, 0f)
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (toRight, toTop) = event.onScreen(this)
        right += (toRight / GRAVITY - right) * SMOOTHING
        top += (toTop / GRAVITY - top) * SMOOTHING
        val lean = hypot(right, top)
        val wasFlat = flat
        val aim = aim()
        flat = event.values[2] > 0 && hypot(right - aim.x, top - aim.y) < FLAT
        if (flat && !wasFlat) ripple(0f, 0f)

        // A bubble goes up, as far as its glass lets it
        val to = place(right, top)
        speed.set(to.x - bubble.x, to.y - bubble.y)
        bubble.offset(speed.x, speed.y)
    }

    /** Where a slope sends the bubble. In the hard version, where the ring is never flat, all its glass goes by the same scale. */
    private fun place(right: Float, top: Float): PointF {
        val lean = hypot(right, top)
        val away = (if (isHard) lean * GLASS / 0.2f else if (lean < FLAT) lean / FLAT * EDGE else EDGE + (lean - FLAT) * FAR).coerceAtMost(GLASS - BUBBLE - 3)
        val far = if (lean > 0) away / lean else 0f
        return PointF(right * far, -top * far)
    }

    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && hypot(finger.x, finger.y - middle) < GLASS + 14) {
            stir = 1f
            ripple(finger.x, finger.y - middle)
        }
    }

    private fun ripple(x: Float, y: Float) {
        ripple = 0f
        ripplesFrom.set(x, y)
    }

    private fun step(seconds: Float) {
        stir *= exp(-3.5f * seconds)
        calm = calm.towards(if (filled == FULL) 3f else if (flat) 1f else 0f, 9f, seconds)
        ripple = min(1f, ripple + seconds * 1.7f)
    }

    /** The liquid, whatever is behind it. */
    private val liquid by lazy { ColorUtils.blendARGB(scene.ground, scene.fill, 0.34f) }

    private fun Canvas.paint() {
        val (far, low) = scene.reach + 26 to scene.edges.bottom - 14
        // Its ends are of brass
        drawRoundRect(-far, -28f, far, low, 16f, 16f, scene.solid(scene.fill))
        drawRect(-far + 15, -28f, far - 15, low, scene.solid(scene.ground))
        drawRect(-far + 19, -28f, far - 19, low, scene.solid(scene.shade(0.2f)))
        drawRect(-far + 19, low - 20, far - 19, low - 17, scene.solid(scene.ground.faded(0.5f)))
        for (mark in 0..40) {
            val x = (mark - 20) / 20f * (scene.reach - 14)
            drawLine(x, low - 2, x, low - if (mark % 5 == 0) 13 else 8, scene.line(scene.shade(0.5f), 2f))
        }
        val half = scene.dp(8)
        drawRoundRect(-scene.reach - 5, -half - 5, scene.reach + 5, half + 5, half + 5, half + 5, scene.solid(scene.ground))
        val lean = GLASS / 0.18f
        vial(-scene.reach * 0.6f, false, (right * lean).coerceIn(-36f, 36f))
        vial(scene.reach * 0.6f, true, (-top * lean).coerceIn(-36f, 36f))
        withTranslation(0f, middle) { glass() }
    }

    /** A window cut in the metal, and a tube across it, lying or upright. */
    private fun Canvas.vial(x: Float, isUpright: Boolean, at: Float) = withTranslation(x, middle - 4) {
        drawRoundRect(-76f, -50f, 76f, 50f, 50f, 50f, scene.solid(scene.ground))
        drawRoundRect(-76f, -50f, 76f, 50f, 50f, 50f, scene.line(scene.shade(0.34f), 3f))
        withRotation(if (isUpright) 90f else 0f) {
            val long = if (isUpright) 50f else 62f
            drawRoundRect(-long, -14f, long, 14f, 8f, 8f, scene.solid(scene.shade(0.6f)))
            drawRoundRect(-long + 7, -14f, long - 7, 14f, 4f, 4f, scene.solid(liquid))
            val long2 = 14 + 1.5f * sin(scene.time * 2 + x)
            val place = at.coerceIn(-long + 24, long - 24)
            drawOval(place - long2, -8f, place + long2, 9f, scene.solid(scene.fill))
            for (side in listOf(-18f, 18f)) drawLine(side, -12f, side, 12f, scene.line(scene.ink, 2.5f))
            drawLine(-long + 14, -9f, long - 14, -9f, scene.line(scene.ink.faded(0.25f), 2.5f))
        }
    }

    private fun Canvas.glass() {
        drawCircle(0f, 0f, GLASS + 17, scene.solid(scene.ground))
        drawCircle(0f, 0f, GLASS + 13, scene.solid(scene.fill))
        drawCircle(0f, 0f, GLASS + 4, scene.solid(scene.onFill))
        for (screw in 0 until 3) withRotation(screw * 120f + 60) {
            drawCircle(0f, -GLASS - 8.5f, 2.6f, scene.solid(scene.onFill))
        }
        drawCircle(0f, 0f, GLASS, scene.solid(liquid))
        round.rewind()
        round.addCircle(0f, 0f, GLASS, Path.Direction.CW)
        withClip(round) {
            for (ring in 0..1) {
                val wide = (ripple - ring * 0.22f) * 110
                if (wide > 0) drawCircle(ripplesFrom.x, ripplesFrom.y, wide, scene.line(scene.ink.faded(0.5f * (1 - ripple)), 3f))
            }
            // What follows it
            for (small in 1..3) {
                val late = 1 + small * 1.6f
                drawCircle(bubble.x - speed.x * late * 2 + sin(scene.time * 3 + small * 2) * 3, bubble.y - speed.y * late * 2 + sin(small * 4f) * 9, 5f - small, scene.solid(scene.fill.faded(0.7f)))
            }
            bubble()
        }
        // The ring it has to stay in, and the cross of the workshop
        val ring = aim().let { place(it.x, it.y) }
        drawCircle(ring.x, ring.y, RING + calm * 1.5f * sin(scene.time * 9), scene.line(if (calm > 0.5f) scene.ink else scene.ink.faded(0.75f), 3f + calm * 1.5f)) // in the middle before: hard-check: 0, 0
        for (side in 0 until 4) withRotation(side * 90f) { drawLine(0f, -RING - 9, 0f, -GLASS + 6, scene.line(scene.ink.faded(0.3f), 2f)) }
        drawArc(-GLASS + 8, -GLASS + 8, GLASS - 8, GLASS - 8, 200f, 48f, false, scene.line(scene.ink.faded(0.45f), 5f))
        drawArc(-GLASS + 8, -GLASS + 8, GLASS - 8, GLASS - 8, 257f, 7f, false, scene.line(scene.ink.faded(0.45f), 5f))
    }

    /** Longer the faster it goes. */
    private fun Canvas.bubble() = withTranslation(bubble.x, bubble.y) {
        rotate(atan2(speed.y, speed.x) * 57.3f)
        val pace = min(0.3f, hypot(speed.x, speed.y) / 24) + sin(scene.time * 22) * stir * 0.14f
        scale(1 + pace + 0.02f * sin(scene.time * 2.6f), 1 - pace * 0.7f - 0.02f * sin(scene.time * 2.6f))
        rotate(-atan2(speed.y, speed.x) * 57.3f)
        drawCircle(0f, 0f, BUBBLE, scene.solid(scene.fill))
        drawArc(-BUBBLE + 5, -BUBBLE + 5, BUBBLE - 5, BUBBLE - 5, 190f, 70f, false, scene.line(scene.onFill.faded(0.55f), 3.5f))
    }

    private companion object {
        const val GRAVITY = 9.81f
        const val SMOOTHING = 0.25f

        /** In g: some three degrees, which bring the bubble to the edge of its ring. Beyond, it goes away faster. */
        const val FLAT = 0.05f
        const val EDGE = 8f

        /** How far the ring goes, in g: some five degrees. */
        const val WANDERS = 0.085f
        const val FAR = 600f

        const val GLASS = 80f
        const val BUBBLE = 20f
        const val RING = 28f
    }
}
