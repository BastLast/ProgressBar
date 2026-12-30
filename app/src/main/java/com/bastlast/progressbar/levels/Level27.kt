package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.RectF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R

/** Lay the phone on its face: what is seen here is the back of one, and its number through it, back to front. */
class Level27 : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene27, behind = true, draw = { paint() }) }
    private var faceDown = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        number.scaleX = -1f
        every(50) { filled += if (faceDown) 3 else -3 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        faceDown = event.values[2] < FACE_DOWN
    }

    private fun Canvas.paint() {
        val back = RectF(scene.edges).apply { inset(16f, 16f) }
        drawRoundRect(back, 46f, 46f, scene.solid(scene.shade(0.08f)))
        // Its cameras, above the bar
        withTranslation(back.left + 46, -26 - 136 * 0.86f) { withScale(0.86f, 0.86f) { lenses() } }
    }

    private fun Canvas.lenses() {
        drawRoundRect(0f, 0f, 136f, 136f, 38f, 38f, scene.solid(scene.shade(0.16f)))
        for ((across, down) in listOf(42f to 42f, 42f to 94f, 94f to 68f)) {
            drawCircle(across, down, 23f, scene.solid(scene.ground))
            drawCircle(across, down, 23f, scene.line(scene.shade(0.32f), 4f))
            drawCircle(across, down, 9f, scene.solid(scene.shade(0.22f)))
        }
        drawCircle(104f, 28f, 7f, scene.solid(scene.shade(0.4f)))
    }

    private companion object {
        const val FACE_DOWN = -8.5f
    }
}
