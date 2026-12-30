package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.hypot

/**
 * Keep the phone perfectly flat: the bubble of a spirit level has to stay in its ring. It goes every way the phone
 * leans, and the bar fills whenever it is seen inside, never otherwise.
 */
class SpiritLevel : SensorLevel(Sensor.TYPE_ACCELEROMETER, controls = R.layout.spirit_level) {
    private var flat = false
    private val bubble by lazy { findViewById<View>(R.id.bubble) }

    /** How far the phone leans to the right and to the top, in g, without the trembling of the hand. */
    private var right = 0f
    private var top = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(50) { filled += if (flat) 2 else -5 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (toRight, toTop) = event.onScreen(this)
        right += (toRight / GRAVITY - right) * SMOOTHING
        top += (toTop / GRAVITY - top) * SMOOTHING
        val lean = hypot(right, top)
        flat = event.values[2] > 0 && lean < FLAT

        // A bubble goes up
        val room = bubble.parent as View
        val away = if (lean < FLAT) lean / FLAT * EDGE_DP else EDGE_DP + (lean - FLAT) * FAR_DP
        val far = if (lean > 0) away / lean * resources.displayMetrics.density else 0f
        val (across, along) = (room.width - bubble.width) / 2f to (room.height - bubble.height) / 2f
        bubble.translationX = (right * far).coerceIn(-across, across)
        bubble.translationY = (-top * far).coerceIn(-along, along)
    }

    private companion object {
        const val GRAVITY = 9.81f
        const val SMOOTHING = 0.25f

        /** In g: some three degrees, which bring the bubble to the edge of its ring. Beyond, it goes away faster. */
        const val FLAT = 0.05f
        const val EDGE_DP = 8f
        const val FAR_DP = 600f
    }
}
