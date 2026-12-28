package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/** The bar is not small, it is far away: slide it along the road, until it is as wide as the dashes. */
class Level82 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene82, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val dashes = DashPathEffect(floatArrayOf(5f, 13f), 0f)

    /** Where the bar is on the road, and how far aside. */
    private var y = FAR
    private var x = 0f
    private var grip: PointF? = null

    /** Where it stops, as near as the edge that belongs to Android allows. */
    private val near get() = scene.edges.bottom - scene.dp(EDGE_DP)

    /** The size of what is on the road, from 0 at the horizon to 1. */
    private fun size(y: Float) = (y - HORIZON) / (near - HORIZON)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val isOnIt = abs(finger.x - x) < max(scene.dp(65), scene.reach * size(y)) && abs(finger.y - y) < scene.dp(45)
                grip = if (isOnIt) PointF(finger.x - x, finger.y - y) else null
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                y = (finger.y - it.y).coerceIn(FAR, near)
                // Sideways it only follows the road, which is not what makes it grow
                val aside = ASIDE * size(y)
                x = (finger.x - it.x).coerceIn(-aside, aside)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun step(seconds: Float) {
        if (y > near - 4) {
            arrive()
            return
        }
        if (grip == null) {
            // It comes a little nearer, then goes back
            y = y.towards(FAR + max(0f, sin(scene.time * 2.4f)) * 9, 5f, seconds)
            x = x.towards(0f, 6f, seconds)
        }
        filled = (size(y) * FULL).toInt().coerceAtMost(FULL - 1)
    }

    /** The bar of the game is where the player brought it: it overflows from there. */
    private fun arrive() {
        y = near
        x = 0f
        grip = null
        bar.translationY = near * scene.unit
        bar.isVisible = true
        filled = FULL
    }

    private fun Canvas.paint() {
        val edges = scene.edges
        drawLine(edges.left, HORIZON, edges.right, HORIZON, scene.line(scene.shade(0.5f), 3f))
        val farHalf = 5f
        val bottomHalf = farHalf + (scene.reach + SHOULDER) * size(edges.bottom)
        val road = Path().apply {
            moveTo(-farHalf, HORIZON)
            lineTo(farHalf, HORIZON)
            lineTo(bottomHalf, edges.bottom)
            lineTo(-bottomHalf, edges.bottom)
            close()
        }
        drawPath(road, scene.solid(scene.shade(0.17f)))
        // Marks as long as one another, seen from ever further
        var away = 0.86f
        while (away < 14) {
            val top = HORIZON + (near - HORIZON) / (away + 0.32f)
            val bottom = HORIZON + (near - HORIZON) / away
            val mark = Path().apply {
                moveTo(-9 * size(top), top)
                lineTo(9 * size(top), top)
                lineTo(9 * size(bottom), bottom)
                lineTo(-9 * size(bottom), bottom)
                close()
            }
            drawPath(mark, scene.solid(scene.shade(0.5f)))
            away += 0.7f
        }
        place()
        val half = max(20f, scene.reach * size(y))
        val thick = 5 + (scene.dp(16) - 5) * size(y)
        // A thin blank all around, against the marks of the road
        drawRoundRect(x - half - 3, y - thick / 2 - 3, x + half + 3, y + thick / 2 + 3, thick, thick, scene.solid(scene.shade(0.17f)))
        drawRoundRect(x - half, y - thick / 2, x + half, y + thick / 2, thick / 2, thick / 2, scene.solid(scene.fill))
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
        const val FAR = -16f
        const val EDGE_DP = 56
        const val SHOULDER = 24f
        const val ASIDE = 45f
    }
}
