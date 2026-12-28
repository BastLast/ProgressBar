package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.Intent
import android.os.Bundle
import android.widget.ProgressBar
import androidx.core.animation.doOnEnd

/** Keeps the misspelt name of the first version: Android would drop the shortcuts of the players along with it. */
class Splasscreen : Screen(R.layout.activity_splash) {
    private var animation: ObjectAnimator? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        animation = ObjectAnimator.ofInt(findViewById<ProgressBar>(R.id.bar), "progress", 0, FULL).apply {
            duration = FILLING_MS
            doOnEnd {
                startActivity(Intent(this@Splasscreen, if (Tokens.mustStartOver(this@Splasscreen)) StartOver::class.java else MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NO_ANIMATION))
                finish()
            }
            start()
        }
    }

    override fun onDestroy() {
        // Left before the bar is full: the menu must not open by itself later
        animation?.removeAllListeners()
        animation?.cancel()
        super.onDestroy()
    }

    private companion object {
        const val FULL = 100
        const val FILLING_MS = 500L
    }
}
