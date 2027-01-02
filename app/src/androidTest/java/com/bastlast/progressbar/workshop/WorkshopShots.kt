package com.bastlast.progressbar.workshop

import android.graphics.Bitmap
import androidx.test.platform.app.InstrumentationRegistry
import com.bastlast.progressbar.R
import java.io.File
import org.junit.Assume.assumeTrue
import org.junit.Test

/** No test: what the workshop looks like, when asked for with `-e shots workshop`. See [com.bastlast.progressbar.Shots]. */
class WorkshopShots : WorkshopPlayer() {
    private val samples get() = Samples.ALL

    private fun take(name: String, milliseconds: Long = 900) {
        rest(milliseconds)
        val folder = File(context.getExternalFilesDir(null), "shots").also { it.mkdirs() }
        instrumentation.uiAutomation.takeScreenshot()?.let { picture -> File(folder, "$name.png").outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 90, it) } }
    }

    @Test fun each() {
        assumeTrue(InstrumentationRegistry.getArguments().getString("shots") == "workshop")
        open(Workshop::class.java)
        take("workshop")
        open(TemplatesPage::class.java)
        take("templates")
        val (editor, draft) = edit(samples[2])
        tap((editor as Editor).stage.middle(1))
        take("editor")
        tap(editor.at(editor.key("mood")))
        take("menu-mood")
        shell("input keyevent KEYCODE_BACK")
        rest(500)
        tap(editor.at(editor.key("add")))
        take("menu-add")
        shell("input keyevent KEYCODE_BACK")
        rest(500)
        editor.press("actor")
        take("actors")
        editor.press("close_gallery")
        editor.choose("level", words("w_decor") + "…")
        take("decors")
        for (decor in listOf("circus", "ice", "street")) {
            editor.press("pick_$decor")
            take("editor-$decor")
            editor.choose("level", words("w_decor") + "…")
        }
        editor.press("pick_circus")
        editor.press("rules")
        waitFor(RulesPage::class.java)
        take("rules")
        shown()!!.press("try")
        waitFor(MadeLevel::class.java)
        take("play-circus", 1_500)
        samples.forEachIndexed { index, sample ->
            edit(sample).first.press("try")
            waitFor(MadeLevel::class.java)
            take("play-sample-$index", 1_200)
        }
    }

    private fun android.app.Activity.at(view: android.view.View) = onScreen { IntArray(2).also(view::getLocationOnScreen).let { it[0] + view.width / 2f to it[1] + view.height / 2f } }
}
