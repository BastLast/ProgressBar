package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.PointerIcon
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

/**
 * The arrow of a computer clicks, not the finger: slide anywhere to move it, tap to click where it points. The mouse on
 * the desk does as the finger does. A window closed opens another one, as they do.
 *
 * HARDCORE: the mouse is the wrong way round, and so is all it does. There are five windows, one of which slips away when
 * it is about to be caught; and a click beside them is a fall.
 */
class MouseArrow : Level() {
    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene65, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val crayon by lazy { Crayon(scene) }

    @VisibleForTesting
    internal val arrow = PointF(-210f, 44f)

    /** The button of the window that is open. */
    @VisibleForTesting
    internal var key = PLACES.first()
        private set
    private var open = 0
    private val windows by lazy { hard(3, PLACES.size) }
    override val fuse = 40

    private var held: PointF? = null
    private val arrowBefore = PointF()
    private var moved = 0f
    private var clicked = 0f
    private var hit = 0f
    private val wave = PointF()

    /** How much of its size a window has, and how long ago the one with eyes was first pointed at. */
    private var grown = 1f
    private var seen = -1f
    private var wonFor = 0f

    /** What a finger is worth for the arrow. */
    @VisibleForTesting
    internal val faster get() = hard(FASTER, -FASTER)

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
                    arrow.x = (arrowBefore.x + x * faster).coerceIn(-scene.reach, scene.reach - 16)
                    arrow.y = (arrowBefore.y + y * faster).coerceIn(-148f, 128f)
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
        if (isOver && hit == 0f && grown > 0.8f) {
            hit = 1f
            open++
            filled = if (open == windows) FULL else FULL * open / windows
        } else if (isHard && hit == 0f) {
            fall()
        }
    }

    private fun step(seconds: Float) {
        clicked = (clicked - seconds / WAVE_SECONDS).coerceAtLeast(0f)
        grown = min(1f, grown + seconds * 6)
        if (filled == FULL) wonFor += seconds
        if (isHard && open == SLY) slipAway(seconds)
        if (hit > 0) {
            hit -= seconds / HIT_SECONDS
            if (hit <= 0) {
                hit = 0f
                if (open < windows) {
                    key = PLACES[open]
                    grown = 0.2f
                }
            }
        }
    }

    /** Pointed at, it looks at the arrow, then goes elsewhere; once. */
    private fun slipAway(seconds: Float) {
        if (seen < 0 && hypot(arrow.x - key.first, arrow.y - key.second) < 90) seen = 0f
        if (seen < 0 || seen > 1) return
        seen += seconds / 0.35f
        if (seen > 0.5f) key = (PLACES[SLY].first + 190 * min(1f, (seen - 0.5f) * 2)) to key.second
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        computer(scene.reach, scene.edges.right + 4, scene.edges.bottom)
        if (wonFor > 0) cascade(key.first, key.second, wonFor) else dialog(key.first, key.second, grown, max(0f, hit), isOver, if (open == SLY && isHard) min(1f, seen + 1.1f) else 0f)
        deskMouse(190 + arrow.x * 0.25f * if (isHard) -1 else 1, 202 + arrow.y * 0.05f * if (isHard) -1 else 1, scene.edges.bottom, (clicked * 3 - 2).coerceAtLeast(0f), isHard)
        if (clicked > 0) ripple(wave.x, wave.y, clicked)
        arrow(arrow.x, arrow.y, (clicked * 3 - 2).coerceAtLeast(0f))
    }

    private companion object {
        const val KEY_WIDTH = 104f
        const val KEY_HEIGHT = 52f
        const val FASTER = 1.25f

        /** A finger that moves less than this has tapped. */
        const val STILL = 9f
        const val WAVE_SECONDS = 0.7f
        const val HIT_SECONDS = 0.25f

        /** Where the button of each window is, and which of them has eyes. */
        val PLACES = listOf(215f to 90f, -200f to 94f, 20f to 86f, -230f to 84f, 120f to 92f)
        const val SLY = 3
    }
}
