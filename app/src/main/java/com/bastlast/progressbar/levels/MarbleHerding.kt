package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.sin

/**
 * It is washing day, and the socks, rolled into balls, run away from the finger: come from behind, and they run into the
 * machine.
 *
 * HARDCORE: one of them is not white, and would dye all the others: it must stay out.
 */
class MarbleHerding : Level() {
    @VisibleForTesting
    internal class Marble(var x: Float, var y: Float, val isDyed: Boolean = false) {
        var speedX = 0f
        var speedY = 0f
        var isHome = false

        /** How afraid it is, from 0 to 1. */
        var fear = 0f
    }

    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene59, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }

    @VisibleForTesting
    internal val marbles by lazy {
        listOf(Marble(-60f, 60f), Marble(110f, 10f), Marble(210f, 100f)) + if (isHard) listOf(Marble(50f, 112f), Marble(140f, 70f, isDyed = true)) else emptyList()
    }
    private var finger: PointF? = null

    /** A finger that came and went between two pictures scared them all the same. */
    private var glimpsed: PointF? = null

    /** Seconds the machine has been going round. */
    private var washing = 0f
    private val washed get() = marbles.filter { !it.isDyed }

    override val fuse = 45

    /** One turn of the drum, and they are clean. */
    override val isWinSeen get() = filled < FULL || washing > 1.1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout { bar.translationY = BAR_Y * scene.unit }
    }

    private fun touch(action: Int, place: PointF) {
        if (action == MotionEvent.ACTION_DOWN) glimpsed = PointF(place.x, place.y)
        finger = if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) null else place
    }

    private fun step(seconds: Float) {
        if (filled == FULL) {
            wash(seconds)
            return
        }
        marbles.forEach { move(it, seconds) }
        glimpsed = null
        marbles.forEach { one -> marbles.filter { it !== one }.forEach { keepApart(one, it) } }
        marbles.forEach(::keepInside)
        if (marbles.any { it.isHome && it.isDyed }) {
            fall()
            return
        }
        val home = washed.count { it.isHome }
        filled = if (home == washed.size) FULL else home * hard(33, 25)
    }

    /** Round and round, all those that are in. */
    private fun wash(seconds: Float) {
        washing += seconds
        val turn = (washing * 11).coerceAtMost(7f) * seconds
        for (marble in washed) {
            val x = marble.x - drum
            val y = marble.y - MIDDLE
            marble.x = drum + x * cos(turn) - y * sin(turn)
            marble.y = MIDDLE + x * sin(turn) + y * cos(turn)
        }
    }

    private val drum get() = -scene.reach + PEN_WIDTH / 2 + 2

    private fun move(marble: Marble, seconds: Float) {
        val threat = (finger ?: glimpsed)?.takeIf { !marble.isHome }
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

    /** All that stands still, until one more is in; then the machine shakes. */
    private val room by lazy { Still(scene) { laundry(scene); if (washing == 0f) machine(marbles.count { it.isHome }) } }

    private fun Canvas.machine(home: Int) {
        val box = RectF(-scene.reach + 4, PEN_TOP - 16, -scene.reach + PEN_WIDTH, PEN_BOTTOM + 8)
        machine(scene, box, GATE_TOP, GATE_BOTTOM, drum, MIDDLE, washing, home, washed.size)
    }

    private fun Canvas.paint() {
        val home = marbles.count { it.isHome }
        if (washing == 0f) room.run { show(home) }
        drying(scene)
        val shake = if (washing > 0) sin(scene.time * 60) * 2 else 0f
        if (washing > 0) room.run { show(-1) }
        withTranslation(shake, 0f) {
            if (washing > 0) machine(home)
            marbles.filter { it.isHome }.forEach { marble(it) }
            if (washing > 0) water(scene, drum, MIDDLE, washing)
        }
        marbles.filter { !it.isHome }.forEach { marble(it) }
    }

    private fun Canvas.marble(marble: Marble) {
        val shiver = sin(scene.time * 70 + marble.x) * marble.fear * 1.6f
        val x = marble.x + shiver
        val y = marble.y
        drawCircle(x, y, RADIUS + 4, scene.solid(scene.ground))
        val isColoured = marble.isDyed || isFallen && marble.isHome
        sock(scene, x, y, RADIUS, if (isColoured) scene.fill else scene.ink, marbles.indexOf(marble), marble.x / RADIUS)
        val eyes = if (isColoured) scene.onFill else scene.ground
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
            drawCircle(x + side * 7.5f + towardX / distance * 2.6f, y - 2 + towardY / distance * 2.6f, 3.2f - marble.fear, scene.solid(if (isColoured) scene.fill else scene.ink))
        }
    }

    internal companion object {
        /** How much lower than usual the bar is, for the marbles to have room. */
        private const val BAR_Y = 184f

        @VisibleForTesting
        const val PEN_WIDTH = 176f
        private const val PEN_TOP = -100f
        private const val PEN_BOTTOM = 146f
        private const val MIDDLE = 23f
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
