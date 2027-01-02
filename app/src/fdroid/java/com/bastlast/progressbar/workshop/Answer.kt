package com.bastlast.progressbar.workshop

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import com.bastlast.progressbar.TheMail

/** Opened by the browser with the answer of the server, for an instant: what comes of it is shown where it was asked for. */
class Answer : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val heard = intent.data?.let { TheMail.hear(this, it, Workshop.shelf(this)::find) }
        if (heard != null && !TheMail.give(heard.first, heard.second)) Workshop.late = heard
        // The game comes back to the front as it was left, or in the workshop if Android closed it
        val isLate = Workshop.late != null
        val game = if (isLate) Intent(this, Workshop::class.java) else packageManager.getLaunchIntentForPackage(packageName)
        game?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)?.let(::startActivity)
        finish()
    }
}
