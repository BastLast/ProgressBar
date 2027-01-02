package com.bastlast.progressbar

import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Base64
import androidx.core.content.edit
import androidx.core.net.toUri
import com.bastlast.progressbar.workshop.Errand
import com.bastlast.progressbar.workshop.Mail
import com.bastlast.progressbar.workshop.Page
import com.bastlast.progressbar.workshop.Post
import com.bastlast.progressbar.workshop.Shelf
import java.io.ByteArrayOutputStream
import java.util.UUID
import java.util.zip.DataFormatException
import java.util.zip.Deflater
import java.util.zip.Inflater

/**
 * F-Droid: this game may not use the internet. What it has to ask the server of the levels is opened in the browser,
 * in a page that asks the player, then the server, and comes back with the answer. All that is passed is after the "#",
 * which a browser sends to nobody. What the page has to do is told in src/fdroid/SHARING.md.
 */
object TheMail : Mail {
    private const val PAGE = Post.ADDRESS + "/jeu"
    private const val FILE = "mail"
    private const val ASKED = "asked"
    private const val WHAT = "what"
    private const val ABOUT = "about"

    /** More than any level is once unpacked: what comes from a page may be made to exhaust the phone. */
    private const val LONGEST = 1_000_000

    /** Who waits for the answer, as long as Android has not closed the game behind the browser. */
    private var waiting: Triple<String, Errand, (Errand.Answer) -> Unit>? = null

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    override fun isHere(context: Context) = context.resources.getBoolean(R.bool.levels_page)

    override fun carry(page: Page, errand: Errand, done: (Errand.Answer) -> Unit) {
        val asked = UUID.randomUUID().toString()
        waiting = Triple(asked, errand, done)
        remember(page, asked, errand)
        try {
            page.startActivity(Intent(Intent.ACTION_VIEW, write(asked, errand)))
        } catch (_: ActivityNotFoundException) {
            // A phone without any browser
            done(Errand.Answer.Trouble(Post.Trouble.Kind.OFFLINE))
        }
    }

    /** Written down at once: the browser may take all the memory. */
    @SuppressLint("ApplySharedPref")
    private fun remember(context: Context, asked: String, errand: Errand) = kept(context).edit(commit = true) {
        putString(ASKED, asked)
        putString(WHAT, name(errand))
        putString(ABOUT, when (errand) {
            is Errand.Share -> errand.item.id
            is Errand.Fetch -> errand.code
            is Errand.Report -> errand.code
            is Errand.TakeBack -> errand.item.id
        })
    }

    private fun name(errand: Errand) = when (errand) {
        is Errand.Share -> "share"
        is Errand.Fetch -> "get"
        is Errand.Report -> "report"
        is Errand.TakeBack -> "takeback"
    }

    internal fun write(asked: String, errand: Errand): Uri {
        val about = when (errand) {
            is Errand.Share -> "level=" + pack(Post.pack(errand.item))
            is Errand.Fetch -> "code=" + errand.code
            is Errand.Report -> "code=" + errand.code
            is Errand.TakeBack -> "codes=" + errand.item.shares.filter { it.key != null }.joinToString(",") { "${it.code}:${it.key}" }
        }
        return "$PAGE#v=1&do=${name(errand)}&ask=$asked&$about".toUri()
    }

    /**
     * The page is back. Any other page could open the game the same way: only the answer to what was just asked is
     * listened to, once, and what it says is checked as anything that comes from a stranger.
     */
    internal fun hear(context: Context, answer: Uri, find: (String) -> Shelf.Item?): Pair<Errand, Errand.Answer>? {
        val said = answer.fragment.orEmpty().split('&').associate { it.substringBefore('=') to it.substringAfter('=', "") }
        val kept = kept(context)
        val asked = kept.getString(ASKED, null)
        if (asked == null || said["ask"] != asked) return null
        val about = kept.getString(ABOUT, null).orEmpty()
        val errand = when (kept.getString(WHAT, null)) {
            "share" -> Errand.Share(find(about) ?: return null)
            "get" -> Errand.Fetch(about)
            "report" -> Errand.Report(about)
            "takeback" -> Errand.TakeBack(find(about) ?: return null)
            else -> return null
        }
        kept.edit { clear() }
        // As if it had been asked for from here
        val post = Post { said["status"]?.toIntOrNull()?.let { status -> Post.Answer(status, unpack(said["body"].orEmpty()).orEmpty()) } }
        return errand to errand.through(post)
    }

    /** Gives the answer to who still waits for it; false when nobody does any more. */
    internal fun give(errand: Errand, answer: Errand.Answer): Boolean {
        val (_, _, done) = waiting ?: return false
        waiting = null
        done(answer)
        return true
    }

    internal fun pack(text: String): String {
        val deflater = Deflater(Deflater.BEST_COMPRESSION, true).apply {
            setInput(text.toByteArray())
            finish()
        }
        val packed = ByteArrayOutputStream()
        val part = ByteArray(4_096)
        while (!deflater.finished()) packed.write(part, 0, deflater.deflate(part))
        deflater.end()
        return Base64.encodeToString(packed.toByteArray(), FLAGS)
    }

    internal fun unpack(text: String): String? {
        val inflater = Inflater(true)
        return try {
            inflater.setInput(Base64.decode(text, FLAGS))
            val all = ByteArrayOutputStream()
            val part = ByteArray(4_096)
            while (!inflater.finished()) {
                val length = inflater.inflate(part)
                all.write(part, 0, length)
                if (length == 0 || all.size() > LONGEST) return null
            }
            all.toString("UTF-8")
        } catch (_: DataFormatException) {
            null
        } catch (_: IllegalArgumentException) {
            null
        } finally {
            inflater.end()
        }
    }

    private const val FLAGS = Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING
}
