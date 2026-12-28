package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.os.Bundle
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.core.graphics.withRotation
import androidx.core.view.isInvisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.tan

/** The number is heavy, and the bar leans on its side: carry it to the other end, and the bar flows full. */
class Level44 : Level() {
    private val sketch by lazy { Sketch(this, R.string.scene44, ::step) { drawLevel(it) } }
    private var seconds = 0f

    /** Where the number stands on the bar, from -1 to 1. */
    private var place = -1f
    private var held = false
    private var lifted = 0f
    private var grip = 0f

    private var angle = -LEANING
    private var swing = 0f
    private var amount = LEFT_BEHIND

    private val span get() = bar.width / 2f - number.width / 2f
    private val centre get() = bar.left + bar.width / 2f
    private val middle get() = bar.top + bar.height / 2f
    private val shownAngle get() = angle + sin(seconds * 16) * swing

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            height = (THICKNESS_DP * sketch.dp).toInt()
            verticalBias = 0.52f
        }
        bar.isInvisible = true
        number.textSize = 80f
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                val x = centre + place * span
                val reach = max(number.width / 2f, REACH_DP * sketch.dp)
                if (abs(event.x - x) < reach && event.y < middle + 60 * sketch.dp && event.y > number.y - 20 * sketch.dp) {
                    held = true
                    grip = event.x - x
                } else {
                    // The bar gives way under the finger, then comes back
                    swing = SWING
                }
            }
            MotionEvent.ACTION_MOVE -> if (held) place = ((event.x - grip - centre) / span).coerceIn(-1f, 1f)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> held = false
        }
        return true
    }

    private fun step(elapsed: Float) {
        if (number.width == 0) {
            return
        }
        seconds += elapsed
        swing *= 1 - 2.5f * elapsed
        lifted += ((if (held) 1f else 0f) - lifted) * elapsed * 12
        // Held by the player, it weighs less
        angle += (place * LEANING * (1 - 0.45f * lifted) - angle) * elapsed * 5
        val still = LEFT_BEHIND + max(0f, HALF - LEFT_BEHIND - abs(angle) * 6)
        if (angle > FLOWING) amount += elapsed * 70 else amount += (still - amount) * elapsed * 3
        filled = amount.toInt()

        val x = place * span
        number.translationX = x
        number.pivotY = number.baseline.toFloat()
        number.rotation = shownAngle
        number.translationY = middle + tan(Math.toRadians(shownAngle.toDouble())).toFloat() * x -
            bar.height / 2f - (4 + 10 * lifted) * sketch.dp - number.top - number.baseline
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        val foot = Path().apply {
            moveTo(centre, middle + 8 * dp)
            lineTo(centre + 34 * dp, middle + 96 * dp)
            lineTo(centre - 34 * dp, middle + 96 * dp)
            close()
        }
        canvas.drawPath(foot, solid(ground))
        canvas.drawPath(foot, stroke(ink, 3f))

        val round = bar.height / 2f
        canvas.withRotation(shownAngle, centre, middle) {
            canvas.drawRoundRect(bar.left.toFloat(), bar.top.toFloat(), bar.right.toFloat(), bar.bottom.toFloat(), round, round, solid(ground))
            canvas.drawRoundRect(bar.left.toFloat(), bar.top.toFloat(), bar.right.toFloat(), bar.bottom.toFloat(), round, round, solid(track))
            // It gathers at the low end, and spreads from there
            val long = bar.width * amount.coerceIn(0f, 100f) / FULL
            val low = (angle / FLOWING / 2 + 0.5f).coerceIn(0f, 1f)
            val left = bar.left + (bar.width - long) * low
            canvas.drawRoundRect(left, bar.top.toFloat(), left + long, bar.bottom.toFloat(), round, round, solid(fill))
        }
    }

    private companion object {
        const val THICKNESS_DP = 26
        const val REACH_DP = 56
        const val LEANING = 9f
        const val SWING = 4f
        const val FLOWING = 4f
        const val LEFT_BEHIND = 30f
        const val HALF = 50f
    }
}
