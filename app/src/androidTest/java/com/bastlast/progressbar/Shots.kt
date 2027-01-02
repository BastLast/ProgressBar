package com.bastlast.progressbar

import android.content.Intent
import android.graphics.Bitmap
import androidx.test.platform.app.InstrumentationRegistry
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import java.io.File
import org.junit.Assume.assumeTrue
import org.junit.Test

/**
 * No test: a picture of each level as the phone really shows it, bars and camera included, beside those that
 * `-shots` takes on iPhone. Only when asked for:
 *
 *     -e class com.bastlast.progressbar.Shots -e shots base|hard [-e from 1 -e to 100] [-e only 88,43] [-e look colour]
 *
 * They are left in /sdcard/Android/data/com.bastlast.progressbar/files/shots.
 */
class Shots : Player() {
    private val asked = InstrumentationRegistry.getArguments()

    @Test fun each() {
        val kind = asked.getString("shots")
        assumeTrue(kind != null)
        val mode = if (kind == "hard") Mode.PRACTICE else Mode.BASE
        val places = (asked.getString("from")?.toInt() ?: 1)..(asked.getString("to")?.toInt() ?: LEVELS.size)
        val only = asked.getString("only")?.split(",")?.map { it.toInt() }
        asked.getString("look")?.let { name -> onScreen { Look.choose(context, Look.entries.first { it.name.equals(name, true) }) } }
        val folder = File(context.getExternalFilesDir(null), "shots").also { it.mkdirs() }
        reach(null)
        LEVELS.forEachIndexed { index, level ->
            if (index + 1 !in places || only?.contains(level.id) == false || !level.isPlayableOn(context)) return@forEachIndexed
            context.startActivity(mode.open(context, level).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
            waitUntil(8) { shown()?.let { it.javaClass == level && onScreen { it.hasWindowFocus() } } == true }
            rest(900)
            instrumentation.uiAutomation.takeScreenshot()?.let { picture ->
                File(folder, "%s-%02d-%d.png".format(kind, index + 1, level.id)).outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 90, it) }
            }
        }
    }
}
