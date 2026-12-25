package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.Intent
import android.os.Bundle
import android.widget.ProgressBar
import androidx.core.animation.doOnEnd

class Splasscreen : Screen(R.layout.activity_splasscreen) {
    private var animation: ObjectAnimator? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        animation = ObjectAnimator.ofInt(findViewById<ProgressBar>(R.id.progress_horizontal), "progress", 0, Level.FULL).apply {
            duration = FILLING_MS
            doOnEnd {
                startActivity(Intent(this@Splasscreen, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NO_ANIMATION))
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
        const val FILLING_MS = 500L
    }
}
