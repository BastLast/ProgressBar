package com.bastlast.progressbar

import android.content.Context
import android.os.SystemClock
import androidx.core.content.edit

/** How long a player has searched for the way of a level, all the times it was opened put together. */
class Patience(context: Context, id: Int, isHard: Boolean = false) {
    private val kept = context.getSharedPreferences(if (isHard) "${Hard.FILE}_patience" else "patience", Context.MODE_PRIVATE)
    private val key = id.toString()
    var seconds = kept.getInt(key, 0)
        private set
    private var touchedAt = SystemClock.elapsedRealtime()
    private var movedAt = touchedAt

    /** Whether this level can now be passed over for free. */
    val isOver get() = seconds >= LIMIT_SECONDS

    /** Whether the player was already asked about being stuck. */
    var asked = kept.getBoolean("asked$key", false)
        set(value) {
            field = value
            kept.edit { putBoolean("asked$key", value) }
        }

    /** How many clues of this level were read, over all the visits. */
    var cluesRead = kept.getInt("clues$key", 0)
        set(value) {
            if (value > field) {
                field = value
                kept.edit { putInt("clues$key", value) }
            }
        }

    fun stir() {
        touchedAt = SystemClock.elapsedRealtime()
    }

    fun move() {
        movedAt = SystemClock.elapsedRealtime()
    }

    /** How long the screen has not been touched. */
    val untouchedFor get() = SystemClock.elapsedRealtime() - touchedAt

    fun tick() {
        // Neither touched nor moved: forgotten on a table
        if (SystemClock.elapsedRealtime() - maxOf(touchedAt, movedAt) < FORGOTTEN_MS) {
            seconds++
        }
    }

    fun save() = kept.edit { putInt(key, seconds) }

    companion object {
        const val LIMIT_SECONDS = 20 * 60
        private const val FORGOTTEN_MS = 60_000L
    }
}
