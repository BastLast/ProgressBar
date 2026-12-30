package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.PointerIcon
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/** The arrow of a computer clicks, not the finger: slide anywhere to move it, tap to click where it points. */
class MouseArrow : Level() {
    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene65, step = ::step, draw = { paint() }, touch = ::touch) }

    @VisibleForTesting
    internal val arrow = PointF(-210f, 70f)

    @VisibleForTesting
    internal var key = SPOTS.first()
        private set

    private var held: PointF? = null
    private val arrowBefore = PointF()
    private var moved = 0f
    private var clicked = 0f
    private var hit = 0f
    private val wave = PointF()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A real mouse moves the arrow too, and is not drawn twice
        scene.setOnHoverListener { _, event ->
            arrow.set(scene.toX(event.x), scene.toY(event.y))
            true
        }
        scene.pointerIcon = PointerIcon.getSystemIcon(this, PointerIcon.TYPE_NULL)
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                held = PointF(finger.x, finger.y)
                arrowBefore.set(arrow)
                moved = 0f
            }
            MotionEvent.ACTION_MOVE -> held?.let {
                val x = finger.x - it.x
                val y = finger.y - it.y
                moved = max(moved, hypot(x, y))
                if (moved >= STILL) {
                    val edges = scene.edges
                    arrow.x = (arrowBefore.x + x * FASTER).coerceIn(edges.left + 20, edges.right - 40)
                    arrow.y = (arrowBefore.y + y * FASTER).coerceIn(edges.top + 10, edges.bottom - 40)
                }
            }
            MotionEvent.ACTION_UP -> {
                if (held != null && moved < STILL) {
                    click()
                }
                held = null
            }
            MotionEvent.ACTION_CANCEL -> held = null
        }
    }

    private val isOver get() = abs(arrow.x - key.first) < KEY_WIDTH / 2 && abs(arrow.y - key.second) < KEY_HEIGHT / 2

    private fun click() {
        clicked = 1f
        play(Sound.CLICK)
        wave.set(arrow)
        if (isOver && hit == 0f) {
            hit = 1f
            filled += 34
        }
    }

    private fun step(seconds: Float) {
        clicked = (clicked - seconds / WAVE_SECONDS).coerceAtLeast(0f)
        if (hit > 0) {
            hit -= seconds / HIT_SECONDS
            if (hit <= 0) {
                hit = 0f
                key = SPOTS[SPOTS.indexOf(key).plus(1) % SPOTS.size]
            }
        }
    }

    private fun Canvas.paint() {
        val size = 1 - 0.1f * sin(hit * PI.toFloat())
        withTranslation(key.first, key.second) {
            withScale(size, size) {
                drawRoundRect(-KEY_WIDTH / 2, -KEY_HEIGHT / 2, KEY_WIDTH / 2, KEY_HEIGHT / 2, 20f, 20f, scene.solid(scene.fill))
                drawText("+", 0f, 8f, scene.lettering(scene.onFill, 24f))
                if (isOver) {
                    drawRoundRect(-KEY_WIDTH / 2 - 7, -KEY_HEIGHT / 2 - 7, KEY_WIDTH / 2 + 7, KEY_HEIGHT / 2 + 7, 27f, 27f, scene.line(scene.ink, 4f))
                }
            }
        }
        if (clicked > 0) {
            val away = 1 - clicked
            drawCircle(wave.x, wave.y, 6 + away * 44, scene.line(scene.ground.faded(clicked), 7f))
            drawCircle(wave.x, wave.y, 6 + away * 44, scene.line(scene.ink.faded(clicked), 3f))
        }
        val pressed = 1 - 0.28f * (clicked * 3 - 2).coerceAtLeast(0f)
        withTranslation(arrow.x, arrow.y) {
            withScale(pressed, pressed) {
                drawPath(POINTER, scene.line(scene.ground, 8f))
                drawPath(POINTER, scene.solid(scene.ink))
            }
        }
    }

    private companion object {
        const val KEY_WIDTH = 104f
        const val KEY_HEIGHT = 64f
        const val FASTER = 1.25f

        /** A finger that moves less than this has tapped. */
        const val STILL = 9f
        const val WAVE_SECONDS = 0.7f
        const val HIT_SECONDS = 0.25f
        val SPOTS = listOf(220f to 120f, -200f to 135f, 40f to 85f)

        /** The arrow everyone knows; its tip is the origin. */
        val POINTER = Path().apply {
            moveTo(0f, 0f)
            lineTo(0f, 39f)
            lineTo(9f, 31f)
            lineTo(15f, 45f)
            lineTo(23f, 41f)
            lineTo(17f, 28f)
            lineTo(29f, 28f)
            close()
        }
    }
}
