package com.bastlast.progressbar.workshop

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.os.BatteryManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Surface
import androidx.core.content.getSystemService
import java.util.Calendar
import kotlin.math.ln
import kotlin.math.sqrt

/** Everything a made level feels of the phone, and only what its rules ask for: nothing is listened to otherwise, nor once [stop] is called. */
class Senses(private val activity: Activity, private val play: Play) : SensorEventListener {
    private val recipe = play.recipe
    private val world get() = play.world
    private val sensors = activity.getSystemService<SensorManager>()
    private val audio = activity.getSystemService<AudioManager>()
    private val cameras = activity.getSystemService<CameraManager>()

    val usesMotion = recipe.uses(When.OF_MOTION) || recipe.rolls
    private val usesCompass = recipe.uses(When.Kind.NORTH) || recipe.does(Step.Kind.READ_NORTH)
    val usesVolume = recipe.uses(When.Kind.VOLUME_UP, When.Kind.VOLUME_DOWN, When.Kind.LOUDEST)

    private var rotation = Surface.ROTATION_90
    private var gravity: DoubleArray? = null
    private var hasGravity = false
    private var magnet: FloatArray? = null
    private var pull: FloatArray? = null
    private var spin = 0.0
    private var heading: Double? = null
    private var last = 0L
    private var lastMinute: Int? = null
    private var sincePlugged = PLUG_SECONDS

    /** How the phone is held is to be known before the level opens; a phone that tells nothing is not waited for. */
    val isReady get() = !usesMotion || gravity != null || sensors?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) == null

    private val lit = mutableSetOf<String>()
    private val lamps = object : CameraManager.TorchCallback() {
        override fun onTorchModeChanged(camera: String, isLit: Boolean) {
            if (isLit) lit += camera else lit -= camera
            world.isLit = lit.isNotEmpty()
        }

        override fun onTorchModeUnavailable(camera: String) = onTorchModeChanged(camera, false)
    }

    fun start() {
        rotation = activity.window.decorView.display?.rotation ?: Surface.ROTATION_90
        last = 0
        sincePlugged = PLUG_SECONDS
        if (usesMotion) {
            hasGravity = listen(Sensor.TYPE_GRAVITY)
            // A knock lasts a few hundredths of a second: as often as allowed without asking
            listen(Sensor.TYPE_ACCELEROMETER, if (recipe.uses(When.Kind.KNOCK)) OFTEN_US else SensorManager.SENSOR_DELAY_GAME)
            listen(Sensor.TYPE_GYROSCOPE)
        }
        if (usesCompass) listen(Sensor.TYPE_MAGNETIC_FIELD)
        if (recipe.uses(When.Kind.NEAR)) listen(Sensor.TYPE_PROXIMITY)
        if (recipe.uses(When.Kind.NIGHT)) listen(Sensor.TYPE_LIGHT)
        if (recipe.uses(When.Kind.LAMP)) cameras?.registerTorchCallback(lamps, Handler(Looper.getMainLooper()))
    }

    fun stop() {
        sensors?.unregisterListener(this)
        cameras?.unregisterTorchCallback(lamps)
    }

    private fun listen(type: Int, pace: Int = SensorManager.SENSOR_DELAY_GAME): Boolean = sensors?.getDefaultSensor(type)?.let { sensors.registerListener(this, it, pace) } == true

    /** What has to be looked at rather than waited for, at each picture. */
    fun look(seconds: Double) {
        if (recipe.uses(When.Kind.PLUGGED)) {
            sincePlugged += seconds
            if (sincePlugged >= PLUG_SECONDS) {
                sincePlugged = 0.0
                world.isPlugged = (activity.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) > 0
            }
        }
        if (recipe.uses(When.Kind.BRIGHT, When.Kind.DIM) || recipe.does(Step.Kind.READ_LIGHT)) {
            world.brightness = onSlider(Settings.System.getInt(activity.contentResolver, Settings.System.SCREEN_BRIGHTNESS, 128) / 255.0)
        }
        if (recipe.uses(When.Kind.AIRPLANE)) world.isFlying = Settings.Global.getInt(activity.contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) != 0
        if (usesVolume) world.isLoudest = audio != null && audio.getStreamVolume(AudioManager.STREAM_MUSIC) >= audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        world.isDark = activity.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val now = Calendar.getInstance()
        world.seconds = now.get(Calendar.SECOND)
        val minute = now.get(Calendar.MINUTE)
        if (lastMinute != null && lastMinute != minute) play.machine.post(When.Kind.MINUTE)
        lastMinute = minute
    }

    /** One press on a side of the phone: the volume follows, without the slider of Android over the level. */
    fun turnVolume(isUp: Boolean) {
        audio?.adjustStreamVolume(AudioManager.STREAM_MUSIC, if (isUp) AudioManager.ADJUST_RAISE else AudioManager.ADJUST_LOWER, 0)
        if (!play.isAsking) play.machine.post(if (isUp) When.Kind.VOLUME_UP else When.Kind.VOLUME_DOWN)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_GRAVITY -> gravity = onScreen(event.values)
            Sensor.TYPE_GYROSCOPE -> spin = event.values[2].toDouble()
            Sensor.TYPE_MAGNETIC_FIELD -> {
                magnet = smooth(magnet, event.values)
                heading = heading() ?: heading
            }
            Sensor.TYPE_PROXIMITY -> world.isNear = event.values[0] < minOf(event.sensor.maximumRange, NEAR_CM)
            Sensor.TYPE_LIGHT -> world.isNight = event.values[0] < NIGHT_LUX
            Sensor.TYPE_ACCELEROMETER -> {
                val force = onScreen(event.values)
                pull = smooth(pull, event.values)
                if (!hasGravity) gravity = gravity?.let { before -> DoubleArray(3) { before[it] + (force[it] - before[it]) * SMOOTHING } } ?: force
                val seconds = if (last == 0L) 0.0 else ((event.timestamp - last) / 1e9).coerceIn(0.0, 0.05)
                last = event.timestamp
                // The gravity comes first, but for an instant
                val up = gravity ?: return
                play.feel(Motion(up, force, spin, heading), seconds)
            }
        }
    }

    /** From the axes of the phone to those of its screen, in g. */
    private fun onScreen(values: FloatArray): DoubleArray {
        val x = values[0].toDouble() / SensorManager.GRAVITY_EARTH
        val y = values[1].toDouble() / SensorManager.GRAVITY_EARTH
        val z = values[2].toDouble() / SensorManager.GRAVITY_EARTH
        return when (rotation) {
            Surface.ROTATION_90 -> doubleArrayOf(-y, x, z)
            Surface.ROTATION_180 -> doubleArrayOf(-x, -y, z)
            Surface.ROTATION_270 -> doubleArrayOf(y, -x, z)
            else -> doubleArrayOf(x, y, z)
        }
    }

    private fun smooth(before: FloatArray?, now: FloatArray): FloatArray = before?.let { FloatArray(3) { axis -> it[axis] + (now[axis] - it[axis]) * SMOOTHING } } ?: now.copyOf(3)

    /** Where the top of the screen points, in degrees from the north. */
    private fun heading(): Double? {
        val turned = FloatArray(9)
        if (!SensorManager.getRotationMatrix(turned, null, pull ?: return null, magnet ?: return null)) return null
        val (x, y) = when (rotation) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val held = FloatArray(9)
        SensorManager.remapCoordinateSystem(turned, x, y, held)
        return (Math.toDegrees(SensorManager.getOrientation(held, FloatArray(3))[0].toDouble()) + 360) % 360
    }

    companion object {
        private const val SMOOTHING = 0.2f
        private const val OFTEN_US = 5_000
        private const val PLUG_SECONDS = 0.2
        private const val NEAR_CM = 5f

        /** A room whose lights are out, or a phone in a pocket. */
        private const val NIGHT_LUX = 8f

        /**
         * Where the player sees the slider of the brightness, from 0 to 1: Android keeps the light itself, most of which
         * is at the end of the slider. A phone that only tells 100 out of 255 at its highest is bright all the same.
         */
        fun onSlider(light: Double): Double {
            val twelfth = light.coerceIn(0.0, 1.0) * 12
            return if (twelfth <= 1) sqrt(twelfth) * 0.5 else 0.17883277 * ln(twelfth - 0.28466892) + 0.55991073
        }

        /** Whether this phone can tell a level of something. */
        fun of(context: Context): (When.Kind) -> Boolean {
            val sensors = context.getSystemService<SensorManager>()
            fun has(type: Int) = sensors?.getDefaultSensor(type) != null
            return { kind ->
                when (kind) {
                    When.Kind.NORTH -> has(Sensor.TYPE_ACCELEROMETER) && has(Sensor.TYPE_MAGNETIC_FIELD)
                    When.Kind.NEAR -> has(Sensor.TYPE_PROXIMITY)
                    When.Kind.NIGHT -> has(Sensor.TYPE_LIGHT)
                    When.Kind.LAMP -> context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)
                    When.Kind.TURN_LEFT, When.Kind.TURN_RIGHT -> has(Sensor.TYPE_GYROSCOPE)
                    When.Kind.STILL -> true
                    in When.OF_MOTION -> has(Sensor.TYPE_ACCELEROMETER)
                    else -> true
                }
            }
        }
    }
}
