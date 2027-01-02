package com.bastlast.progressbar

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.annotation.RawRes
import androidx.annotation.VisibleForTesting
import androidx.core.content.edit
import kotlin.math.pow

/** Every sound of the game, made by sound/make.py but for the purr of a real cat, and how loud it is; sound/README.md tells when each is heard. */
enum class Sound(@param:RawRes val file: Int, val volume: Float) {
    PRESS(R.raw.press, 0.35f),
    STEP(R.raw.step, 0.5f),
    WIN(R.raw.win, 0.7f),
    FAIL(R.raw.fail, 0.5f),
    SKIP(R.raw.skip, 0.5f),
    TOKEN(R.raw.token, 0.6f),
    ACHIEVEMENT(R.raw.achievement, 0.7f),
    HINT(R.raw.hint, 0.45f),
    MENU(R.raw.menu, 0.35f),
    KNOCK(R.raw.level_38_knock, 0.7f),
    SLICE(R.raw.level_43_slice, 0.5f),
    DROP(R.raw.level_53_drop, 0.4f),
    NET(R.raw.level_60_net, 0.55f),
    RING(R.raw.level_61_ring, 0.45f),
    PEEL(R.raw.level_63_peel, 0.45f),
    CLICK(R.raw.level_65_click, 0.5f),
    PURR(R.raw.level_97_purr_sleepy, 1.0f),
    PURR_ACTIVE(R.raw.level_97_purr_active, 0.7f),
    TROMBONE(R.raw.level_8_trombone, 0.4f),
    POP(R.raw.level_12_pop, 0.6f),
    WHISTLE(R.raw.level_13_whistle, 0.4f),
    DRUM(R.raw.level_15_drum, 0.6f),
    CYMBAL(R.raw.level_15_cymbal, 0.4f),
    ACCORDION(R.raw.level_22_accordion, 0.35f),
    BELL(R.raw.level_32_bell, 0.7f),
    HORN(R.raw.level_37_horn, 0.4f),
    PARROT(R.raw.level_52_parrot, 0.45f),
    CUCKOO(R.raw.level_58_cuckoo, 0.55f),
    SPARK(R.raw.level_66_spark, 0.3f),
    BRAY(R.raw.level_78_bray, 0.4f),
    TUNE(R.raw.level_84_tune, 0.3f)
}

/**
 * Plays the sounds of the game, over the music of the player, which it never asks to stop. They follow the
 * volume of the media and not the silent mode, which is for calls. Silent when the player turned them off, and when no
 * screen of the game is shown.
 */
object Sounds {
    private const val FILE = "settings"
    private const val KEY = "sound"
    private const val AT_ONCE = 5

    /** The same sound is not played again sooner. */
    private const val APART_MS = 90L

    /** How long the loudspeaker may still move the phone after a short sound was asked for. */
    private const val ECHO_MS = 300L

    private const val FADES = 6
    private val fading = Handler(Looper.getMainLooper())

    private var pool: SoundPool? = null
    private val loaded = mutableMapOf<Sound, Int>()
    private val streams = mutableMapOf<Sound, Int>()
    private val playedAt = mutableMapOf<Sound, Long>()
    private var screens = 0

    /** Told of every sound really played, and how fast. */
    @VisibleForTesting
    internal var listener: ((Sound, Float) -> Unit)? = null

    /** The files that are ready to be played. */
    @VisibleForTesting
    internal val ready = mutableSetOf<Int>()

    fun isOn(context: Context): Boolean = context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getBoolean(KEY, true)

    fun turn(context: Context, on: Boolean) =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit { putBoolean(KEY, on) }

    /** Whether the loudspeaker may be moving the phone. */
    val isEchoing: Boolean get() = playedAt.values.any { SystemClock.uptimeMillis() - it < ECHO_MS }

    /** A screen of the game comes; the first one loads the sounds, once for all. */
    fun enter(context: Context) {
        screens++
        if (pool != null) {
            return
        }
        val game = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        pool = SoundPool.Builder().setMaxStreams(AT_ONCE).setAudioAttributes(game).build().also { pool ->
            pool.setOnLoadCompleteListener { _, id, status -> if (status == 0) ready += id }
            Sound.entries.forEach { loaded[it] = pool.load(context.applicationContext, it.file, 1) }
        }
    }

    /** A screen of the game goes; with the last one, everything falls silent. */
    fun leave() {
        screens--
        if (screens == 0) {
            streams.keys.toList().forEach(::stop)
        }
    }

    /** Plays a sound [speed] times as fast, so as much higher, at a [share] of its volume. */
    fun play(context: Context, sound: Sound, speed: Float = 1f, share: Float = 1f) {
        val now = SystemClock.uptimeMillis()
        if (screens == 0 || !isOn(context) || now - (playedAt[sound] ?: -APART_MS) < APART_MS) {
            return
        }
        val volume = sound.volume * share
        val stream = pool?.play(loaded.getValue(sound), volume, volume, 1, 0, speed) ?: 0
        if (stream != 0) {
            streams[sound] = stream
            playedAt[sound] = now
            listener?.invoke(sound, speed)
        }
    }

    /** Keeps a sound going round, at a [share] of its volume and [speed] times as fast: to be told again as it changes, and 0 stops it. */
    fun loop(context: Context, sound: Sound, share: Float, speed: Float = 1f) {
        if (share <= 0 || screens == 0 || !isOn(context)) {
            stop(sound)
            return
        }
        val volume = sound.volume * share
        streams[sound]?.let {
            pool?.setVolume(it, volume, volume)
            pool?.setRate(it, speed)
            return
        }
        val stream = pool?.play(loaded.getValue(sound), volume, volume, 2, -1, speed) ?: 0
        if (stream != 0) {
            streams[sound] = stream
            listener?.invoke(sound, speed)
        }
    }

    /** Plays the beginning of a sound, which fades away. */
    fun playShort(context: Context, sound: Sound, speed: Float, milliseconds: Long) {
        play(context, sound, speed)
        val stream = streams[sound] ?: return
        for (step in 1..FADES) {
            fading.postDelayed({
                if (streams[sound] == stream) {
                    val volume = sound.volume * (1 - step.toFloat() / FADES)
                    if (step == FADES) stop(sound) else pool?.setVolume(stream, volume, volume)
                }
            }, milliseconds / 2 + milliseconds / 2 * step / FADES)
        }
    }

    fun stop(sound: Sound) {
        streams.remove(sound)?.let { pool?.stop(it) }
    }
}

/** The scale a bar climbs while it fills, from do to si: the do above is that of the win. */
class Scale {
    /** The highest degree sung, but for those the bar has come down from. */
    private var sung = 0

    /** How loud to sing the way from one filling to another, or null when it is not worth a note. */
    fun climb(from: Int, to: Int): Float? {
        val degree = degree(to)
        val isLeap = to - from >= LEAP
        val isHigher = to > from && degree > sung
        sung = when {
            to == 0 -> 0
            // One degree of slack: a bar that hesitates does not stutter
            to < from -> minOf(sung, degree + 1)
            else -> maxOf(sung, degree)
        }
        return if (isLeap) 1f else if (isHigher) SOFTER else null
    }

    companion object {
        /** A step this long is felt as one, rather than as a part of a slow filling. */
        const val LEAP = 5
        private const val SOFTER = 0.6f
        private const val FULL = 100
        private val SEMITONES = listOf(0, 2, 4, 5, 7, 9, 11)

        private fun degree(filled: Int) = (filled * SEMITONES.size / FULL).coerceIn(SEMITONES.indices)

        /** How fast to play the note of a filling. */
        fun speed(filled: Int): Float = higher(SEMITONES[degree(filled)])

        /** How fast to play a note to raise it by some semitones. */
        fun higher(semitones: Int): Float = 2f.pow(semitones / 12f)
    }
}
