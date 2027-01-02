package com.bastlast.progressbar

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.annotation.VisibleForTesting
import com.bastlast.progressbar.workshop.Errand
import com.bastlast.progressbar.workshop.Mail
import com.bastlast.progressbar.workshop.Page
import com.bastlast.progressbar.workshop.Post
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

/**
 * Google Play: the game speaks to the server of the levels itself, and to no other, only when the player shares, asks
 * for, reports or takes back a level.
 */
object TheMail : Mail {
    private const val PATIENCE_MS = 15_000

    /** More than the server ever sends. */
    private const val LONGEST = 1_000_000

    @VisibleForTesting
    internal var post = Post(::ask)
    private val worker = Executors.newCachedThreadPool()
    private val screen = Handler(Looper.getMainLooper())

    override fun isHere(context: Context) = true

    override fun carry(page: Page, errand: Errand, done: (Errand.Answer) -> Unit) = worker.execute {
        val answer = errand.through(post)
        screen.post { done(answer) }
    }

    /** Nothing is kept on the phone but the levels themselves. */
    private fun ask(request: Post.Request): Post.Answer? = try {
        val line = URL(Post.ADDRESS + request.path).openConnection() as HttpURLConnection
        try {
            line.run {
                requestMethod = request.method
                connectTimeout = PATIENCE_MS
                readTimeout = PATIENCE_MS
                useCaches = false
                request.key?.let { setRequestProperty("Authorization", "Bearer $it") }
                request.body?.let { body ->
                    doOutput = true
                    setRequestProperty("Content-Type", "application/json")
                    outputStream.use { it.write(body.toByteArray()) }
                }
                val status = responseCode
                Post.Answer(status, (if (status < HttpURLConnection.HTTP_BAD_REQUEST) inputStream else errorStream)?.use(::read).orEmpty())
            }
        } finally {
            line.disconnect()
        }
    } catch (_: IOException) {
        null
    }

    private fun read(from: InputStream): String {
        val all = ByteArrayOutputStream()
        val part = ByteArray(8_192)
        while (true) {
            val length = from.read(part)
            if (length < 0) return all.toString("UTF-8")
            all.write(part, 0, length)
            if (all.size() > LONGEST) throw IOException("too long")
        }
    }
}
