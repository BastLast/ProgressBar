package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.view.View
import android.widget.TextView
import androidx.test.platform.app.InstrumentationRegistry
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.hints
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
 * `-e shots screens` takes the other screens, and every clue too long for its place is told in the log. In another
 * language: `adb shell cmd locale set-app-locales com.bastlast.progressbar --locales de`, before.
 *
 * They are left in /sdcard/Android/data/com.bastlast.progressbar/files/shots.
 */
class Shots : Player() {
    private val asked = InstrumentationRegistry.getArguments()

    @Test fun each() {
        val kind = asked.getString("shots")
        assumeTrue(kind == "base" || kind == "hard")
        val mode = if (kind == "hard") Mode.PRACTICE else Mode.BASE
        val places = (asked.getString("from")?.toInt() ?: 1)..(asked.getString("to")?.toInt() ?: LEVELS.size)
        val only = asked.getString("only")?.split(",")?.map { it.toInt() }
        asked.getString("look")?.let { name -> onScreen { Look.choose(context, Look.entries.first { it.name.equals(name, true) }) } }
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

    private val folder by lazy { File(context.getExternalFilesDir(null), "shots").also { it.mkdirs() } }

    private fun take(name: String) = instrumentation.uiAutomation.takeScreenshot()?.let { keep(name, it) }

    private fun keep(name: String, picture: Bitmap) = File(folder, "$name.png").outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 90, it) }

    private fun show(name: String, intent: Intent, milliseconds: Long = 1_200, then: Activity.() -> Unit = {}) {
        if (asked.getString("only")?.split(",")?.contains(name) == false) return
        val screen = open(intent)
        rest(milliseconds)
        screen.then()
        take(name)
    }

    @Test fun screens() {
        assumeTrue(asked.getString("shots") == "screens")
        asked.getString("look")?.let { name -> onScreen { Look.choose(context, Look.entries.first { it.name.equals(name, true) }) } }
        fun screen(type: Class<*>) = Intent(context, type)
        val kept = context.getSharedPreferences(Hard.FILE, 0)
        kept.edit().clear().commit()
        reach(LEVELS[40])
        show("menu-underway", screen(MainActivity::class.java))
        reach(null)
        context.openFileOutput("done", 0).use { it.write(LEVELS.joinToString(",") { level -> level.id.toString() }.toByteArray()) }
        show("menu", screen(MainActivity::class.java))
        show("levels", screen(LevelChoice::class.java))
        show("settings", screen(Settings::class.java))
        show("startover", screen(StartOver::class.java))
        show("speedrun", screen(Speedrun::class.java))
        show("end", screen(TheEnd::class.java), 5_500) { keep("card-end", onScreen { ShareCard.ofTheEnd(this as Screen, 100).picture() }) }
        show("speedrun-over", screen(Speedrun::class.java).putExtra(Speedrun.TIME, 5_025_300L).putExtra(Speedrun.PASSED, 3).putExtra(Speedrun.IS_RECORD, true)) {
            keep("card-run", onScreen { ShareCard.ofRun(this as Screen, 5_025_300, 100, 3, true).picture() })
        }
        Hard.show(context, true)
        show("menu-hard", screen(MainActivity::class.java))
        Hard.start(context)
        kept.edit().putInt("next", 31).putString("falls", "3:4,7:2,41:10").putLong("elapsed", 95 * 60_000L).commit()
        show("menu-hard-underway", screen(MainActivity::class.java)) { onScreen { (this as MainActivity).speedrun(findViewById(R.id.speedrun)) }; rest(300) }
        show("climb", Hard.goOn(context))
        show("fall", Hard.goOn(context), 1_600) {
            onScreen { (this as com.bastlast.progressbar.levels.Level).fall() }
            rest(420)
        }
        rest(1_500)
        kept.edit().putInt("next", LEVELS.last().id).commit()
        Hard.win(context, LEVELS.last().id)
        show("hardend", Hard.goOn(context), 2_500) { keep("card-hard", onScreen { (this as HardEnd).card().picture() }) }
        Hard.show(context, false)
        for ((name, type) in listOf("workshop" to com.bastlast.progressbar.workshop.Workshop::class.java, "templates" to com.bastlast.progressbar.workshop.TemplatesPage::class.java)) show(name, screen(type))
        reach(LEVELS[30])
        context.getSharedPreferences("patience", 0).edit().clear().commit()
        show("clues", screen(LEVELS[30])) { onScreen { repeat(2) { (this as com.bastlast.progressbar.levels.Level).help(findViewById(R.id.help)); findViewById<View>(R.id.yes).performClick() } }; rest(700) }
        show("skip", screen(LEVELS[30])) { onScreen { (this as com.bastlast.progressbar.levels.Level).skip(findViewById(R.id.skip)) }; rest(500) }
        tellLongClues()
    }

    /** The two clues of each level, in the place and the letters they have there. */
    private fun tellLongClues() {
        val screen = open(Intent(context, LEVELS[0]))
        onScreen {
            val dp = screen.resources.displayMetrics.density
            val words = screen.findViewById<TextView>(R.id.hint)
            val room = screen.window.decorView.height / dp
            LEVELS.forEachIndexed { index, level ->
                val high = level.hints(screen).sumOf { clue ->
                    words.text = clue
                    words.measure(View.MeasureSpec.makeMeasureSpec((220 * dp).toInt(), View.MeasureSpec.AT_MOST), View.MeasureSpec.UNSPECIFIED)
                    words.measuredHeight
                } / dp + 48 + 20
                if (high > room * 0.62f) android.util.Log.i("Shots", "clues of place ${index + 1}: $high dp out of $room")
            }
        }
    }
}
