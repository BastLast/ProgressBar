package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.PointF
import android.graphics.Shader
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withSave
import androidx.core.graphics.withSkew
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random

/**
 * The bar is the surface of a pond, by a haunted house. A ghost is only seen in it: touch it above the water, where the
 * real one should be. It goes elsewhere each time it is found.
 *
 * HARDCORE: it no longer stays still, there is less room around it, and a finger that finds nothing falls.
 */
class PondReflection : Level() {
    private class Ripple(val x: Float, val y: Float, val strength: Float, var age: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene62, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private var found = 0
    private var wave = 0f

    /** Seconds since it was last found, for as long as it is seen above, and since it came where it is. */
    private var caught: Float? = null
    private var isGoing = false
    private var shown = 0f

    /** From 1 to 0 while it laughs at a finger in the water. */
    private var laugh = 0f
    private val ripples = mutableListOf<Ripple>()
    private val times get() = hard(SPOTS.size, 5)
    private val gain get() = hard(34, 20)
    private val drift = Random.nextFloat() * 6

    override val fuse = 25

    /** Until it has given itself up. */
    override val isWinSeen get() = filled < FULL || (caught ?: 9f) > 1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    /** Where it is, above the water. */
    @VisibleForTesting
    internal fun ghost(): PointF {
        val (x, y) = SPOTS[found % SPOTS.size]
        if (!isHard) return PointF(x, y)
        val time = scene.time + drift + found * 2.3f
        return PointF(x * (if (found % 2 == 0) 0.85f else 1f) + sin(time * 0.9f) * 46, -84 + sin(time * 1.5f) * 26)
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN || isGoing || filled == FULL) {
            return
        }
        val at = ghost()
        if (abs(finger.x - at.x) < hard(REACH_X, 56f) && abs(finger.y - at.y) < hard(REACH_Y, 48f)) {
            caught = 0f
            isGoing = true
            place.set(at)
            ripples += Ripple(at.x, -at.y, 1f)
            scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            filled += gain
        } else if (finger.y > 0) {
            wave = 1f
            laugh = 1f
            ripples += Ripple(finger.x, finger.y, 1f)
        } else {
            // A touch above the water has its reflection too
            ripples += Ripple(finger.x, -finger.y, 0.5f)
            fall()
        }
    }

    /** Where it was found. */
    private val place = PointF()

    private fun step(seconds: Float) {
        wave *= exp(-seconds * 1.8f)
        laugh = (laugh - seconds * 0.9f).coerceAtLeast(0f)
        shown = (shown + seconds * 4).coerceAtMost(1f)
        caught = caught?.plus(seconds)?.let { age ->
            if (isGoing && age > GOES_SECONDS && filled < FULL) {
                isGoing = false
                shown = 0f
                found = (found + 1) % times
                play(Sound.DROP)
            }
            age.takeIf { it < CAUGHT_SECONDS || filled == FULL }
        }
        ripples.forEach { it.age += seconds }
        ripples.removeAll { it.age > RIPPLE_SECONDS }
    }

    private fun Canvas.paint() {
        val pond = scene.edges
        bank()
        drawRect(pond.left, 0f, pond.right, pond.bottom, scene.solid(scene.shade(0.1f)))
        withClip(pond.left, 0f, pond.right, pond.bottom) {
            withSkew(sway(0.25f), 0f) {
                withSave {
                    scale(1f, -1f)
                    bank()
                    drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(scene.ink))
                }
            }
            drawRect(pond.left, 0f, pond.right, pond.bottom, scene.solid(scene.ink).apply {
                shader = LinearGradient(0f, 0f, 0f, pond.bottom, scene.shade(0.24f).faded(0.55f), scene.shade(0.03f).faded(0.95f), Shader.TileMode.CLAMP)
            })
            val age = caught
            val at = if (isGoing) place else ghost()
            val seen = if (isGoing) 1 - (age ?: 0f) * 4 else shown
            if (seen > 0) withTranslation(at.x, -at.y) {
                withSkew(sway(1f), 0f) {
                    withSave {
                        scale(1f, -1f)
                        ghost(seen.coerceAtMost(1f) * 0.8f, isFound = false)
                    }
                }
            }
            glints()
            ripples.forEach { ripple(it) }
        }
        caught?.let { age ->
            // It was there all along
            val gone = if (filled == FULL) 0f else ((age - 0.45f) * 4).coerceIn(0f, 1f)
            withTranslation(place.x, place.y - 16 * sin((age * 4).coerceAtMost(1f) * PI.toFloat())) { ghost(1 - gone, isFound = true) }
        }
    }

    private fun sway(share: Float) = (sin(scene.time * 1.7f) * 0.05f + sin(scene.time * 17) * wave * 0.25f) * share

    /** All that stands by the water: a house one would rather not enter, a dead tree, and reeds. */
    private fun Canvas.bank() {
        val dark = scene.shade(0.3f)
        for ((index, star) in STARS.withIndex()) drawCircle(star.first, star.second, 1.6f + index % 2, scene.solid(scene.ink.faded(0.35f + 0.25f * sin(scene.time * 1.4f + index * 2))))
        drawPath(HILL, scene.solid(scene.shade(0.17f)))
        withTranslation(HOUSE_X, 0f) {
            drawPath(TREE, scene.line(scene.shade(0.22f), 6f))
            drawPath(TWIGS, scene.line(scene.shade(0.22f), 3.5f))
            drawPath(HOUSE, scene.solid(dark))
            drawPath(ROOFS, scene.line(scene.ground, 5f))
            drawPath(ROOFS, scene.solid(scene.shade(0.42f)))
            val isLit = sin(scene.time * 2.3f) + sin(scene.time * 7.1f) > -1.2f
            for ((index, x) in listOf(-26f, 6f, 38f).withIndex()) {
                drawRoundRect(x - 7, -52f, x + 7, -32f, 6f, 6f, scene.solid(if (index == 1 && !isLit) scene.ground else scene.fill))
                drawLine(x, -52f, x, -32f, scene.line(dark, 2f))
            }
            drawCircle(42f, -88f, 6f, scene.solid(scene.fill))
            drawPath(DOOR, scene.solid(scene.ground))
        }
        for ((index, x) in REEDS.withIndex()) {
            val lean = sin(scene.time * 1.2f + index) * 3
            val long = 34f + index % 3 * 11
            drawPath(from(x, 0f) { quadTo(x, -long / 2, x + lean, -long) }, scene.line(scene.shade(0.3f), 3f))
            drawLine(x + lean, -long, x + lean * 1.4f, -long - 13, scene.line(scene.shade(0.45f), 7f))
        }
    }

    private fun Canvas.ghost(seen: Float, isFound: Boolean) {
        val giggle = if (laugh > 0) sin(scene.time * 30) * 2.5f * laugh else 0f
        withRotation(sin(scene.time * 2) * 5 + giggle) {
            translate(0f, sin(scene.time * 2.7f) * 3)
            for (side in listOf(-1f, 1f)) {
                val up = if (isFound) -26f else 4 + sin(scene.time * 5 + side) * 5
                drawLine(side * 26, 2f, side * 42, up, scene.line(scene.ink.faded(seen), 15f))
            }
            drawPath(SHEET, scene.solid(scene.ink.faded(seen)))
            val dark = scene.ground.faded(seen)
            for (side in listOf(-1f, 1f)) {
                if (laugh > 0) drawPath(from(side * 12 - 7, -10f) { quadTo(side * 12, -20f, side * 12 + 7, -10f) }, scene.line(dark, 4f))
                else drawOval(side * 12 - 5, if (isFound) -25f else -22f, side * 12 + 5, -6f, scene.solid(dark))
                drawOval(side * 23 - 5, -6f, side * 23 + 5, 1f, scene.solid(scene.fill.faded(seen)))
            }
            if (isFound) {
                drawOval(-6f, 0f, 6f, 14f, scene.solid(dark))
            } else {
                // It puts its tongue out at who looks for it in the water
                drawPath(GRIN, scene.solid(dark))
                drawRoundRect(-5f, 6f, 6f, 20f + sin(scene.time * 9) * 2, 6f, 6f, scene.solid(scene.fill.faded(seen)))
            }
        }
    }

    /** Short lines of light drifting on the water, wider when they are nearer. */
    private fun Canvas.glints() {
        val side = scene.edges.right
        for (glint in 0 until GLINTS) {
            val depth = 22f + glint * 31
            val x = (glint * 0.37f % 1 * 2 - 1) * side * 0.85f + sin(scene.time * 0.5f + glint * 2) * 14
            val half = 16 + depth * 0.16f
            drawLine(x - half, depth, x + half, depth, scene.line(scene.ink.faded(0.12f + 0.1f * sin(scene.time + glint)), 2f))
        }
    }

    private fun Canvas.ripple(ripple: Ripple) {
        for (ring in 0..1) {
            val size = (ripple.age - ring * 0.18f) * 95
            if (size > 0) {
                val fading = (1 - ripple.age / RIPPLE_SECONDS) * ripple.strength
                drawOval(ripple.x - size, ripple.y - size * 0.38f, ripple.x + size, ripple.y + size * 0.38f, scene.line(scene.ink.faded(fading * 0.8f), 3f))
            }
        }
    }

    internal companion object {
        /** Away from the clue, which comes at the top right, and from the number. */
        val SPOTS = listOf(-205f to -62f, -285f to -104f, -140f to -84f)
        private const val REACH_X = 66f
        private const val REACH_Y = 52f
        private const val GLINTS = 7
        private const val GOES_SECONDS = 0.25f
        private const val CAUGHT_SECONDS = 0.7f
        private const val RIPPLE_SECONDS = 1.1f
        private const val HOUSE_X = 232f
        private val STARS = listOf(-330f to -120f, -240f to -150f, -120f to -140f, 90f to -148f, 150f to -112f, 330f to -138f, 372f to -96f)
        private val REEDS = listOf(-372f, -360f, -346f, 62f, 76f, 92f, 366f)
        private val SHEET = told("M -34 38 C -40 -10 -30 -46 0 -46 C 30 -46 40 -10 34 38 Q 26 25 17 38 Q 8 50 0 38 Q -8 25 -17 38 Q -26 50 -34 38 Z")
        private val GRIN = told("M -13 1 Q 0 6 13 1 Q 10 15 0 15 Q -10 15 -13 1 Z")
        private val HILL = told("M 96 0 C 130 -18 170 -22 232 -22 C 300 -22 340 -14 372 0 Z")
        private val HOUSE = told("M -46 -16 L -42 -66 L 20 -66 L 22 -100 L 60 -100 L 64 -16 Z")
        private val ROOFS = told("M -56 -62 L -20 -102 L 4 -102 L 30 -62 Z M 14 -98 L 42 -142 L 70 -98 Z")
        private val DOOR = told("M -2 -16 L -2 -24 Q 6 -32 14 -24 L 14 -16 Z")
        private val TREE = told("M -82 -14 C -78 -40 -92 -50 -86 -84")
        private val TWIGS = told("M -84 -52 Q -104 -62 -106 -82 M -88 -66 Q -70 -76 -70 -96 M -86 -84 L -96 -104 M -86 -84 L -78 -108")
    }
}
