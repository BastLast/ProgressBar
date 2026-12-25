package com.bastlast.progressbar

import android.content.ActivityNotFoundException
import android.content.Intent
import android.view.View
import androidx.core.net.toUri

/** Shown once every level is done. */
class Tempend : Screen(R.layout.activity_tempend) {
    fun rate(view: View) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, "market://details?id=$packageName".toUri()))
        } catch (_: ActivityNotFoundException) {
            startActivity(Intent(Intent.ACTION_VIEW, "https://play.google.com/store/apps/details?id=$packageName".toUri()))
        }
    }

    fun restart(view: View) {
        Progress.save(this, 1)
        startActivity(Progress.screenOf(this, 1))
        finish()
    }
}
