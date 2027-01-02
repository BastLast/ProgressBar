package com.bastlast.progressbar.workshop

import android.content.pm.PackageManager
import android.view.View
import android.widget.EditText
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Settings
import com.bastlast.progressbar.TheMail
import com.bastlast.progressbar.Tokens
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** Levels swapped for codes by the game of Google Play, with a server made up here: nothing is ever sent to the real one. */
class CodesTest : WorkshopPlayer() {
    private val asked = mutableListOf<Post.Request>()
    private var answer: Post.Answer? = null
    private var takesMs = 150L

    @Before fun makeUpTheServer() {
        TheMail.post = Post { request ->
            asked += request
            Thread.sleep(takesMs)
            answer
        }
    }

    private fun hasEarned(achievement: Achievement) = Achievements.steps(context, achievement) == achievement.steps

    private fun level(recipe: Recipe = Recipe.first()) = Post.Answer(200, Json.write(mapOf("recipes" to listOf(recipe.toJson()), "chain" to false)))

    private fun type(text: String) = shown()!!.let { screen -> onScreen { screen.findViewById<EditText>(R.id.field).setText(text) } }

    @Test fun aLevelIsSharedOnceAndTakenBack() {
        shelf.save(Shelf.Item(listOf(Recipe.first()), isWon = true))
        answer = Post.Answer(201, """{"code":"K7QM2X","key":"secret"}""")
        open(Workshop::class.java).run {
            choose("mine1_more", words("w_share"))
            asks("${words("w_code_is")}\nK7Q-M2X")
            press("copy")
            assertEquals(words("w_copied"), reads("copy"))
            press("close")
            assertEquals("POST" to "/levels", asked.single().method to asked.single().path)
            assertTrue(hasEarned(Achievement.YOUR_TURN))
            assertEquals(Shelf.Share("K7QM2X", "secret"), kept().mine.single().share)
            // Known from now on
            choose("mine1_more", words("w_share"))
            asks("${words("w_code_is")}\nK7Q-M2X")
            press("close")
            assertEquals(1, asked.size)
            answer = Post.Answer(200, """{"ok":true}""")
            choose("mine1_more", words("w_take_back"))
            press("take_back")
            assertTrue(waitUntil(5) { kept().mine.single().shares.isEmpty() })
            assertEquals("DELETE /levels/K7QM2X secret", asked.last().run { "$method $path $key" })
        }
    }

    @Test fun onlyWhatCanBeWonIsShared() {
        shelf.save(Shelf.Item(listOf(Recipe.first())))
        open(Workshop::class.java).run {
            choose("mine1_more", words("w_share"))
            asks(words("w_share_not_won"))
        }
        assertTrue(asked.isEmpty())
    }

    @Test fun aLevelIsReceivedAndPlayed() {
        answer = level()
        open(Workshop::class.java).press("code")
        type("k7q m2")
        shown()!!.press("ok")
        assertTrue("not a code", asked.isEmpty())
        type("k7q m2x")
        shown()!!.press("ok")
        waitFor(MadeLevel::class.java).run {
            repeat(10) { tap(stage.middle(2)) }
        }
        waitFor(Workshop::class.java)
        assertTrue(waitUntil(5) { kept().received.last().isWon })
        assertEquals("K7QM2X", kept().received.last().code)
        assertTrue(hasEarned(Achievement.MAIL))
        assertFalse(hasEarned(Achievement.HOME_MADE))
        // Once it is there, nobody is asked again
        shown()!!.press("code")
        type("K7Q-M2X")
        shown()!!.press("ok")
        waitFor(MadeLevel::class.java)
        assertEquals(1, asked.size)
    }

    /** The one place for all the codes: the secret one is typed there too, and the settings no longer ask. */
    @Test fun theSecretCodeIsTypedHereToo() {
        assertFalse(open(Settings::class.java).run { onScreen { findViewById<View>(R.id.code).isShown } })
        context.getSharedPreferences("tokens", 0).edit().clear().commit()
        val before = Tokens.left(context)
        open(Workshop::class.java).run {
            press("code")
            type("FZBYEIFEA")
            press("ok")
        }
        assertEquals(before + 1, Tokens.left(context))
        assertEquals("no level was asked for", 0, asked.size)
    }

    @Test fun whatGoesWrongIsTold() {
        open(Workshop::class.java).run {
            for ((given, told) in listOf(Post.Answer(404, "{}") to "unknown", Post.Answer(410, "{}") to "gone", null to "offline", Post.Answer(200, "<html>") to "offline", Post.Answer(200, """{"recipes":[{"format":99}],"chain":false}""") to "newer", Post.Answer(400, "{}") to "tooNew", Post.Answer(429, "{}") to "tooMany")) {
                answer = given
                press("code")
                type("K7QM2X")
                press("ok", 0)
                asks(words("w_trouble_$told"))
                press("ok")
            }
        }
        assertEquals(Samples.ALL.size, shelf.items.size)
    }

    /** Who does not wait is not brought back later. */
    @Test fun anAnswerThatIsNoLongerAwaitedIsLeft() {
        answer = level()
        // Long enough for the slowest machine to give up first
        takesMs = 4_000
        open(Workshop::class.java).run {
            press("code")
            type("K7QM2X")
            press("ok")
            press("stop")
            rest(takesMs + 800)
            assertNull(question())
            assertTrue(shown() is Workshop)
        }
        assertEquals(Samples.ALL.size, shelf.items.size)
    }

    @Test fun anOffensiveLevelIsReported() {
        shelf.save(Shelf.Item(listOf(Recipe.first()), isReceived = true, code = "AAAAAA"))
        answer = Post.Answer(200, """{"ok":true}""")
        open(Workshop::class.java).run {
            choose("received1_more", words("w_report"))
            press("report")
            asks(words("w_reported"))
        }
        assertEquals("POST /levels/AAAAAA/report", asked.single().run { "$method $path" })
    }

    @Test fun onlyThisGameMayUseTheInternet() {
        assertEquals(PackageManager.PERMISSION_GRANTED, context.checkSelfPermission("android.permission.INTERNET"))
        assertTrue(TheMail.isHere(context))
    }
}
