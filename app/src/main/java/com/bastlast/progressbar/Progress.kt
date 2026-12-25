package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.isPlayableOn
import java.io.IOException

/** The furthest level reached, kept in the same file since the first version so nobody starts over. */
object Progress {
    private const val FILE = "save"

    fun reached(context: Context): Int = try {
        context.openFileInput(FILE).bufferedReader().use { it.readText().trim().toInt() }
    } catch (_: IOException) {
        1
    } catch (_: NumberFormatException) {
        1
    }

    /** Playing an old level again never takes the later ones away. */
    fun unlock(context: Context, level: Int) {
        if (level > reached(context)) {
            context.openFileOutput(FILE, Context.MODE_PRIVATE).use { it.write(level.toString().toByteArray()) }
        }
    }

    /**
     * The screen of a level, or the end of the game once they are all done. A level whose sensor this phone
     * does not have gives way to the next one, so nobody stays stuck.
     */
    fun screenOf(context: Context, level: Int): Intent =
        Intent(context, LEVELS.drop(level - 1).firstOrNull { it.isPlayableOn(context) } ?: TheEnd::class.java)
}
