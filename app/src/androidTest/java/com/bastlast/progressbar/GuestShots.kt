package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.view.ViewGroup
import androidx.test.platform.app.InstrumentationRegistry
import com.bastlast.progressbar.levels.LostPercent
import com.bastlast.progressbar.levels.NinetyNine
import com.bastlast.progressbar.levels.OneButton
import com.bastlast.progressbar.levels.id
import java.io.File
import org.junit.Assume.assumeTrue
import org.junit.Test

/** No test: level 99 and its lost percent, when asked for with `-e shots guest`. See [Shots]. */
class GuestShots : LevelPlayer() {
    private fun take(name: String) = instrumentation.uiAutomation.takeScreenshot()?.let { picture ->
        File(File(context.getExternalFilesDir(null), "shots").also { it.mkdirs() }, "$name.png").outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 90, it) }
    }

    private fun Activity.touchTheDoor() = press(onScreen { (this as NinetyNine).doorAt }.let { on(it.first, it.second) })

    private fun NinetyNine.waitFor(phase: NinetyNine.Phase) = waitUntil { onScreen { this.phase } == phase }

    @Test fun each() {
        assumeTrue(InstrumentationRegistry.getArguments().getString("shots") == "guest")
        LostPercent.write(context, LostPercent.HOME)
        (open(99) as NinetyNine).run {
            live(600); take("1-base-a")
            for (shot in 1..4) { live(700); take("1-base-b$shot") }
            waitFor(NinetyNine.Phase.GONE); live(600); take("1-base-c-partie")
            touchTheDoor(); rest(250); take("1-base-d-porte")
        }
        (open(Intent(context, OneButton::class.java)) as OneButton).run {
            live(900); take("2-un-a")
            for (turn in 1..8) { press(at(R.id.button)); rest(250) }
            rest(300); take("2-un-b-pleine")
            rest(900)
            repeat(2) { onScreen { help(findViewById(R.id.help)); findViewById<android.view.View>(R.id.yes).performClick() } }
            rest(700); take("2-un-c-indices")
            onScreen { guest!!.let { it.left + it.width / 2f + it.translationX to it.top + it.height / 2f + it.translationY } }.let { press(it) }
            rest(250); take("2-un-d-attrape")
        }
        waitUntil { shown() is NinetyNine }
        for (shot in 1..4) { rest(550); take("3-retour-$shot") }
        for (kind in listOf("hard", "run")) {
            val intent = if (kind == "hard") Mode.PRACTICE.open(context, NinetyNine::class.java) else {
                context.openFileOutput("done", 0).use { it.write(com.bastlast.progressbar.levels.LEVELS.joinToString(",") { level -> level.id.toString() }.toByteArray()) }
                onScreen { Run.start(context) }
                context.getSharedPreferences("run", 0).edit().putInt("next", 99).commit()
                Intent(context, NinetyNine::class.java)
            }
            (open(intent) as NinetyNine).run {
                waitFor(NinetyNine.Phase.GONE); live(300); take("4-$kind-a-porte")
                touchTheDoor(); rest(250); take("4-$kind-b-ouvre")
                waitUntil { onScreen { isRoomOpen } }; rest(200); take("4-$kind-c-piece")
                if (kind == "hard") { waitUntil { !onScreen { isLooking } }; rest(150); take("4-$kind-d-dos") }
                press(NinetyNine.LOST_AT.let { on(it.first, it.second) }); rest(300); take("4-$kind-e-attrape")
                rest(900); take("4-$kind-f-retour")
            }
        }
    }
}
