package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.acos
import kotlin.math.sqrt

/**
 * The screen is a rubber stamp, which is why its number is back to front: press it face down. A small stamp leans as
 * the phone does, next to what it is to print, and a finger only gets ink on it.
 */
class RubberStamp : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene27, behind = true, step = ::step, draw = { paint() }, touch = ::smudge) }
    private var faceDown = false

    /** How far the screen is from facing the floor, in degrees, and how far the drawing has followed. */
    private var lean = 180f
    private var shown = 180f

    private val smudge = PointF()
    private var wet = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        number.scaleX = -1f
        number.setTextColor(scene.fill)
        every(50) { filled += if (faceDown) 3 else -3 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        faceDown = z < FACE_DOWN
        val weight = sqrt(x * x + y * y + z * z)
        if (weight > 0) {
            lean = Math.toDegrees(acos((-z / weight).coerceIn(-1f, 1f)).toDouble()).toFloat()
        }
    }

    private fun step(seconds: Float) {
        shown = shown.towards(lean, 10f, seconds)
        wet = (wet - seconds / DRIES_S).coerceAtLeast(0f)
    }

    private fun smudge(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_MOVE) {
            smudge.set(finger)
            wet = 1f
        }
    }

    private fun Canvas.paint() {
        val middle = scene.edges.bottom / 2
        withTranslation(-SPREAD, middle) { withRotation(shown) { stamp() } }
        withTranslation(SPREAD, middle) { print() }
        if (wet > 0) {
            for (ring in 1..3) {
                drawOval(smudge.x - ring * 9, smudge.y - ring * 12, smudge.x + ring * 9, smudge.y + ring * 12, scene.line(scene.fill.faded(wet), 4f))
            }
        }
    }

    /** Ready to press: its handle up, its rubber down. */
    private fun Canvas.stamp() {
        val wood = scene.solid(scene.shade(0.45f))
        drawCircle(0f, -42f, 19f, wood)
        drawPath(Path().apply { moveTo(-8f, -34f); lineTo(8f, -34f); lineTo(20f, 14f); lineTo(-20f, 14f); close() }, wood)
        drawRoundRect(-54f, 12f, 54f, 36f, 7f, 7f, wood)
        drawRoundRect(-48f, 40f, 48f, 52f, 3f, 3f, scene.solid(scene.fill))
    }

    /** What it leaves on the paper: this very screen, the right way round and full. */
    private fun Canvas.print() {
        drawRoundRect(-85f, -58f, 85f, 58f, 6f, 6f, scene.solid(scene.shade(0.12f)))
        drawText(number.text.toString(), 0f, 12f, scene.lettering(scene.fill, 58f))
        drawRoundRect(-62f, 28f, 62f, 37f, 4.5f, 4.5f, scene.solid(scene.fill))
    }

    private companion object {
        const val FACE_DOWN = -8.5f
        const val SPREAD = 125f
        const val DRIES_S = 1.2f
    }
}
