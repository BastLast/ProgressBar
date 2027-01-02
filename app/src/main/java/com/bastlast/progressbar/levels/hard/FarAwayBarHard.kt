package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** What only the HARDCORE version of the level has: a hedgehog that crosses the road, in front of whoever pulls it. */
internal class Hedgehog(private val scene: Scene) {
    /** How far along the road it is, and how far aside, from -1 to 1. */
    var away = 0f
        private set
    var across = -1f
        private set

    /** Seconds since the last one was gone, and when the next one comes. */
    private var since = 0f
    private var next = Random.nextDouble(1.6, 2.4).toFloat()
    private var side = -1f
    private var isShown = false

    /** How far the player was when it set foot on the road. */
    private var from: Float? = null

    /** It waits at the side, its eyes on who comes; then it is on the road. */
    val isThere get() = since > next
    val isOnTheRoad get() = since > next + WAITING

    /** Whether the player went on while it was on the road. */
    fun live(seconds: Float, way: Float, left: Float): Boolean {
        since += seconds
        if (!isThere) {
            // None comes when the bar is at hand
            if (since + seconds > next && left < AHEAD + 0.6f) since = 0f
            isShown = false
            return false
        }
        if (!isShown) {
            isShown = true
            side = if (Random.nextBoolean()) 1f else -1f
            from = null
        }
        // As long as it is not on the road, it keeps its distance
        if (!isOnTheRoad) away = way + AHEAD
        val walked = ((since - next - WAITING) / CROSSING).coerceIn(0f, 1f)
        across = -side * (1 - 2 * walked)
        if (walked == 1f) {
            since = 0f
            next = Random.nextDouble(1.4, 2.6).toFloat()
            return false
        }
        if (!isOnTheRoad) return false
        val start = min(from ?: way, way)
        from = start
        return way - start > FORGIVEN
    }

    /** With its feet there. */
    fun draw(canvas: Canvas, x: Float, y: Float, size: Float) {
        if (!isShown) return
        canvas.withTranslation(x, y) {
            scale(size * side, size)
            for (foot in 0..1) {
                val step = if (isOnTheRoad) sin(since * 16 + foot * 3) * 7 else 0f
                drawLine(foot * 30f - 15, -8f, foot * 30f - 15 + step, 0f, scene.line(scene.shade(0.75f), 7f))
            }
            rotate(if (isOnTheRoad) sin(since * 16) * 3.4f else 0f)
            drawPath(SPIKES, scene.line(scene.ground, 9f))
            drawPath(SPIKES, scene.solid(scene.shade(0.5f)))
            drawPath(FACE, scene.line(scene.ground, 8f))
            drawPath(FACE, scene.solid(scene.ink))
            drawCircle(62f, -10f, 6f, scene.solid(scene.fill))
            drawCircle(36f, -21f, 4.5f, scene.solid(scene.ground))
        }
    }

    private companion object {
        const val WAITING = 1.1f
        const val CROSSING = 2.3f
        const val AHEAD = 2.4f
        const val FORGIVEN = 0.55f
        val SPIKES = from(-40f, -6f) {
            for (spike in 0..8) {
                val angle = (180 + spike * 20) * PI.toFloat() / 180
                lineTo(cos(angle) * 46, -8 + sin(angle) * 46)
                if (spike < 8) (angle + 10 * PI.toFloat() / 180).let { lineTo(cos(it) * 34, -8 + sin(it) * 34) }
            }
            lineTo(40f, -6f)
            close()
        }
        val FACE = from(12f, -34f) {
            quadTo(40f, -30f, 62f, -8f)
            quadTo(40f, 0f, 8f, -4f)
            close()
        }
    }
}
