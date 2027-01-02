package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/**
 * A USB key never goes in at the first try, nor once flipped: it has to be flipped again. The bar is the battery of a
 * robot, which sleeps until the key is in its side.
 *
 * HARDCORE: it is refused four times, a lamp for each, and never twice by the same side: the robot would not forgive it.
 */
class UsbKey : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene81, step = ::step, draw = { paint() }, touch = ::touch) }

    private var isFaceUp = true
    private var turned = 0f

    /** The sides already tried, and whether the key was flipped since both were. */
    private val tried = mutableSetOf<Boolean>()
    private var ready = false

    /** How far the key is from its place, towards the socket. */
    private var way = 0f
    private var grip: Float? = null
    private val down = PointF()
    private var moved = false
    private var bump = 0f
    private var inside = false

    /** How many times it was refused, by which side the last time, and how many lamps that is worth in the hard version. */
    private var refused = 0
    private var last: Boolean? = null
    private val robot by lazy { Robot(scene, lamps = if (isHard) REFUSALS else 0) }

    override val fuse = 25

    /** Until the robot has stretched. */
    override val isWinSeen get() = filled < FULL || robot.awakeFor > 0.9f
    private var flow = 0f

    private val home get() = -scene.reach + BODY / 2
    private val contact get() = SOCKET - PLUG - BODY / 2 - home

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        if (inside) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val x = finger.x - home - way
                grip = if (x > -BODY / 2 - 30 && x < BODY / 2 + PLUG + 30 && abs(finger.y - MIDDLE) < 75) finger.x - way else null
                down.set(finger)
                moved = false
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                moved = moved || hypot(finger.x - down.x, finger.y - down.y) > STILL
                if (moved) push(finger.x - it)
            }
            MotionEvent.ACTION_UP -> {
                if (grip != null && !moved) flip()
                grip = null
            }
            MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun flip() {
        isFaceUp = !isFaceUp
        ready = tried.size == 2 && refused >= hard(2, REFUSALS)
    }

    private fun push(to: Float) {
        way = to.coerceIn(0f, contact)
        if (to < contact + FORCE) {
            return
        }
        grip = null
        if (ready) {
            inside = true
        } else {
            if (isHard && last == isFaceUp) {
                fall()
                return
            }
            last = isFaceUp
            refused++
            tried += isFaceUp
            bump = 1f
            shake()
        }
    }

    private fun step(seconds: Float) {
        robot.step(seconds, bump, isAwake = flow == 1f, isCross = isHard && last == isFaceUp && way > contact * 0.35f)
        turned = turned.towards(if (isFaceUp) 0f else 1f, 12f, seconds)
        bump = (bump - seconds * 2.4f).coerceAtLeast(0f)
        if (inside) {
            way = (way + seconds * 260).coerceAtMost(contact + PLUG)
            if (way == contact + PLUG) {
                flow = (flow + seconds * 3).coerceAtMost(1f)
            }
            if (flow == 1f) {
                filled = FULL
            }
        } else if (grip == null) {
            way = way.towards(0f, 7f, seconds)
        }
    }

    private fun Canvas.paint() {
        val jolt = sin(bump * 6 * PI.toFloat()) * bump * 6
        withTranslation(0f, MIDDLE) {
            robot.run { paint(SOCKET, scene.reach, jolt / 2, refused) }
            withTranslation(jolt / 2) { socket(behind = true) }
            // After two failures the key fidgets, as if to ask for one more try
            val begging = if (tried.size == 2 && refused >= hard(2, REFUSALS) && !ready && grip == null) max(0f, sin(scene.time * 2.4f) - 0.6f) * sin(scene.time * 42) * 9 else 0f
            withTranslation(home + way - abs(jolt)) {
                withRotation(begging) { withScale(1f, max(0.05f, abs(cos(turned * PI.toFloat())))) { key(turned < 0.5f) } }
            }
            withTranslation(jolt / 2) { socket(behind = false) }
        }
    }

    /** The plug slides between the back of the socket and its front. */
    private fun Canvas.socket(behind: Boolean) {
        val end = scene.reach
        if (behind) {
            drawRoundRect(SOCKET, -23f, SOCKET + PLUG + 14, 23f, 4f, 4f, scene.solid(scene.track))
            return
        }
        val body = Path().apply {
            addRoundRect(SOCKET + 14, -46f, end, 46f, floatArrayOf(10f, 10f, 24f, 24f, 24f, 24f, 10f, 10f), Path.Direction.CW)
        }
        drawPath(body, scene.solid(scene.ground))
        drawPath(body, scene.solid(scene.track))
        withClip(body) {
            drawRect(SOCKET, -46f, SOCKET + 14 + (end - SOCKET - 14) * flow, 46f, scene.solid(scene.fill))
        }
        drawPath(body, scene.line(scene.shade(0.55f), 4f))
        drawRoundRect(SOCKET - 4, -36f, SOCKET + 16, 36f, 6f, 6f, scene.solid(scene.shade(0.55f)))
        drawRoundRect(SOCKET - 4, -25f, SOCKET + 4, 25f, 3f, 3f, scene.solid(scene.ground))
    }

    /** Its origin is the middle of its body. */
    private fun Canvas.key(faceUp: Boolean) {
        val half = BODY / 2
        drawRoundRect(half - 6, -23f, half + PLUG, 23f, 4f, 4f, scene.solid(scene.shade(0.78f)))
        for (hole in listOf(-11f, 11f)) {
            drawRect(half + 24, hole - 5, half + 35, hole + 5, scene.solid(scene.ground))
        }
        if (!faceUp) {
            // The seam of the metal is on this side
            drawLine(half + 2, 0f, half + PLUG - 2, 0f, scene.line(scene.ground, 2f))
        }
        drawRoundRect(-half, -36f, half, 36f, 16f, 16f, scene.solid(scene.fill))
        drawCircle(-half + 18, 0f, 6f, scene.solid(scene.ground))
        if (faceUp) trident() else {
            for (ridge in 0..3) {
                drawLine(4f + ridge * 13, -16f, 4f + ridge * 13, 16f, scene.line(scene.onFill, 4f))
            }
        }
    }

    /** The sign of USB, on one side only. */
    private fun Canvas.trident() {
        val branches = Path().apply {
            moveTo(-26f, 0f)
            lineTo(48f, 0f)
            moveTo(-10f, 0f)
            lineTo(4f, -14f)
            lineTo(20f, -14f)
            moveTo(4f, 0f)
            lineTo(18f, 14f)
            lineTo(30f, 14f)
        }
        drawPath(branches, scene.line(scene.onFill, 4f))
        drawCircle(-28f, 0f, 7f, scene.solid(scene.onFill))
        drawCircle(22f, -14f, 5f, scene.solid(scene.onFill))
        drawRect(28f, 9f, 38f, 19f, scene.solid(scene.onFill))
        drawPath(Path().apply {
            moveTo(46f, -8f)
            lineTo(60f, 0f)
            lineTo(46f, 8f)
            close()
        }, scene.solid(scene.onFill))
    }

    private companion object {
        const val MIDDLE = 45f
        const val BODY = 160f
        const val PLUG = 66f
        const val SOCKET = 20f
        const val STILL = 9f
        const val REFUSALS = 4

        /** How much further than the socket the finger goes before the key butts. */
        const val FORCE = 6f
    }
}
