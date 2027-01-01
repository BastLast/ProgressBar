package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.annotation.VisibleForTesting
import androidx.core.content.getSystemService
import androidx.core.view.descendants
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.sin

/**
 * It is dark in this cave, full of eyes, and the phone has a lamp: switch it, whichever way it was. Bats hang from the
 * bar. The game only hears of the lamp, without opening the camera. If the lamp cannot be used, the level gives way.
 *
 * HARDCORE: a lighthouse is seen from the cave. Answer each of its flashes, once, when it is over: on, off, on, off. Its
 * flashes are felt too, for a hand busy with the settings.
 */
class Flashlight : Level() {
    override val whenLeft = WhenLeft.BURNS

    private val cameras by lazy { getSystemService<CameraManager>() }
    private val scene: Scene by lazy { Scene(this, R.string.scene69, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The lamps that can be used, and whether each was lit when first heard of. */
    private val usable = mutableSetOf<String>()
    private val before = mutableMapOf<String, Boolean>()
    private var withoutLamp = 0f
    private var glimpse = 0f
    private var light = 0f
    private var switched = false
    private var surprise = 0f

    /** For how long the cave was seen lit, from 0 to 1. */
    private var seen = 0f

    /** In the hard version: how many flashes were answered, whether the last one was, and when it began. */
    private var answered = 0
    private var flashes = 0
    private var wasAnswered = true
    private var sinceFlash = FLASH_EVERY - FIRST_FLASH
    override val fuse = 45

    /** Whether the lighthouse shines, and whether it waits for an answer. */
    @VisibleForTesting
    internal val isFlashing get() = flashes > 0 && sinceFlash < FLASH_SECONDS

    @VisibleForTesting
    internal val isWaiting get() = flashes > 0 && !isFlashing && !wasAnswered

    @VisibleForTesting
    internal val lamps = object : CameraManager.TorchCallback() {
        override fun onTorchModeChanged(camera: String, lit: Boolean) {
            usable += camera
            if (isHard) {
                // Some phones have two lamps, which are switched together
                if (camera == usable.min() && (before.put(camera, lit) ?: lit) != lit && !switched) answer()
                return
            }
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
        scene.takeNumber()
        bar.isInvisible = true
        // Written on the dark, whatever the look
        findViewById<TextView>(R.id.help).setTextColor(day)
        findViewById<ImageView>(R.id.back).setColorFilter(day)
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

    private fun answer() {
        if (!isWaiting) {
            fall()
            return
        }
        wasAnswered = true
        answered++
        surprise = 1f
        if (answered == ANSWERS) switched = true else filled = answered * FULL / ANSWERS
    }

    /** Regular, to be counted without looking. */
    private fun shine(seconds: Float) {
        sinceFlash += seconds
        if (sinceFlash < FLASH_EVERY) return
        sinceFlash = 0f
        flashes++
        wasAnswered = false
        scene.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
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
        surprise = (surprise - seconds * 0.9f).coerceAtLeast(0f)
        if (switched) {
            surprise = 1f
            light = (light + seconds * 5).coerceAtMost(1f)
            // Long enough to see who was there
            if (light == 1f && filled < FULL) {
                seen += seconds / SEEN_SECONDS
                filled = max(filled, (seen * FULL).toInt().coerceAtMost(FULL))
            }
            return
        }
        if (isHard) shine(seconds)
        withoutLamp = if (usable.isEmpty()) withoutLamp + seconds else 0f
        if (withoutLamp > PATIENCE_SECONDS && !isFinishing) {
            giveWay()
        }
    }

    private val night get() = if (scene.isInkDark) scene.ink else scene.ground
    private val day get() = if (scene.isInkDark) scene.ground else scene.ink

    private fun Canvas.paint() {
        // In the hard version, each answer gives a glimpse of the cave
        val seen = max(light, max(0.3f * glimpse, if (isHard) 0.45f * surprise else 0f))
        drawRect(scene.edges, scene.solid(night))
        cave(scene, night, day, seen)
        if (isHard) lighthouse(scene, night, day, if (isFlashing) sin(PI.toFloat() * sinceFlash / FLASH_SECONDS) else 0f)
        torch(scene, night, day, max(seen, 0.3f + 0.4f * glimpse), light)
        drawText(number.text.toString(), scene.numberX, scene.baseline, writing)
        val half = scene.dp(8)
        val way = scene.reach * 2 * filled / FULL
        drawRoundRect(-scene.reach, -half, scene.reach, half, half, half, scene.solid(night.towards(day, 0.16f + 0.1f * seen)))
        if (way > 0) drawRoundRect(-scene.reach, -half, -scene.reach + way.coerceAtLeast(half * 2), half, half, half, scene.solid(scene.fill))
        bats(scene, night, day, seen, surprise, glimpse)
    }

    private val writing by lazy { scene.lettering(day) }

    private companion object {
        const val PATIENCE_SECONDS = 4f
        const val GLIMPSE_SECONDS = 0.5f
        const val SEEN_SECONDS = 0.9f
        const val LAMP_OFF_MS = 400L

        /** The lighthouse: when it first shines, how often, and for how long. */
        const val FIRST_FLASH = 2f
        const val FLASH_EVERY = 4f
        const val FLASH_SECONDS = 1.1f
        const val ANSWERS = 4
    }
}
