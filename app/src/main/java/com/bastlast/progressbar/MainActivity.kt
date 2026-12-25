package com.bastlast.progressbar

import android.content.Intent
import android.view.View

class MainActivity : Screen(R.layout.activity_main) {
    fun gotoLevel1(view: View) {
        startActivity(Progress.screenOf(this, Progress.currentLevel(this)))
    }

    fun goabout(view: View) {
        startActivity(Intent(this, About::class.java))
    }
}
