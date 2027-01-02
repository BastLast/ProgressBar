package com.bastlast.progressbar.workshop

import android.app.Activity
import android.app.Instrumentation
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import androidx.core.net.toUri
import com.bastlast.progressbar.TheMail
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Levels swapped for codes by the browser, whose page is played here (src/fdroid/SHARING.md). */
class MailTest : WorkshopPlayer() {
    private fun said(address: Uri) = address.fragment!!.split('&').associate { it.substringBefore('=') to it.substringAfter('=') }

    /** What the page opens once the server has answered. */
    private fun back(ask: String, status: Int, body: String) = "progressbar-levels://answer#ask=$ask&status=$status&body=${TheMail.pack(body)}".toUri()

    /** Asks for something from a screen, and catches the address before the browser does. */
    private fun carry(errand: Errand, done: (Errand.Answer) -> Unit = {}): Uri {
        val page = open(Workshop::class.java) as Page
        var address: Uri? = null
        val monitor = object : Instrumentation.ActivityMonitor() {
            override fun onStartActivity(intent: Intent): Instrumentation.ActivityResult? {
                if (intent.data?.scheme != "https") return null
                address = intent.data
                return Instrumentation.ActivityResult(Activity.RESULT_OK, null)
            }
        }
        instrumentation.addMonitor(monitor)
        onScreen { TheMail.carry(page, errand, done) }
        assertTrue(waitUntil(5) { address != null })
        instrumentation.removeMonitor(monitor)
        return address!!
    }

    @Test fun aLevelGoesThroughTheBrowserAndComesBackWithItsCode() {
        val item = Shelf.Item(listOf(Recipe.first()), isWon = true)
        shelf.save(item)
        var heard: Errand.Answer? = null
        val address = carry(Errand.Share(item)) { heard = it }
        assertEquals("https://levels.bastlast.com/jeu", address.toString().substringBefore('#'))
        val said = said(address)
        assertEquals("1" to "share", said["v"] to said["do"])
        // The page finds there what the server is sent by the other game
        assertEquals(Post.pack(item), TheMail.unpack(said.getValue("level")))
        val (errand, answer) = TheMail.hear(context, back(said.getValue("ask"), 201, """{"code":"K7QM2X","key":"k"}"""), shelf::find)!!
        assertTrue(onScreen { TheMail.give(errand, answer) })
        assertEquals(Post.Receipt("K7QM2X", "k"), (heard as Errand.Answer.Code).receipt)
        assertFalse("once", onScreen { TheMail.give(errand, answer) })
    }

    @Test fun aLevelComesByTheBrowser() {
        val ask = said(carry(Errand.Fetch("K7QM2X"))).also { assertEquals("K7QM2X", it["code"]) }.getValue("ask")
        val body = Json.write(mapOf("recipes" to listOf(Recipe.first().toJson()), "chain" to false))
        // Any page may open the game: only the answer to what was asked is listened to, and only once
        assertNull(TheMail.hear(context, back("another", 200, body), shelf::find))
        val heard = TheMail.hear(context, back(ask, 200, body), shelf::find)
        assertEquals(listOf(Recipe.first()), (heard!!.second as Errand.Answer.Level).item.recipes)
        assertNull(TheMail.hear(context, back(ask, 200, body), shelf::find))
    }

    @Test fun whatThePageSaysIsNotTrusted() {
        val offline = Post.Trouble.Kind.OFFLINE
        // What has the shape of a level, but is not one of ours, comes from a later version; the rest is no answer
        for ((status, body, trouble) in listOf(
            Triple(200, "<html>", offline), Triple(200, """{"recipes":[{"format":1,"clue":"call me"}],"chain":false}""", Post.Trouble.Kind.NEWER), Triple(200, "0".repeat(2_000_000), offline),
            Triple(400, "", Post.Trouble.Kind.TOO_NEW), Triple(404, "", Post.Trouble.Kind.UNKNOWN), Triple(0, "", offline)
        )) {
            val ask = said(carry(Errand.Fetch("K7QM2X"))).getValue("ask")
            val answer = TheMail.hear(context, back(ask, status, body), shelf::find)!!.second as Errand.Answer.Trouble
            assertEquals("$status ${body.take(20)}", trouble, answer.kind)
        }
    }

    @Test fun everyCodeIsTakenBackAtOnce() {
        val item = Shelf.Item(listOf(Recipe.first())).shared("AAAAAA", "one").shared("BBBBBB", "two").shared("CCCCCC", null)
        shelf.save(item)
        val said = said(carry(Errand.TakeBack(item)))
        assertEquals("AAAAAA:one,BBBBBB:two", said["codes"])
        assertEquals(Errand.Answer.Done, TheMail.hear(context, back(said.getValue("ask"), 200, ""), shelf::find)!!.second)
    }

    /** The answer came once Android had closed the game: it is shown in the workshop. */
    @Test fun aLateAnswerIsNotLost() {
        val item = Shelf.Item(listOf(Recipe.first()), isWon = true)
        shelf.save(item)
        Workshop.late = Errand.Share(item) to Errand.Answer.Code(Post.Receipt("K7QM2X", "k"))
        open(Workshop::class.java).asks("${words("w_code_is")}\nK7Q-M2X")
        assertEquals("K7QM2X", kept().mine.single().share?.code)
    }

    /** Until the page is there, nothing speaks of codes, and nobody can open the game from outside. */
    @Test fun withoutItsPageThereIsNoSharing() {
        if (TheMail.isHere(context)) return
        shelf.save(Shelf.Item(listOf(Recipe.first()), isWon = true))
        open(Workshop::class.java).run {
            assertNull(find("code"))
            assertFalse(key("mine1_more").let { key -> onScreen { key.choices!!.any { it.title == words("w_share") } } })
        }
        val (editor, _) = edit(Recipe.first())
        assertFalse(editor.key("level").let { key -> onScreen { key.choices!!.any { it.title == words("w_share") } } })
        assertNull(context.packageManager.resolveActivity(Intent(Intent.ACTION_VIEW, "progressbar-levels://answer".toUri()), 0))
    }

    @Test fun thisGameMayNotUseTheInternet() {
        assertEquals(PackageManager.PERMISSION_DENIED, context.checkSelfPermission("android.permission.INTERNET"))
        assertNotNull(context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS).requestedPermissions?.single { it.endsWith("VIBRATE") })
    }
}
