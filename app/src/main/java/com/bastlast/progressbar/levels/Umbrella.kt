package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.os.Bundle
import android.view.MotionEvent
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintLayout.LayoutParams.UNSET
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.random.Random

/** It rains on the bar, but an umbrella keeps it dry. Pulled up, it turns over and becomes a funnel. */
class Umbrella : Level() {
    private class Drop(var x: Float, var y: Float, val speed: Float) {
        var onTheCloth = false
        var poured = false
    }

    private val sketch by lazy { Sketch(this, R.string.scene53, ::step) { drawLevel(it) } }
    private val drops = mutableListOf<Drop>()
    private var water = 0f

    /** The middle of the umbrella, and how far it is turned over, from 0 to 1. */
    private var stand = 0f
    private var flip = 0f
    private var flipped = false

    private var grabbed = false
    private var startY = 0f
    private var lastX = 0f

    private val half get() = HALF_DP * sketch.dp
    private val rim get() = bar.top * (0.62f - 0.14f * flip)
    private val pole get() = bar.top - 20 * sketch.dp

    /** The height of the cloth: a dome, or a bowl once turned over. */
    private fun cloth(at: Float): Float {
        val away = (at - stand) / half
        return rim - (1 - away * away) * (1 - 2 * flip) * DEPTH_DP * sketch.dp
    }

    override val stepSound = Sound.DROP

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.updateLayoutParams<ConstraintLayout.LayoutParams> {
            topToTop = UNSET
            bottomMargin = (52 * sketch.dp).toInt()
        }
        number.updateLayoutParams<ConstraintLayout.LayoutParams> {
            startToStart = R.id.bar
            endToEnd = UNSET
            verticalBias = 0.08f
        }
        sketch.show()
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                grabbed = abs(event.x - stand) < half && event.y < bar.top && event.y > rim - (DEPTH_DP + 20) * sketch.dp
                startY = event.y
                lastX = event.x
            }
            MotionEvent.ACTION_MOVE -> if (grabbed) {
                stand = (stand + event.x - lastX).coerceIn(bar.left + half / 2, bar.right - half / 2)
                lastX = event.x
                if (startY - event.y > PULLED_DP * sketch.dp) {
                    flipped = true
                    startY = event.y
                } else if (event.y - startY > PULLED_DP * sketch.dp) {
                    flipped = false
                    startY = event.y
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grabbed = false
        }
        return true
    }

    private fun newDrop(anywhere: Boolean) = Drop(
        Random.nextFloat() * sketch.width,
        if (anywhere) Random.nextFloat() * bar.top else -Random.nextFloat() * 80 * sketch.dp,
        (420 + Random.nextInt(140)) * sketch.dp
    )

    private fun step(elapsed: Float) {
        if (sketch.width == 0) {
            return
        }
        if (drops.isEmpty()) {
            stand = sketch.width / 2f
            repeat(DROPS) { drops += newDrop(true).also { if (abs(it.x - stand) < half) it.y = it.y.coerceAtMost(cloth(it.x)) } }
        }
        flip += ((if (flipped) 1f else 0f) - flip) * (elapsed * 9).coerceAtMost(1f)

        // Dry in the middle, wet at its ends: the further the umbrella, the wetter, but never by much
        val edge = DRY + (WET - DRY) * abs(stand - sketch.width / 2f) / (bar.width / 2f - half / 2)
        for (drop in drops) {
            fall(drop, elapsed)
            if (drop.y > bar.top) {
                if (drop.x > bar.left && drop.x < bar.right) {
                    if (drop.poured) water += POURED else if (water < edge) water += 0.4f
                }
                val next = newDrop(false)
                drop.x = next.x
                drop.y = next.y
                drop.onTheCloth = false
                drop.poured = false
            }
        }
        filled = water.toInt()
    }

    private fun fall(drop: Drop, elapsed: Float) {
        val before = drop.y
        if (!drop.onTheCloth) {
            drop.y += drop.speed * elapsed
            val top = cloth(drop.x)
            if (!drop.poured && abs(drop.x - stand) < half && before <= top + 14 * sketch.dp && drop.y >= top) {
                drop.onTheCloth = true
            }
        }
        if (drop.onTheCloth) {
            // It slides down the cloth: outwards from a dome, inwards in a bowl
            val away = drop.x - stand
            val way = if ((away > 0) == (flip < 0.5f)) 1 else -1
            drop.x += way * SLIDE * sketch.dp * elapsed
            if (flip > 0.5f && abs(drop.x - stand) < 8 * sketch.dp) {
                drop.x = stand + (Random.nextFloat() - 0.5f) * 10 * sketch.dp
                drop.onTheCloth = false
                drop.poured = true
            } else if (abs(drop.x - stand) >= half) {
                drop.onTheCloth = false
            }
            drop.y = cloth(drop.x)
        }
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        for (drop in drops) {
            val long = if (drop.onTheCloth) 4 * dp else 13 * dp
            canvas.drawLine(drop.x, drop.y - long, drop.x, drop.y - 2 * dp, stroke(fill, if (drop.poured) 4f else 3f, if (drop.poured) 1f else 0.75f))
        }
        val deep = DEPTH_DP * dp * (1 - 2 * flip)
        // The pole, up to the top of the cloth, and its handle
        val handle = Path().apply {
            moveTo(stand, rim - deep - 10 * dp * (1 - flip))
            lineTo(stand, pole - 9 * dp)
            rQuadTo(0f, 11 * dp, 10 * dp, 11 * dp)
            rQuadTo(10 * dp, 0f, 10 * dp, -11 * dp)
        }
        canvas.drawPath(handle, stroke(ink, 4f))

        // Dome or bowl, then the three curves of its other side
        val cloth = Path().apply {
            moveTo(stand - half, rim)
            quadTo(stand, rim - 2 * deep, stand + half, rim)
            for (i in 2 downTo 0) {
                val to = stand - half + 2 * half * i / 3
                quadTo(to + half / 3, rim - deep * 0.5f, to, rim)
            }
            close()
        }
        canvas.drawPath(cloth, solid(ground))
        canvas.drawPath(cloth, stroke(ink, 4f))
        for (side in listOf(-1, 1)) {
            val rib = Path().apply {
                moveTo(stand, rim - deep)
                quadTo(stand + side * half * 0.28f, rim - deep * 0.85f, stand + side * half / 3, rim)
            }
            canvas.drawPath(rib, stroke(ink, 2f))
        }
    }

    private companion object {
        const val DROPS = 54
        const val HALF_DP = 140
        const val DEPTH_DP = 62
        const val PULLED_DP = 45
        const val SLIDE = 260
        const val DRY = 6f
        const val WET = 25f
        const val POURED = 2.2f
    }
}
