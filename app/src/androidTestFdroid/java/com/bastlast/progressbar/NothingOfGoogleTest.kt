package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.view.descendants
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.isPlayableOn
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** The game of F-Droid: no ranking, no stars, nothing to turn on, and no hole where they would be. */
class NothingOfGoogleTest : Player() {
    @Before fun finishTheGame() {
        listOf("achievements", "end", "run").forEach { context.getSharedPreferences(it, 0).edit().clear().commit() }
        reach(null)
        context.getSharedPreferences("achievements", 0).edit().clear().commit()
    }

    private fun open(screen: Class<out Activity>) = open(Intent(context, screen))

    /** To be asked for on the thread of the screen. */
    private fun Activity.views() = (window.decorView as ViewGroup).descendants.filter { it.isShown }.toList()

    /** What can be read on the buttons, each of which has to do something. */
    private fun Activity.keys(): List<String> = onScreen {
        views().filter { it.isClickable && it is TextView }.onEach { assertTrue("$it does nothing", it.hasOnClickListeners() || it.id == R.id.code) }.map { (it as TextView).text.toString() }
    }

    private fun texts(vararg ids: Int) = ids.map(context::getString)

    @Test fun theMenuOffersNothing() = open(MainActivity::class.java).run {
        rest(1_000)
        assertNull(onScreen { findViewById<View>(R.id.question) })
        assertEquals(texts(R.string.play, R.string.speedrun, R.string.levels, R.string.explain, R.string.settings), keys())
        assertFalse(onScreen { findViewById<View>(R.id.achievements_shop).isShown })
    }

    @Test fun theEndDoesNotAskForStars() = open(TheEnd::class.java).run {
        rest(5_500)
        assertNull(onScreen { findViewById<View>(R.id.question) })
        assertEquals(texts(R.string.play_again, R.string.speedrun), keys())
    }

    @Test fun theSettingsKeepTheLooksTheSoundAndTheTokens() = open(Settings::class.java).run {
        assertEquals(texts(R.string.sound) + "" + context.getString(R.string.back), keys())
        assertTrue(onScreen { views().any { it.id == R.id.tokens } })
        assertTrue(onScreen { views().any { it is TextView && it.text.toString() == context.getString(R.string.settings) } })
    }

    @Test fun theRunKeepsItsBestTimeAlone() {
        val playable = LEVELS.count { it.isPlayableOn(context) }
        context.getSharedPreferences("run", 0).edit().putLong("record", 600_000).putInt("recordLevels", playable).commit()
        open(Speedrun::class.java).run {
            assertEquals(texts(R.string.run_go, R.string.back), keys())
            assertTrue("10:00.0" in onScreen { findViewById<TextView>(R.id.run_text).text })
        }
    }

    @Test fun noScreenNamesGoogle() {
        for (screen in listOf(MainActivity::class.java, About::class.java, AchievementList::class.java, Settings::class.java, Speedrun::class.java, TheEnd::class.java)) {
            open(screen).run {
                assertFalse(screen.simpleName, onScreen { views().any { it is TextView && "google" in it.text.toString().lowercase() } })
            }
        }
    }
}
