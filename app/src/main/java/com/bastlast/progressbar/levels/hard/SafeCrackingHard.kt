package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.annotation.VisibleForTesting
import kotlin.math.abs
import kotlin.math.max
import kotlin.random.Random

/** What only the HARDCORE version of the level has: a watchman on his round, behind a door on the right. */
internal class Watchman(private val scene: Scene) {
    /** Seconds since he last went by, and when he comes back. */
    private var since = 0f
    private var next = Random.nextDouble(4.0, 5.5).toFloat()

    /** Where the phone was when his light came in, and how long it has been moving since. */
    private var still: Float? = null
    private var moving = 0f

    /** From 0 to 1: the light under the door, then that in the room. */
    private val coming get() = ((since - next) / COMING).coerceIn(0f, 1f)
    val isLooking get() = since > next + COMING
    val isNear get() = since > next + COMING * 0.4f
    private val sweep get() = ((since - next - COMING) / LOOKING).coerceIn(0f, 1f)

    @VisibleForTesting
    internal val isComing get() = since > next

    /** Whether the phone moved under his light: a hand that trembles is no movement. */
    fun sees(angle: Float, seconds: Float): Boolean {
        since += seconds
        if (!isLooking) {
            still = null
            moving = 0f
            return false
        }
        if (since > next + COMING + LOOKING) {
            since = 0f
            next = Random.nextDouble(4.5, 7.5).toFloat()
            return false
        }
        val place = still ?: angle.also { still = it }
        moving = if (abs(angle - place) > STILL) moving + seconds else max(0f, moving - seconds)
        return moving > FORGIVEN
    }

    /** Behind all the rest: the door of the room. */
    fun room(canvas: Canvas) = canvas.run {
        val x = scene.reach - 20
        drawRect(x - 34, 84f, x + 34, 216f, scene.solid(scene.shade(0.3f)))
        drawRect(x - 28, 90f, x + 28, 216f, scene.solid(scene.shade(0.1f)))
        drawCircle(x - 20, 154f, 4f, scene.solid(scene.shade(0.5f)))
        drawRoundRect(x - 15, 102f, x + 15, 128f, 3f, 3f, scene.solid(if (coming > 0) scene.fill.faded(0.15f + 0.85f * coming) else scene.shade(0.04f)))
        // Under it
        if (coming > 0) drawLine(x - 24, 214f, x + 24, 214f, scene.line(scene.fill.faded(coming), 2f + 4 * coming))
    }

    /** Over all the rest: his torch, from one side to the other. */
    fun light(canvas: Canvas) = canvas.run {
        if (!isLooking) return
        val x = scene.reach - 20
        val to = scene.reach * (0.7f - 1.8f * sweep)
        val seen = minOf(1f, sweep * 8, (1 - sweep) * 8)
        drawPath(through(x - 20, 112f, to + 92, 216f, to - 92, 216f), scene.solid(scene.fill.faded(0.26f * seen)))
        drawOval(to - 92, 208f, to + 92, 226f, scene.solid(scene.fill.faded(0.4f * seen)))
        drawCircle(x - 18, 112f, 8f, scene.solid(scene.ink.faded(seen)))
    }

    private companion object {
        const val COMING = 1.3f
        const val LOOKING = 1.9f
        const val STILL = 4f
        const val FORGIVEN = 0.25f
    }
}
