package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.sin

/** Three marbles run away from the finger: come from behind, and they run into the pen. */
class MarbleHerding : Level() {
    @VisibleForTesting
    internal class Marble(var x: Float, var y: Float) {
        var speedX = 0f
        var speedY = 0f
        var isHome = false

        /** How afraid it is, from 0 to 1. */
        var fear = 0f
    }

    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene59, step = ::step, draw = { paint() }, touch = ::touch) }

    @VisibleForTesting
    internal val marbles = listOf(Marble(-60f, 60f), Marble(110f, 10f), Marble(210f, 100f))
    private var finger: PointF? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout { bar.translationY = BAR_Y * scene.unit }
    }

    private fun touch(action: Int, place: PointF) {
        finger = if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) null else place
    }

    private fun step(seconds: Float) {
        marbles.forEach { move(it, seconds) }
        marbles.forEach { one -> marbles.filter { it !== one }.forEach { keepApart(one, it) } }
        marbles.forEach(::keepInside)
        val home = marbles.count { it.isHome }
        filled = if (home == marbles.size) FULL else home * 33
    }

    private fun move(marble: Marble, seconds: Float) {
        val threat = finger?.takeIf { !marble.isHome }
        val awayX = marble.x - (threat?.x ?: 0f)
        val awayY = marble.y - (threat?.y ?: 0f)
        val distance = hypot(awayX, awayY).coerceAtLeast(1f)
        val fear = if (threat == null) 0f else (1 - distance / SCARING).coerceAtLeast(0f)
        marble.fear = marble.fear.towards(fear, if (fear > marble.fear) 20f else 2f, seconds)
        marble.speedX += awayX / distance * fear * PUSH * seconds
        marble.speedY += awayY / distance * fear * PUSH * seconds
        val slowed = exp(-seconds * 3.2f)
        marble.speedX *= slowed
        marble.speedY *= slowed
        marble.x += marble.speedX * seconds
        marble.y += marble.speedY * seconds
    }

    private fun keepApart(one: Marble, other: Marble) {
        val x = one.x - other.x
        val y = one.y - other.y
        val distance = hypot(x, y).coerceAtLeast(1f)
        val overlap = (2 * RADIUS + 3 - distance) / 2
        if (overlap > 0) {
            one.x += x / distance * overlap
            one.y += y / distance * overlap
            other.x -= x / distance * overlap
            other.y -= y / distance * overlap
        }
    }

    /** The edges push a little: a marble in a corner comes back by itself to where a finger can go behind it. */
    private fun keepInside(marble: Marble) {
        val left = -scene.reach + RADIUS
        val right = -scene.reach + PEN_WIDTH
        if (marble.isHome) {
            marble.x = marble.x.coerceIn(left + 4, right - RADIUS - 4)
            marble.y = marble.y.coerceIn(PEN_TOP + RADIUS + 4, PEN_BOTTOM - RADIUS - 4)
            return
        }
        val edges = scene.edges
        val far = edges.right - scene.dp(MARGIN_DP) - RADIUS
        if (marble.x > far) {
            marble.x = far
            marble.speedX = -abs(marble.speedX) - NUDGE
        }
        if (marble.y < HIGHEST) {
            marble.y = HIGHEST
            marble.speedY = abs(marble.speedY) + NUDGE
        }
        if (marble.y > LOWEST) {
            marble.y = LOWEST
            marble.speedY = -abs(marble.speedY) - NUDGE
        }
        if (marble.x < right + RADIUS && (marble.y < GATE_TOP + RADIUS / 2 || marble.y > GATE_BOTTOM - RADIUS / 2)) {
            marble.x = right + RADIUS
            marble.speedX = abs(marble.speedX) + NUDGE
        }
        marble.isHome = marble.x < right - RADIUS - 6
    }

    private fun Canvas.paint() {
        fence()
        marbles.forEach { marble(it) }
    }

    /** Two rails between posts, open on the right. */
    private fun Canvas.fence() {
        val left = -scene.reach + 4
        val right = -scene.reach + PEN_WIDTH
        val rails = Path().apply {
            moveTo(right, GATE_TOP)
            lineTo(right, PEN_TOP)
            lineTo(left, PEN_TOP)
            lineTo(left, PEN_BOTTOM)
            lineTo(right, PEN_BOTTOM)
            lineTo(right, GATE_BOTTOM)
        }
        drawPath(rails, scene.line(scene.ink, 4f))
        val middle = (left + right) / 2
        val posts = listOf(left to PEN_TOP, middle to PEN_TOP, right to PEN_TOP, right to GATE_TOP, right to GATE_BOTTOM, right to PEN_BOTTOM, middle to PEN_BOTTOM, left to PEN_BOTTOM, left to (PEN_TOP + PEN_BOTTOM) / 2)
        for ((x, y) in posts) {
            drawCircle(x, y, 9f, scene.solid(scene.ground))
            drawCircle(x, y, 6.5f, scene.solid(scene.ink))
        }
    }

    private fun Canvas.marble(marble: Marble) {
        val shiver = sin(scene.time * 70 + marble.x) * marble.fear * 1.6f
        val x = marble.x + shiver
        val y = marble.y
        drawCircle(x, y, RADIUS + 4, scene.solid(scene.ground))
        drawCircle(x, y, RADIUS, scene.solid(if (marble.isHome) scene.fill else scene.ink))
        val eyes = if (marble.isHome) scene.onFill else scene.ground
        for (side in listOf(-1f, 1f)) {
            if (marble.isHome) {
                // At ease, its eyes shut
                drawPath(Path().apply {
                    moveTo(x + side * 7.5f - 4.5f, y)
                    quadTo(x + side * 7.5f, y - 7, x + side * 7.5f + 4.5f, y)
                }, scene.line(eyes, 2.8f))
                continue
            }
            val threat = finger
            val towardX = (threat?.x ?: (x - 100)) - x
            val towardY = (threat?.y ?: y) - y
            val distance = hypot(towardX, towardY).coerceAtLeast(1f)
            val wide = 6f + marble.fear * 1.6f
            drawCircle(x + side * 7.5f, y - 2, wide, scene.solid(eyes))
            drawCircle(x + side * 7.5f + towardX / distance * 2.6f, y - 2 + towardY / distance * 2.6f, 3.2f - marble.fear, scene.solid(scene.ink))
        }
    }

    internal companion object {
        /** How much lower than usual the bar is, for the marbles to have room. */
        private const val BAR_Y = 184f

        @VisibleForTesting
        const val PEN_WIDTH = 176f
        private const val PEN_TOP = -100f
        private const val PEN_BOTTOM = 146f
        private const val GATE_TOP = -44f
        private const val GATE_BOTTOM = 90f
        private const val HIGHEST = -100f
        private const val LOWEST = 138f
        private const val MARGIN_DP = 48
        private const val RADIUS = 20f
        private const val SCARING = 130f
        private const val PUSH = 2600f
        private const val NUDGE = 60f
    }
}
