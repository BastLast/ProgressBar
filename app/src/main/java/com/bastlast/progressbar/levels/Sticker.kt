package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.graphics.Shader
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withSave
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sin

/** The level is only printed on a sticker: peel it off by its corner. Under it, the bar is already full. */
class Sticker : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene63, step = ::step, draw = { paint() }, touch = ::touch) }
    private val sheet by lazy {
        val edges = scene.edges
        // Always wider than the bar, which it hides
        val half = max(edges.width() / 2 - scene.dp(MARGIN_DP), scene.reach + 10)
        RectF(-half, edges.top + 14, half, edges.bottom - scene.dp(MARGIN_DP))
    }

    /** How far the corner has been pulled from its place. */
    private val pull = PointF(-LIFTED, -LIFTED * 0.8f)
    private var grip: PointF? = null
    private var alarmed = 0f
    private var leaving = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        if (leaving) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val x = sheet.right + pull.x / 2
                val y = sheet.bottom + pull.y / 2
                if (hypot(finger.x - x, finger.y - y) < GRIP) {
                    grip = PointF(finger.x - pull.x, finger.y - pull.y)
                } else if (sheet.contains(finger.x, finger.y)) {
                    // What is printed cannot be pressed, but the sheet feels it
                    alarmed = 1f
                }
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                pull.set((finger.x - it.x).coerceAtMost(-LIFTED / 2), (finger.y - it.y).coerceAtMost(-1f))
                if (hypot(pull.x, pull.y) > sheet.width() * ENOUGH) {
                    leaving = true
                    play(Sound.PEEL)
                    grip = null
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grip = null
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
                filled = FULL
            }
        } else if (grip == null) {
            val lifted = LIFTED + max(0f, sin(scene.time * 2.4f)) * 20 + alarmed * 62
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
        points.forEachIndexed { index, point -> if (index == 0) moveTo(point.x, point.y) else lineTo(point.x, point.y) }
        close()
    }

    private fun Canvas.paint() {
        val (stuck, folded) = parts()
        if (stuck.isNotEmpty()) {
            withSave {
                clipPath(outline(stuck))
                printed()
            }
            drawPath(outline(stuck), scene.line(scene.shade(0.4f), 2f))
        }
        val flap = outline(folded)
        val away = hypot(pull.x, pull.y)
        val foldX = sheet.right + pull.x / 2
        val foldY = sheet.bottom + pull.y / 2
        val wide = (away / 2).coerceIn(12f, 130f)
        for (shadow in 3 downTo 1) {
            drawPath(flap, scene.line(scene.shade(if (scene.isInkDark) 1f else 0f).faded(0.14f), shadow * if (scene.isInkDark) 4f else 7f))
        }
        // The back of the paper, lighter where it bulges
        val back = if (scene.isInkDark) floatArrayOf(0.4f, 0.12f, 0.24f) else floatArrayOf(0.28f, 0.62f, 0.46f)
        drawPath(flap, scene.solid(scene.ground).apply {
            shader = LinearGradient(
                foldX, foldY, foldX + pull.x / away * wide, foldY + pull.y / away * wide,
                back.map(scene::shade).toIntArray(), floatArrayOf(0f, 0.45f, 1f), Shader.TileMode.CLAMP
            )
        })
        drawPath(flap, scene.line(scene.shade(0.7f), 2f))
    }

    /** The same level as any other, down to its button; a press makes the paper buckle. */
    private fun Canvas.printed() {
        drawRect(sheet, scene.solid(scene.ground))
        val buckle = sin(alarmed * 5 * PI.toFloat()) * alarmed * 0.02f
        withSave {
            scale(1 + buckle, 1 - buckle, 0f, KEY_Y)
            drawText(number.text.toString(), scene.numberX, scene.baseline, scene.lettering(scene.ink))
            drawRoundRect(-scene.reach, -8f, scene.reach, 8f, 8f, 8f, scene.solid(scene.track))
            drawRoundRect(-52f, KEY_Y - 32, 52f, KEY_Y + 32, 20f, 20f, scene.solid(scene.fill))
            drawText("+", 0f, KEY_Y + 8, scene.lettering(scene.onFill, 24f))
        }
    }

    private companion object {
        const val MARGIN_DP = 50
        const val LIFTED = 46f
        const val GRIP = 80f
        const val KEY_Y = 88f

        /** The part of its width after which the sheet comes off by itself. */
        const val ENOUGH = 0.6f
        const val PEEL_SPEED = 2_600f
    }
}
