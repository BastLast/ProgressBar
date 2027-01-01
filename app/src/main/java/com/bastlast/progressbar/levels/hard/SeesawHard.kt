package com.bastlast.progressbar.levels

import android.graphics.Canvas
import androidx.core.graphics.withTranslation
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

/** What only the HARDCORE version of [Seesaw] has: a bar full to the brim, which gives way under the weight unless it is level in time. */
internal class Brim {
    var isFull = false
        private set

    /** Seconds it has run over at either end, and been level. */
    var spilt = 0f
        private set
    private var level = 0f

    val isSpilt get() = spilt > SPILT_S
    val isSteady get() = level > STEADY_S

    /** It went back by the other end. */
    var isLost = false
        private set

    fun fill() {
        isFull = true
        isLost = false
        level = 0f
    }

    fun step(seconds: Float, angle: Float) {
        if (abs(angle) < LEVEL) level += seconds else level = 0f
        if (angle > LEVEL) spilt += seconds
        if (angle < -LEVEL * 2) {
            isFull = false
            isLost = true
        }
    }

    private companion object {
        /** How far from level, in degrees, and for how long. */
        const val LEVEL = 1.6f
        const val STEADY_S = 1f
        const val SPILT_S = 2f
    }
}

/** It cracks under the weight, from the middle to the low end, and splinters fly up. */
internal fun Canvas.spill(scene: Scene, brim: Brim, angle: Float) {
    if (!brim.isFull || brim.spilt <= 0) return
    val turn = angle * PI.toFloat() / 180
    for (crack in TURNS.indices) {
        if (brim.spilt / 2 * TURNS.size <= crack) break
        val far = scene.reach * (0.3f + 0.15f * crack)
        withTranslation(far * cos(turn), far * sin(turn)) {
            rotate(angle + TURNS[crack])
            drawPath(through(-3f, -12f, 4f, -5f, -4f, 2f, 3f, 12f, isClosed = false), scene.line(scene.ground, 3.5f))
        }
    }
    if (angle > 1.6f) for (splinter in 0 until 5) {
        val age = (scene.time * 1.7f + splinter * 0.37f) % 1
        val far = scene.reach * (0.35f + 0.13f * splinter)
        withTranslation(far * cos(turn) + (age - 0.3f) * 18, far * sin(turn) - 12 - 90 * age * (1 - age)) {
            rotate(age * 400)
            drawRoundRect(-6f, -2f, 6f, 2f, 1f, 1f, scene.solid(scene.shade(0.7f)))
        }
    }
}

private val TURNS = floatArrayOf(11f, -14f, 6f, -9f, 17f)
