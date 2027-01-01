package com.bastlast.progressbar.levels

import android.graphics.Canvas
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

/** What only the HARDCORE version of [Seesaw] has: a bar full to the brim, which runs over unless it is level in time. */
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

/** Drops from the low end, more and more of them, over the child. */
internal fun Canvas.spill(scene: Scene, brim: Brim, angle: Float) {
    if (!brim.isFull) return
    val turn = angle * PI.toFloat() / 180
    val x = scene.reach * cos(turn)
    val y = scene.reach * sin(turn)
    if (angle > 1.6f) for (drop in 0 until (3 + brim.spilt * 4).toInt()) {
        val age = (scene.time * 1.5f + drop * 0.29f) % 1
        drawCircle(x + 4 + age * 16 + drop % 3 * 5, y + age * age * (GRASS - y), 5f - age * 2, scene.solid(scene.fill))
    }
    // How wet the ground is, before it is too much
    val wet = brim.spilt * 30
    if (wet > 0) drawOval(x - wet + 10, GRASS - 3, x + wet + 10, GRASS + 7, scene.solid(scene.fill))
}
