package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import android.os.SystemClock
import androidx.core.content.edit
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.LostPercent
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import java.util.Locale

/**
 * Every level in a row against the clock, for who has finished the game. All is written down as it goes: some levels
 * are won by leaving the game, which Android may then close. The clock only runs while a level can be played.
 */
object Run {
    private const val FILE = "run"

    /** The level to play now, by its id; 0 when no run is under way. */
    private const val NEXT = "next"
    private const val ELAPSED = "elapsed"
    private const val PASSED = "passed"

    /** Whether the levels shown are those of the run, and not one chosen from the list meanwhile. */
    private const val ON = "on"
    private const val RECORD = "record"

    /** How many levels the record was made on: another version of the game may have more. */
    private const val RECORD_LEVELS = "recordLevels"

    /** What passing over a level costs. */
    const val PENALTY_MS = 2 * 60_000L

    private var startedAt = 0L

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    internal fun levels(context: Context) = LEVELS.filter { it.isPlayableOn(context) }

    fun isUnlocked(context: Context) = Progress.current(context) == null

    /** The level a run left halfway goes on with. */
    private fun next(context: Context): Class<out Level>? {
        val id = kept(context).getInt(NEXT, 0)
        return levels(context).firstOrNull { it.id == id }
    }

    fun isUnderWay(context: Context) = next(context) != null

    fun start(context: Context): Intent {
        kept(context).edit {
            putInt(NEXT, levels(context).first().id)
            putLong(ELAPSED, 0)
            putInt(PASSED, 0)
        }
        // All is as new: nobody is still hiding on the bar of the first level
        LostPercent.write(context, LostPercent.HOME)
        return goOn(context)
    }

    fun goOn(context: Context): Intent {
        kept(context).edit { putBoolean(ON, true) }
        return Intent(context, next(context))
    }

    /** Back in the menu: the levels opened from there are not part of the run. */
    fun putAside(context: Context) = kept(context).edit { putBoolean(ON, false) }

    fun isPlaying(context: Context, id: Int) = kept(context).run { getBoolean(ON, false) && getInt(NEXT, 0) == id }

    fun startClock() {
        startedAt = SystemClock.elapsedRealtime()
    }

    fun stopClock(context: Context) {
        val elapsed = elapsed(context)
        startedAt = 0
        kept(context).edit { putLong(ELAPSED, elapsed) }
    }

    fun elapsed(context: Context): Long =
        kept(context).getLong(ELAPSED, 0) + if (startedAt > 0) SystemClock.elapsedRealtime() - startedAt else 0

    fun passed(context: Context) = kept(context).getInt(PASSED, 0)

    /** The level is behind; what follows is told by [after]. */
    fun leave(context: Context, id: Int, isPassedOver: Boolean) {
        stopClock(context)
        val levels = levels(context)
        val next = levels.getOrNull(levels.indexOfFirst { it.id == id } + 1)
        kept(context).edit {
            putInt(NEXT, next?.id ?: 0)
            if (isPassedOver) {
                putInt(PASSED, passed(context) + 1)
                putLong(ELAPSED, elapsed(context) + PENALTY_MS)
            }
        }
    }

    /** The next level, or the time made once there is none left. */
    fun after(context: Context): Intent {
        if (isUnderWay(context)) {
            return goOn(context)
        }
        putAside(context)
        val time = elapsed(context)
        val isRecord = record(context).let { it == null || time < it }
        if (isRecord) {
            kept(context).edit {
                putLong(RECORD, time)
                putInt(RECORD_LEVELS, levels(context).size)
            }
        }
        return Intent(context, Speedrun::class.java)
            .putExtra(Speedrun.TIME, time)
            .putExtra(Speedrun.PASSED, passed(context))
            .putExtra(Speedrun.IS_RECORD, isRecord)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
    }

    /** The best time made on as many levels as there are now. */
    fun record(context: Context): Long? =
        kept(context).run { getLong(RECORD, 0).takeIf { it > 0 && getInt(RECORD_LEVELS, 0) == levels(context).size } }

    /** Whether a run was ever brought to its end, even with fewer levels than there are now. */
    fun wasFinished(context: Context) = kept(context).getLong(RECORD, 0) > 0

    /** The record as others see it: the levels this phone cannot play count as passed over, for all to run as far. */
    fun rankedTime(context: Context): Long? = record(context)?.let { it + (LEVELS.size - levels(context).size) * PENALTY_MS }

    /** As 4:05.3, or 1:04:05.3. */
    fun write(time: Long): String {
        val tenths = time / 100
        val seconds = tenths / 10
        val short = String.format(Locale.getDefault(), "%02d.%d", seconds % 60, tenths % 10)
        val minutes = seconds / 60
        return if (minutes < 60) {
            String.format(Locale.getDefault(), "%d:%s", minutes, short)
        } else {
            String.format(Locale.getDefault(), "%d:%02d:%s", minutes / 60, minutes % 60, short)
        }
    }
}
