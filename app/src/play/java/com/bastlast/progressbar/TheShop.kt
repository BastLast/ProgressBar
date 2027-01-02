package com.bastlast.progressbar

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.TextView
import android.widget.Toast
import androidx.appcompat.widget.SwitchCompat
import androidx.core.content.edit
import androidx.core.net.toUri
import androidx.core.view.isInvisible
import androidx.core.view.isVisible

/** Google Play: its achievements and its ranking, for who wants them, and the stars. Its views are in the layouts of this folder. */
object TheShop : Shop {
    override val name = "Google Play"
    override val logo = R.drawable.google_play

    private const val ASKED = "asked_for_stars"

    /** What was achieved on the screen before is sent from here. */
    override fun show(screen: Screen) {
        Sharing.send(screen)
        countAchievements(screen)
        showSwitch(screen)
        screen.findViewById<View>(R.id.ranking)?.apply {
            isVisible = Sharing.canBeOn(screen)
            setOnClickListener { open(screen, it, Sharing::ranking) }
        }
        screen.findViewById<View>(R.id.ranking_hard)?.apply {
            isVisible = Hardcore.RANKING.isNotEmpty() && Sharing.canBeOn(screen)
            setOnClickListener { open(screen, it, Sharing::rankingOfClimbs) }
        }
        screen.findViewById<View>(R.id.rate)?.setOnClickListener { rate(screen) }
    }

    /** The card of the menu and of the end screen; without the services of Google there is none. */
    private fun countAchievements(screen: Screen) {
        screen.findViewById<View>(R.id.achievements_card)?.apply {
            isVisible = Sharing.canBeOn(screen)
            setOnClickListener { open(screen, it, Sharing::list) }
        }
        screen.findViewById<TextView>(R.id.achievements_shop)?.apply {
            setText(R.string.play_games)
            isVisible = true
        }
        screen.findViewById<TextView>(R.id.achievements_count)?.text =
            screen.getString(R.string.achievements_count, Achievements.countEarned(screen), Achievements.all(screen).size)
    }

    /** In the settings. While Google is being asked, which its tag tells, the switch waits where the player put it. */
    private fun showSwitch(screen: Screen) {
        val isOn = Sharing.isOn(screen)
        screen.findViewById<SwitchCompat>(R.id.play_games)?.apply {
            isInvisible = !Sharing.canBeOn(screen)
            isChecked = isOn || tag != null
            setOnClickListener { turn(screen, this) }
        }
        screen.findViewById<View>(R.id.achievements)?.apply {
            isVisible = isOn
            setOnClickListener { open(screen, it, Sharing::list) }
        }
    }

    private fun turn(screen: Screen, switch: SwitchCompat) {
        if (!switch.isChecked) {
            switch.tag = null
            Sharing.turnOff(screen)
            showSwitch(screen)
            return
        }
        switch.tag = ASKED
        Sharing.turnOn(screen) { connected ->
            switch.tag = null
            if (!screen.isDestroyed) {
                showSwitch(screen)
                if (!connected) sayGoogleIsSilent(screen)
            }
        }
    }

    override fun hasAnOffer(context: Context) = Sharing.mustOffer(context)

    /** Tells of Google Play Games, once; nothing starts unless the player says yes. */
    override fun offer(screen: Screen, box: View) {
        Sharing.offered(screen)
        screen.ask(box, R.string.offer_achievements) {
            Sharing.turnOn(screen) { connected ->
                if (connected) countAchievements(screen) else sayGoogleIsSilent(screen)
            }
        }
    }

    private fun open(screen: Screen, view: View, find: (Activity, (Intent?) -> Unit) -> Unit) {
        view.isEnabled = false
        find(screen) { found ->
            view.isEnabled = true
            when {
                screen.isDestroyed -> Unit
                found == null -> sayGoogleIsSilent(screen)
                else -> screen.visit.launch(found)
            }
        }
    }

    private fun sayGoogleIsSilent(screen: Screen) = Toast.makeText(screen, R.string.play_games_silent, Toast.LENGTH_SHORT).show()

    /** Asks for stars, once only: the button to rate the game stays for later. */
    override fun finish(end: TheEnd) {
        val kept = end.getSharedPreferences("end", Context.MODE_PRIVATE)
        if (kept.getBoolean(ASKED, false)) {
            return
        }
        kept.edit { putBoolean(ASKED, true) }
        end.ask(end.veil(), R.string.ask_stars) { rate(end) }
    }

    private fun rate(screen: Screen) {
        try {
            screen.startActivity(Intent(Intent.ACTION_VIEW, "market://details?id=${screen.packageName}".toUri()))
        } catch (_: ActivityNotFoundException) {
            screen.startActivity(Intent(Intent.ACTION_VIEW, "https://play.google.com/store/apps/details?id=${screen.packageName}".toUri()))
        }
    }
}
