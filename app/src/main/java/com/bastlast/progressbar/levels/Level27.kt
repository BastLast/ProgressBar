package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.cos

/**
 * Lay the phone on its face, whichever way round. A small one lies on its own, seen from behind: the light of its
 * bar comes out from under it, and nothing tells the move.
 */
class Level27 : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene27, behind = true, draw = { paint() }) }
    private var faceDown = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        every(50) { filled += if (faceDown) 3 else -3 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        faceDown = event.values[2] < FACE_DOWN
    }

    private fun Canvas.paint() = withTranslation(0f, scene.edges.bottom / 2) {
        val light = (1 - cos(2 * PI * scene.time / BREATH_S)).toFloat() / 2
        for (ring in RINGS downTo 1) {
            plate(ring * RING, scene.fill.faded(light * 0.16f))
        }
        plate(0f, scene.shade(0.3f))
        for ((across, down) in listOf(24f to 26f, 24f to 56f, 50f to 41f)) {
            drawCircle(-WIDTH / 2 + across, -HEIGHT / 2 + down, 11f, scene.solid(scene.ground))
            drawCircle(-WIDTH / 2 + across, -HEIGHT / 2 + down, 4f, scene.solid(scene.shade(0.45f)))
        }
    }

    /** The outline of the small phone, or that of the light around it. */
    private fun Canvas.plate(wider: Float, colour: Int) = drawRoundRect(
        -WIDTH / 2 - wider, -HEIGHT / 2 - wider, WIDTH / 2 + wider, HEIGHT / 2 + wider,
        ROUND + wider, ROUND + wider, scene.solid(colour)
    )

    private companion object {
        const val FACE_DOWN = -8.5f
        const val WIDTH = 200f
        const val HEIGHT = 100f
        const val ROUND = 20f
        const val RINGS = 6
        const val RING = 4f
        const val BREATH_S = 3.2f
    }
}
