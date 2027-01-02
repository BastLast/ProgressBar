package com.bastlast.progressbar

import android.content.Intent
import android.view.View
import android.widget.TextView

/** F-Droid only hands the game out: the achievements stay on the phone, in a screen of the game, and nothing leaves it. */
object TheShop : Shop {
    override val sign = "F-Droid" to R.drawable.f_droid

    override fun show(screen: Screen) {
        screen.findViewById<View>(R.id.achievements_card)?.setOnClickListener { screen.startActivity(Intent(screen, AchievementList::class.java)) }
        screen.findViewById<TextView>(R.id.achievements_count)?.text =
            screen.getString(R.string.achievements_count, Trophies.countEarned(screen), Achievements.all(screen).size)
        Banner.announce(screen)
    }

    override fun count(screen: Screen) = Banner.announce(screen)
}
