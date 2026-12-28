package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Path
import android.graphics.PointF
import android.graphics.Shader
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.MotionEvent
import android.view.ViewGroup
import android.widget.TextView
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.view.descendants
import com.bastlast.progressbar.Payment
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import kotlin.math.max

/**
 * It is dark in here, and the phone has a lamp: switch it, whichever way it was. The game only hears of the lamp,
 * without opening the camera. If the lamp cannot be used, the level gives way to the next.
 */
class Level69 : Level() {
    private val cameras by lazy { getSystemService<CameraManager>() }
    private val scene: Scene by lazy { Scene(this, R.string.scene69, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The lamps that can be used, and whether each was lit when first heard of. */
    private val usable = mutableSetOf<String>()
    private val before = mutableMapOf<String, Boolean>()
    private var withoutLamp = 0f
    private var glimpse = 0f
    private var light = 0f
    private var switched = false

    @VisibleForTesting
    internal val lamps = object : CameraManager.TorchCallback() {
        override fun onTorchModeChanged(camera: String, lit: Boolean) {
            usable += camera
            if (before.getOrPut(camera) { lit } != lit && !switched) {
                switched = true
                if (lit) {
                    after(LAMP_OFF_MS) { switchOff(camera) }
                }
            }
        }

        override fun onTorchModeUnavailable(camera: String) {
            usable -= camera
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        // Written on the dark, whatever the look
        findViewById<TextView>(R.id.help).setTextColor(day)
        findViewById<ViewGroup>(R.id.hints).descendants.filterIsInstance<TextView>().forEach { it.setTextColor(day) }
    }

    override fun onResume() {
        super.onResume()
        withoutLamp = 0f
        cameras?.registerTorchCallback(lamps, Handler(Looper.getMainLooper()))
    }

    override fun onPause() {
        super.onPause()
        cameras?.unregisterTorchCallback(lamps)
    }

    /** It has done its part: the battery is the player's. */
    private fun switchOff(camera: String) {
        try {
            cameras?.setTorchMode(camera, false)
        } catch (_: CameraAccessException) {
            // Taken meanwhile by another app, which will do as it likes with it
        } catch (_: IllegalArgumentException) {
            // A camera unplugged since
        }
    }

    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && finger.y > 0) {
            glimpse = 1f
        }
    }

    private fun step(seconds: Float) {
        glimpse = (glimpse - seconds / GLIMPSE_SECONDS).coerceAtLeast(0f)
        if (switched) {
            light = (light + seconds * 5).coerceAtMost(1f)
            if (light == 1f) {
                filled = FULL
            }
            return
        }
        withoutLamp = if (usable.isEmpty()) withoutLamp + seconds else 0f
        if (withoutLamp > PATIENCE_SECONDS && !isFinishing) {
            Progress.skip(this, javaClass.birth, Payment.FREE)
            startActivity(Progress.after(this, javaClass, isNew = true))
            finish()
        }
    }

    private val night get() = if (scene.isInkDark) scene.ink else scene.ground
    private val day get() = if (scene.isInkDark) scene.ground else scene.ink

    private fun Canvas.paint() {
        drawRect(scene.edges, scene.solid(night.faded((1 - light) * (if (scene.isInkDark) 0.94f else 0.88f) * (1 - 0.35f * glimpse))))
        val seen = max(light, 0.24f + 0.4f * glimpse)
        val trace = if (light > 0) scene.ink else day
        if (light < 1) {
            // What can be made out of the bar
            drawRoundRect(-scene.reach, -8f, scene.reach, 8f, 8f, 8f, scene.line(day.faded((1 - light) * (0.2f + 0.3f * glimpse)), 2f))
        }
        if (light > 0) {
            val beam = Path().apply {
                moveTo(-28f, LAMP_TOP)
                lineTo(-150f, 0f)
                lineTo(150f, 0f)
                lineTo(28f, LAMP_TOP)
                close()
            }
            drawPath(beam, scene.solid(scene.fill).apply {
                shader = LinearGradient(0f, LAMP_TOP, 0f, 0f, scene.fill.faded(light * 0.9f), scene.fill.faded(light * 0.15f), Shader.TileMode.CLAMP)
            })
        }
        drawPath(LAMP, scene.line(trace.faded(seen), 5f))
        drawLine(-28f, LAMP_TOP + 18, 28f, LAMP_TOP + 18, scene.line(trace.faded(seen), 5f))
        drawLine(0f, LAMP_TOP + 58, 0f, LAMP_TOP + 68, scene.line(trace.faded(seen), 7f))
    }

    private companion object {
        const val PATIENCE_SECONDS = 4f
        const val GLIMPSE_SECONDS = 0.5f
        const val LAMP_OFF_MS = 400L
        const val LAMP_TOP = 48f

        /** The same picture as in the quick settings. */
        val LAMP = Path().apply {
            moveTo(-28f, LAMP_TOP)
            lineTo(28f, LAMP_TOP)
            lineTo(28f, LAMP_TOP + 26)
            lineTo(17f, LAMP_TOP + 44)
            lineTo(17f, LAMP_TOP + 108)
            lineTo(-17f, LAMP_TOP + 108)
            lineTo(-17f, LAMP_TOP + 44)
            lineTo(-28f, LAMP_TOP + 26)
            close()
        }
    }
}
