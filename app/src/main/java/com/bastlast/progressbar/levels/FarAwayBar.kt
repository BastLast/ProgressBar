package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max

/**
 * The bar is not small, it is far away, and it will not come: it gives a little and springs back. The player goes to
 * it, by pulling the road towards oneself, stroke after stroke, until the bar is as wide as the dashes.
 *
 * HARDCORE: hedgehogs cross. One waits at the side first; as long as it is on the road, whoever goes on is a danger, and
 * that is a fall. And the road rolls back sooner.
 */
class FarAwayBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene82, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val dashes = DashPathEffect(floatArrayOf(5f, 13f), 0f)

    @VisibleForTesting
    internal val hedgehog by lazy { if (isHard) Hedgehog(scene) else null }
    override val fuse = 45

    /**
     * How far the player went along the road, and how fast. The unit is the distance from the eye to the dashed
     * outline: what lies twice as far is seen twice as small.
     */
    private var way = 0f
    private var speed = 0f
    private var last = 0f

    /** Where the finger last was on the road, or null. */
    private var held: Float? = null

    /** Seconds since the road was let go. */
    private var alone = 0f

    /** Where the finger took the bar, if it did, and how much the bar gives. */
    private var grip: PointF? = null
    private val pull = PointF()

    /** Where the bar goes, as near as the edge that belongs to Android allows. */
    private val near get() = scene.edges.bottom - scene.dp(EDGE_DP)

    /** The size of the bar, 1 being its real one. */
    private val size get() = 1 / (FAR - way)

    /** The height on the screen of what is seen at this size, from 0 at the horizon to 1 at the dashed outline. */
    private fun y(size: Float) = HORIZON + (near - HORIZON) * size

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
        // Beside the sky, and not over the end of the road
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = ConstraintLayout.LayoutParams.UNSET
        }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val isOnBar = abs(finger.x) < scene.reach * size + scene.dp(28) && abs(finger.y - y(size)) < scene.dp(28)
                if (isOnBar) grip = PointF(finger.x, finger.y) else if (finger.y > HORIZON) held = finger.y
            }
            MotionEvent.ACTION_MOVE -> {
                grip?.let { pull.set(give(finger.x - it.x), give(finger.y - it.y)) }
                held?.let {
                    way = (way + distance(it) - distance(finger.y)).coerceIn(0f, FAR - 1)
                    held = finger.y
                }
            }
            // Another finger may stay: the next stroke is for a new one
            MotionEvent.ACTION_POINTER_UP -> held = null
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (grip != null && pull.length() > GIVEN / 2) shake()
                grip = null
                held = null
            }
        }
    }

    /** However hard it is pulled, the bar only gives so much. */
    private fun give(pulled: Float) = GIVEN * (1 - exp(-abs(pulled) / 50)) * if (pulled < 0) -1 else 1

    /**
     * How far is the road under the finger, for it to stay there while it is pulled. By the horizon, where a hair
     * is a mile, it does not follow as fast.
     */
    private fun distance(finger: Float): Float {
        val size = (finger - HORIZON) / (near - HORIZON)
        return if (size > STEADY) 1 / size else (2 - size / STEADY) / STEADY
    }

    private fun step(seconds: Float) {
        if (filled == FULL) {
            return
        }
        if (held != null) {
            alone = 0f
            speed = speed.towards(((way - last) / seconds.coerceAtLeast(0.001f)).coerceIn(-FASTEST, FASTEST), 18f, seconds)
        } else {
            // It keeps rolling a little; left alone for long, it slowly rolls back
            alone += seconds
            speed = speed.towards(if (alone > hard(PATIENCE, 1.5f)) -BACKWARDS else 0f, 3.5f, seconds)
            way = (way + speed * seconds).coerceIn(0f, FAR - 1)
        }
        if (hedgehog?.live(seconds, way, left = FAR - 1 - way) == true) {
            fall()
            return
        }
        last = way
        if (grip == null) pull.set(pull.x.towards(0f, 14f, seconds), pull.y.towards(0f, 14f, seconds))
        if (size > THERE) arrive() else filled = (way / (FAR - 1) * FULL).toInt().coerceAtMost(FULL - 1)
    }

    /** The bar of the game is where the player went: it overflows from there. */
    private fun arrive() {
        way = FAR - 1
        pull.set(0f, 0f)
        bar.translationY = near * scene.unit
        bar.isVisible = true
        filled = FULL
    }

    private fun Canvas.paint() {
        val edges = scene.edges
        val nearest = (edges.bottom - HORIZON) / (near - HORIZON)
        drawLine(edges.left, HORIZON, edges.right, HORIZON, scene.line(scene.shade(0.5f), 3f))
        drawPath(slab(HALF_FAR, 0f, HALF_FAR + (scene.reach + SHOULDER) * nearest, nearest), scene.solid(scene.shade(0.17f)))
        marks(nearest)
        for (tree in 0..TREES) tree(tree)
        place()
        val half = max(20f, scene.reach * size)
        val thick = 5 + (scene.dp(16) - 5) * size
        // Its shake is that of the bar of the game, which is hidden
        val x = pull.x + bar.translationX / scene.unit
        val y = y(size) + pull.y
        // A thin blank all around, against the marks of the road
        drawRoundRect(x - half - 3, y - thick / 2 - 3, x + half + 3, y + thick / 2 + 3, thick, thick, scene.solid(scene.shade(0.17f)))
        drawRoundRect(x - half, y - thick / 2, x + half, y + thick / 2, thick / 2, thick / 2, scene.solid(scene.fill))
        // Always nearer than the bar
        hedgehog?.let {
            val size = 1 / max(0.5f, it.away - way)
            it.draw(this, it.across * (HALF_FAR + (scene.reach + SHOULDER + 10) * size), y(size), size * 1.5f)
        }
    }

    /** What lies on the road around its middle, from a size to a nearer one. */
    private fun slab(farHalf: Float, far: Float, nearHalf: Float, near: Float) = Path().apply {
        moveTo(-farHalf, y(far))
        lineTo(farHalf, y(far))
        lineTo(nearHalf, y(near))
        lineTo(-nearHalf, y(near))
        close()
    }

    /** Marks as long as one another, that slide by. */
    private fun Canvas.marks(nearest: Float) {
        var away = 0.3f - way % 1
        while (away < SIGHT) {
            val far = 1 / (away + MARK)
            if (away + MARK > 0 && far < nearest) {
                val close = if (away > 1 / nearest) 1 / away else nearest
                drawPath(slab(9 * far, far, 9 * close, close), scene.solid(scene.shade(0.5f)))
            }
            away++
        }
    }

    /** Trees on both sides, no two at the same distance. */
    private fun Canvas.tree(index: Int) {
        // The furthest first
        val away = (TREES - index) * 1.1f + 0.75f - way
        if (away < 0.45f || away > SIGHT) {
            return
        }
        val size = 1 / away
        val side = if (index % 2 == 0) -1 else 1
        val x = side * (HALF_FAR + (scene.reach + SHOULDER + 34 + index * 37 % 60) * size)
        val foot = y(size)
        val high = (66 + index * 53 % 40) * size
        drawLine(x, foot, x, foot - high, scene.line(scene.shade(0.5f), 9 * size))
        drawOval(x - high * 0.3f, foot - high * 1.5f, x + high * 0.3f, foot - high * 0.45f, scene.solid(scene.shade(0.5f)))
    }

    /** Where the bar should be, and how wide. */
    private fun Canvas.place() {
        val half = scene.dp(8) + 6
        val outline = scene.line(scene.ink, 3.5f).apply { pathEffect = dashes }
        drawRoundRect(-scene.reach - 6, near - half, scene.reach + 6, near + half, half, half, outline)
        outline.pathEffect = null
    }

    private companion object {
        const val HORIZON = -32f

        /** How far the bar is at first, and how big it must look to be there. */
        const val FAR = 18f
        const val THERE = 0.96f
        const val EDGE_DP = 56
        const val SHOULDER = 24f
        const val HALF_FAR = 5f

        /** Above this size, the road stays under the finger. */
        const val STEADY = 0.35f
        const val GIVEN = 16f

        const val FASTEST = 4f
        const val PATIENCE = 5f
        const val BACKWARDS = 0.4f

        const val MARK = 0.4f
        const val SIGHT = 26f
        const val TREES = 38
    }
}
