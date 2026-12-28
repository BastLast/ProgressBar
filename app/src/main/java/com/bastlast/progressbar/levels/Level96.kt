package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/**
 * A glass of 5, full, a glass of 3, empty, and a bar of 2: fill the small glass, and what is left in the big one
 * is just enough. Anything else overflows, and all is poured back. Drag a glass, or touch both, one after the other.
 */
class Level96 : Level() {
    private class Glass(val x: Float, val size: Int) {
        val home = PointF(x, SHELF - size * PART / 2)
        val place = PointF(home.x, home.y)
        val top get() = home.y - size * PART / 2
        var tilt = 0f
    }

    private class Pour(val from: Int, val to: Int, val amount: Int, val x: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene96, step = ::step, draw = { paint() }, touch = ::touch) }
    private val glasses = listOf(Glass(-92f, 5), Glass(44f, 3))

    /** What the glasses hold, then the bar; and what is seen of it, a little late. */
    private val held = intArrayOf(5, 0, 0)
    private val shown = floatArrayOf(5f, 0f, 0f)
    private var chosen: Int? = null
    private var dragged: Int? = null
    private var moved = false
    private val from = PointF()
    private var pour: Pour? = null

    /** Seconds since the bar began to overflow. */
    private var spilling = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        scene.doOnLayout {
            number.translationX = bar.left.toFloat() - number.left
            bar.translationY = BAR_Y * scene.unit
        }
    }

    private fun touch(action: Int, finger: PointF) {
        if (pour != null || spilling > 0) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                dragged = target(finger, null).takeIf { it != BAR }
                moved = false
                from.set(finger)
                if (dragged == null) target(finger, null)?.let(::choose)
            }
            MotionEvent.ACTION_MOVE -> dragged?.let {
                if (hypot(finger.x - from.x, finger.y - from.y) > 14) moved = true
                if (moved) glasses[it].place.set(glasses[it].home.x + finger.x - from.x, glasses[it].home.y + finger.y - from.y)
            }
            MotionEvent.ACTION_UP -> dragged?.let { glass ->
                dragged = null
                if (moved) {
                    chosen = null
                    target(finger, glass)?.let { pour(glass, it, finger.x) }
                } else {
                    choose(glass)
                }
            }
            MotionEvent.ACTION_CANCEL -> dragged = null
        }
    }

    /** What is under the finger. */
    private fun target(finger: PointF, except: Int?): Int? = when {
        finger.y > BAR_Y - 62 && finger.y < BAR_Y + 50 -> BAR
        else -> glasses.indices.firstOrNull { it != except && abs(finger.x - glasses[it].x) < WIDTH / 2 + 16 && finger.y > glasses[it].top - 60 && finger.y < SHELF + 30 }
    }

    private fun choose(what: Int) {
        val first = chosen
        chosen = null
        if (first == null) {
            chosen = what.takeIf { it != BAR }
        } else if (first != what) {
            pour(first, what, 0f)
        }
    }

    private fun pour(source: Int, to: Int, x: Float) {
        val room = if (to == BAR) held[source] else min(held[source], glasses[to].size - held[to])
        if (room > 0) {
            pour = Pour(source, to, room, if (to == BAR) x.coerceIn(-scene.reach + 90, scene.reach - 90) else glasses[to].x)
        }
    }

    private fun step(seconds: Float) {
        pour?.let { pour(it, seconds) }
        glasses.forEachIndexed { index, glass ->
            if (pour?.from != index && !(dragged == index && moved)) {
                val lifted = if (chosen == index) 12f else 0f
                glass.place.set(glass.place.x.towards(glass.home.x, 16f, seconds), glass.place.y.towards(glass.home.y - lifted, 16f, seconds))
                glass.tilt = glass.tilt.towards(0f, 16f, seconds)
            }
        }
        if (spilling > 0) {
            spilling += seconds
            if (spilling > SPILL_SECONDS) {
                spilling = 0f
                held[0] = 5
                held[1] = 0
                held[BAR] = 0
            }
        } else if (pour == null) {
            shown.indices.forEach { shown[it] = shown[it].towards(held[it].toFloat(), 12f, seconds) }
        }
    }

    private fun pour(pour: Pour, seconds: Float) {
        val glass = glasses[pour.from]
        val way = if (pour.x >= glass.x) 1 else -1
        val lipY = if (pour.to == BAR) BAR_Y - 48 else glasses[pour.to].top - 22
        // Its lip comes above what it fills, a little aside for the water to fall in the middle
        glass.tilt = glass.tilt.towards(way * TILT, 14f, seconds)
        val angle = Math.toRadians(glass.tilt.toDouble())
        val lip = PointF(way * WIDTH / 2, -glass.size * PART / 2)
        val turnedX = (lip.x * Math.cos(angle) - lip.y * Math.sin(angle)).toFloat()
        val turnedY = (lip.x * Math.sin(angle) + lip.y * Math.cos(angle)).toFloat()
        glass.place.set(glass.place.x.towards(pour.x - way * 6 - turnedX, 16f, seconds), glass.place.y.towards(lipY - turnedY, 16f, seconds))

        val before = poured(pour)
        pour.age += seconds
        val now = poured(pour)
        shown[pour.from] -= now - before
        shown[pour.to] += now - before
        if (pour.age > LIFT_SECONDS + POUR_SECONDS) {
            held[pour.from] -= pour.amount
            held[pour.to] += pour.amount
            this.pour = null
            if (pour.to == BAR) judge()
        }
    }

    private fun poured(pour: Pour) = ((pour.age - LIFT_SECONDS) / POUR_SECONDS).coerceIn(0f, 1f) * pour.amount

    private fun judge() {
        if (held[BAR] == PARTS) {
            filled = FULL
        } else {
            spilling = 0.01f
            shake()
            play(Sound.DROP)
        }
    }

    private fun Canvas.paint() {
        drawLine(-172f, SHELF + 5, 124f, SHELF + 5, scene.line(scene.shade(0.6f), 4f))
        bar()
        pour?.takeIf { it.age in LIFT_SECONDS..LIFT_SECONDS + POUR_SECONDS }?.let {
            val bottom = if (it.to == BAR) BAR_Y else SHELF - shown[it.to] * PART
            val top = if (it.to == BAR) BAR_Y - 46 else glasses[it.to].top - 20
            drawLine(it.x, top, it.x, bottom, scene.line(scene.fill, 9f))
        }
        val front = pour?.from ?: dragged ?: 0
        glass(1 - front)
        glass(front)
    }

    private fun Canvas.bar() {
        val reach = scene.reach
        val shaken = if (spilling > 0) sin(spilling * 45) * (SPILL_SECONDS - spilling).coerceAtLeast(0f) * 9 else 0f
        withTranslation(shaken, BAR_Y) {
            drawRoundRect(-reach, -THICK, reach, THICK, THICK, THICK, scene.solid(scene.track))
            if (shown[BAR] > 0.02f) {
                val end = -reach + 2 * reach * (shown[BAR] / PARTS).coerceAtMost(1f)
                withClip(Path().apply { addRoundRect(-reach, -THICK, reach, THICK, THICK, THICK, Path.Direction.CW) }) {
                    drawRect(-reach, -THICK, end, THICK, scene.solid(scene.fill))
                }
            }
            drawRoundRect(-reach, -THICK, reach, THICK, THICK, THICK, scene.line(scene.ink, 4f))
            // Two parts, each as much as one of the marks of the glasses
            drawLine(0f, -THICK, 0f, THICK, scene.line(scene.ground, 11f))
            drawLine(0f, -THICK, 0f, THICK, scene.line(scene.ink, 4f))
        }
        // What does not fit runs over both ends
        val over = shown[BAR] - PARTS
        if (over > 0.05f) {
            for (drop in 0 until 14) {
                val age = (scene.time * 1.7f + drop * 0.37f) % 1
                val side = if (drop % 2 == 0) 1 else -1
                val x = side * (reach - 18 + (drop % 5) * 5 + age * 20)
                val y = BAR_Y - THICK - 26 * sin(age * 3.1f) + age * age * 70
                drawCircle(x, y, 6f - drop % 3, scene.solid(scene.fill))
            }
        }
    }

    private fun Canvas.glass(index: Int) {
        val glass = glasses[index]
        val half = WIDTH / 2
        val high = glass.size * PART / 2
        withTranslation(glass.place.x, glass.place.y) {
            withRotation(glass.tilt) {
                val inside = Path().apply {
                    moveTo(-half, -high)
                    lineTo(-half, high - 10)
                    quadTo(-half, high, -half + 10, high)
                    lineTo(half - 10, high)
                    quadTo(half, high, half, high - 10)
                    lineTo(half, -high)
                }
                drawPath(inside, scene.solid(scene.ground))
                if (shown[index] > 0.03f) {
                    val surface = high - shown[index] * PART
                    withClip(inside) {
                        // Water stays level in a leaning glass
                        withRotation(-glass.tilt, 0f, surface) { drawRect(-400f, surface, 400f, surface + 400, scene.solid(scene.fill)) }
                    }
                }
                for (mark in 1 until glass.size) {
                    val y = high - mark * PART
                    drawLine(-half, y, -half + 30, y, scene.line(scene.ground, 9f))
                    drawLine(-half, y, -half + 28, y, scene.line(scene.ink, 3.5f))
                }
                drawPath(inside, scene.line(scene.ink, if (chosen == index) 9f else 5f))
            }
        }
    }

    private companion object {
        /** The bar among what holds water, and how much it takes. */
        const val BAR = 2
        const val PARTS = 2

        /** The height of one part in a glass. */
        const val PART = 30f
        const val WIDTH = 100f
        const val SHELF = 48f
        const val BAR_Y = 150f
        const val THICK = 17f
        const val TILT = 72f
        const val LIFT_SECONDS = 0.28f
        const val POUR_SECONDS = 0.5f
        const val SPILL_SECONDS = 1f
    }
}
