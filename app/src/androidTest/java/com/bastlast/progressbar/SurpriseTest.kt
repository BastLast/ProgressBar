package com.bastlast.progressbar

import android.app.Activity
import android.content.Intent
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.TextView
import androidx.core.view.descendants
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The words that do something where the secret code goes. */
class SurpriseTest : Player() {
    private fun Activity.enter(code: String) = onScreen {
        findViewById<EditText>(R.id.code).run {
            setText(code)
            onEditorAction(EditorInfo.IME_ACTION_DONE)
        }
    }

    private fun Activity.rains() = onScreen { (window.decorView as ViewGroup).descendants.any { it is BananaRain } }

    @Test fun theWordsAreKnownHoweverTheyAreWritten() {
        assertEquals(Surprise.BANANAS, Surprise.of(" Banane "))
        assertEquals(Surprise.BANANAS, Surprise.of("バナナ"))
        assertEquals(Surprise.CROWNICLES, Surprise.of("DraftBot"))
        assertEquals(Surprise.CROWNICLES, Surprise.of("crownicles"))
        assertNull(Surprise.of("fzbyeifea"))
        assertNull(Surprise.of(""))
    }

    @Test fun bananasFallThenAreGone() {
        val tokens = Tokens.left(context)
        val settings = open(Intent(context, Settings::class.java))
        settings.enter("banane")
        rest(500)
        assertTrue(settings.rains())
        rest(5_000)
        assertFalse(settings.rains())
        assertEquals(tokens, Tokens.left(context))
    }

    @Test fun crowniclesIsPraisedThenOpened() {
        val settings = open(Intent(context, Settings::class.java))
        settings.enter("draftbot")
        rest(300)
        assertEquals(context.getString(R.string.code_crownicles), onScreen { settings.findViewById<TextView>(R.id.question_text).text.toString() })
        rest(2_500)
        assertEquals("nothing opens by itself", settings, shown())
        onScreen { settings.findViewById<View>(R.id.yes).performClick() }
        rest(3_000)
        assertNull("the browser is over the game", shown())
    }
}
