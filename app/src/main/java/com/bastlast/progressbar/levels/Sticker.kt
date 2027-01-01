package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withSave
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/**
 * The level is only printed on a poster, pinned on a wall of bricks: one pin has fallen, and that corner curls up. Peel
 * it off. Under it, the bar is already full.
 *
 * HARDCORE: there are three posters, one over the other, and each has lost another pin. Whoever pulls a corner that is
 * pinned tears it.
 */
class Sticker : Level() {
    private val wall: Scene by lazy { Scene(this, R.string.scene63, behind = true, draw = { wallOfBricks(wall) }) }
    private val scene: Scene by lazy { Scene(this, R.string.scene63, step = ::step, draw = { paint() }, touch = ::touch) }
    private val sheet by lazy {
        val edges = scene.edges
        // Always wider than the bar, which it hides
        val half = max(edges.width() / 2 - scene.dp(MARGIN_DP), scene.reach + 10)
        RectF(-half, edges.top + 14, half, edges.bottom - scene.dp(MARGIN_DP))
    }

    /** The corners that hold by nothing, from the poster on top: which way each is from the middle. */
    @VisibleForTesting
    internal val loose by lazy { if (isHard) listOf(1f to 1f, -1f to 1f, 1f to -1f).shuffled() else listOf(1f to 1f) }
    private var gone = 0
    private val corner get() = loose[gone.coerceAtMost(loose.size - 1)]

    /** How far the corner has been pulled from its place, as if it were the one at the bottom right. */
    private val pull = PointF(-LIFTED, -LIFTED * 0.8f)
    private var grip: PointF? = null
    private var tugged: PointF? = null
    private var alarmed = 0f
    private var leaving = false

    override val fuse = 25

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        wall.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        scene
    }

    /** As if the loose corner were the one at the bottom right, and back. */
    private fun turned(x: Float, y: Float) = PointF(x * corner.first, if (corner.second > 0) y else sheet.top + sheet.bottom - y)

    private fun touch(action: Int, finger: PointF) {
        if (leaving || gone == loose.size) {
            return
        }
        val at = turned(finger.x, finger.y)
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val x = sheet.right + pull.x / 2
                val y = sheet.bottom + pull.y / 2
                if (hypot(at.x - x, at.y - y) < GRIP) {
                    grip = PointF(at.x - pull.x, at.y - pull.y)
                } else if (sheet.contains(finger.x, finger.y)) {
                    // What is printed cannot be pressed, but the sheet feels it
                    alarmed = 1f
                    if (isHard && CORNERS.any { (x, y) -> hypot(finger.x - x * sheet.right, finger.y - if (y > 0) sheet.bottom else sheet.top) < GRIP }) tugged = PointF(finger.x, finger.y)
                }
            }
            MotionEvent.ACTION_MOVE -> {
                grip?.let {
                    pull.set((at.x - it.x).coerceAtMost(-LIFTED / 2), (at.y - it.y).coerceAtMost(-1f))
                    if (hypot(pull.x, pull.y) > sheet.width() * ENOUGH) {
                        leaving = true
                        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                        play(Sound.PEEL)
                        grip = null
                    }
                }
                tugged?.let { if (hypot(finger.x - it.x, finger.y - it.y) > TORN) { play(Sound.SLICE); fall() } }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> { grip = null; tugged = null }
        }
    }

    private fun step(seconds: Float) {
        // Only once the sheet hides it
        if (scene.time > 0.5f && bar.progress != FULL) {
            bar.progress = FULL
        }
        alarmed = (alarmed - seconds * 0.8f).coerceAtLeast(0f)
        if (leaving) {
            val away = hypot(pull.x, pull.y)
            val further = 1 + PEEL_SPEED * seconds / away
            pull.set(pull.x * further, pull.y * further)
            if (parts().first.isEmpty()) {
                leaving = false
                gone++
                pull.set(-LIFTED, -LIFTED * 0.8f)
                if (gone == loose.size) filled = FULL
            }
        } else if (grip == null) {
            val lifted = LIFTED + max(0f, sin(scene.time * 2.4f)) * 20 + alarmed * if (isHard) 0f else 62f
            pull.set(pull.x.towards(-lifted, 7f, seconds), pull.y.towards(-lifted * 0.8f, 7f, seconds))
        }
    }

    /** The part of the sheet still stuck, and the part folded over it, on each side of the fold. */
    private fun parts(): Pair<List<PointF>, List<PointF>> {
        val away = hypot(pull.x, pull.y)
        val x = pull.x / away
        val y = pull.y / away
        val fold = (sheet.right + pull.x / 2) * x + (sheet.bottom + pull.y / 2) * y
        val corners = listOf(PointF(sheet.left, sheet.top), PointF(sheet.right, sheet.top), PointF(sheet.right, sheet.bottom), PointF(sheet.left, sheet.bottom))
        val stuck = mutableListOf<PointF>()
        val folded = mutableListOf<PointF>()
        corners.forEachIndexed { index, corner ->
            val next = corners[(index + 1) % corners.size]
            val here = corner.x * x + corner.y * y - fold
            val there = next.x * x + next.y * y - fold
            if (here >= 0) stuck += corner else folded += PointF(corner.x - 2 * here * x, corner.y - 2 * here * y)
            if (here >= 0 != there >= 0) {
                val cut = here / (here - there)
                val crossing = PointF(corner.x + (next.x - corner.x) * cut, corner.y + (next.y - corner.y) * cut)
                stuck += crossing
                folded += crossing
            }
        }
        return stuck to folded
    }

    private fun outline(points: List<PointF>) = Path().apply {
        points.map { turned(it.x, it.y) }.forEachIndexed { index, point -> if (index == 0) moveTo(point.x, point.y) else lineTo(point.x, point.y) }
        close()
    }

    private fun Canvas.paint() {
        if (gone == loose.size) return
        // The one under it, seen as it goes
        if (gone + 1 < loose.size) poster(1)
        val (stuck, folded) = parts()
        if (stuck.isNotEmpty()) {
            val path = outline(stuck)
            drawPath(path, scene.line(scene.ground.faded(0.5f), 9f))
            withSave {
                clipPath(path)
                poster(0)
            }
        }
        val flap = outline(folded)
        drawPath(flap, scene.line(scene.shade(if (scene.isInkDark) 1f else 0f).faded(0.22f), if (scene.isInkDark) 7f else 14f))
        // The back of the paper, with the glue it was put up with
        drawPath(flap, scene.solid(scene.shade(0.62f)))
        withSave {
            clipPath(flap)
            val away = hypot(pull.x, pull.y)
            for (smear in 1..9) {
                val near = turned(sheet.right + pull.x / 2 + pull.x / away * smear * 26 - pull.y * 3, sheet.bottom + pull.y / 2 + pull.y / away * smear * 26 + pull.x * 3)
                val far = turned(sheet.right + pull.x / 2 + pull.x / away * smear * 26 + pull.y * 3, sheet.bottom + pull.y / 2 + pull.y / away * smear * 26 - pull.x * 3)
                drawLine(near.x, near.y, far.x, far.y, scene.line(scene.shade(0.54f), 9f))
            }
        }
        drawPath(flap, scene.line(scene.ground, 2.5f))
        pins(corner)
    }

    /** One pin in each corner, but for the one it has lost. */
    private fun Canvas.pins(lost: Pair<Float, Float>) {
        for (corner in CORNERS) if (corner != lost && !leaving) {
            val x = corner.first * (sheet.right - 15)
            val y = if (corner.second > 0) sheet.bottom - 15 else sheet.top + 15
            drawCircle(x + 2, y + 3, 8f, scene.solid(scene.ground.faded(0.5f)))
            drawCircle(x, y, 7.5f, scene.solid(scene.fill))
            drawCircle(x, y, 7.5f, scene.line(scene.ground, 2f))
            drawCircle(x - 2, y - 2, 2f, scene.solid(scene.ink))
        }
    }

    /** The same level as any other, down to its button, and a gentleman who would like one to press it. */
    private fun Canvas.poster(under: Int) {
        drawRect(sheet, scene.solid(scene.ground))
        drawRect(sheet, scene.solid(scene.shade(if (under == 0) 0.13f else 0.2f)))
        val buckle = sin(alarmed * 5 * PI.toFloat()) * alarmed * 0.02f
        withSave {
            scale(1 + buckle, 1 - buckle, 0f, KEY_Y)
            for (ray in 0 until RAYS step 2) {
                val from = ray * 2 * PI.toFloat() / RAYS
                val to = from + 2 * PI.toFloat() / RAYS
                drawPath(from(MAN_X, MAN_Y) { lineTo(MAN_X + 900 * cos(from), MAN_Y + 900 * sin(from)); lineTo(MAN_X + 900 * cos(to), MAN_Y + 900 * sin(to)); close() }, scene.solid(scene.ink.faded(0.05f)))
            }
            drawRoundRect(sheet.left + 9, sheet.top + 9, sheet.right - 9, sheet.bottom - 9, 8f, 8f, scene.line(scene.fill, 3f))
            drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(scene.ink))
            drawRoundRect(-scene.reach, -8f, scene.reach, 8f, 8f, 8f, scene.solid(scene.shade(0.3f)))
            drawRoundRect(-52f, KEY_Y - 32, 52f, KEY_Y + 32, 20f, 20f, scene.solid(scene.fill))
            drawText("+", 0f, KEY_Y + 8, scene.lettering(scene.onFill, 24f))
            salesman(scene, MAN_X, sheet.bottom, isWorried = grip != null && hypot(pull.x, pull.y) > 130, isGlad = alarmed > 0 && grip == null)
        }
    }

    private companion object {
        const val MARGIN_DP = 50
        const val LIFTED = 46f
        const val GRIP = 80f
        const val KEY_Y = 88f
        const val MAN_X = -190f
        const val MAN_Y = 96f
        const val RAYS = 36

        /** How far a pinned corner can be pulled before it is torn. */
        const val TORN = 26f

        /** The part of its width after which the sheet comes off by itself. */
        const val ENOUGH = 0.6f
        const val PEEL_SPEED = 2_600f
        val CORNERS = listOf(1f to 1f, -1f to 1f, 1f to -1f, -1f to -1f)
    }
}
