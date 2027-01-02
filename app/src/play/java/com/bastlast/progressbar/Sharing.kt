package com.bastlast.progressbar

import android.app.Activity
import android.content.Context
import android.content.Intent
import androidx.annotation.VisibleForTesting
import androidx.core.content.edit

/**
 * Sends to Google Play Games what is counted on the phone. It is off until chosen, in the settings or by opening the
 * list, and nothing of Google starts before; once on, all that is due is sent, however old.
 */
object Sharing {
    /** That of [Achievements], where these two have always been kept. */
    private const val FILE = "achievements"
    private const val ON = "on"
    private const val OFFERED = "offered"

    @VisibleForTesting
    internal var games: Games = GooglePlayGames

    /** What Google has already been told since the game was started. */
    private val sent = mutableMapOf<Achievement, Int>()
    private var sentTime: Long? = null
    private var sentClimb: Long? = null

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun canBeOn(context: Context): Boolean = games.isHere(context)

    /** Whether to tell, once, a player who has just earned something that it can be kept. Not one who already chose. */
    fun mustOffer(context: Context): Boolean =
        canBeOn(context) && !kept(context).contains(ON) && !kept(context).getBoolean(OFFERED, false) && Achievements.countEarned(context) > 0

    fun offered(context: Context) = kept(context).edit { putBoolean(OFFERED, true) }

    fun isOn(context: Context): Boolean = kept(context).getBoolean(ON, false)

    /** Asks Google, then the player if need be; without a yes from both, it stays off. */
    fun turnOn(activity: Activity, answer: (Boolean) -> Unit) = games.connect(activity, asking = true) { connected ->
        if (connected) {
            kept(activity).edit { putBoolean(ON, true) }
            sent.clear()
            sentTime = null
            sentClimb = null
            send(activity)
        }
        answer(connected)
    }

    fun turnOff(context: Context) = kept(context).edit { putBoolean(ON, false) }

    /** Sends what is due and was not yet. What does not get through is tried again on the next screen. */
    fun send(activity: Activity) {
        if (!isOn(activity)) {
            return
        }
        games.connect(activity, asking = false) { connected ->
            if (connected && isOn(activity)) {
                Achievement.entries.associateWith { Achievements.steps(activity, it) }.filter { (achievement, steps) -> steps > (sent[achievement] ?: 0) }.forEach { (achievement, steps) ->
                    games.give(activity, achievement, steps) { given -> if (given) sent[achievement] = steps }
                }
                Run.rankedTime(activity)?.takeIf { it != sentTime }?.let { time ->
                    games.rank(activity, time) { given -> if (given) sentTime = time }
                }
                Hard.ranked(activity)?.takeIf { it != sentClimb }?.let { climb ->
                    games.rankClimb(activity, climb) { given -> if (given) sentClimb = climb }
                }
            }
        }
    }

    /** The list of Google, for which it is turned on if it was not; null when it cannot be had. */
    fun list(activity: Activity, answer: (Intent?) -> Unit) = open(activity, answer, games::list)

    /** The best times of the run, likewise. */
    fun ranking(activity: Activity, answer: (Intent?) -> Unit) = open(activity, answer, games::ranking)

    /** The best climbs of the HARDCORE mode. */
    fun rankingOfClimbs(activity: Activity, answer: (Intent?) -> Unit) = open(activity, answer, games::rankingOfClimbs)

    private fun open(activity: Activity, answer: (Intent?) -> Unit, screen: (Activity, (Intent?) -> Unit) -> Unit) {
        val open = { connected: Boolean -> if (connected) screen(activity, answer) else answer(null) }
        if (isOn(activity)) games.connect(activity, asking = true, open) else turnOn(activity, open)
    }
}

/** Where achievements are sent to. */
interface Games {
    /** Whether this phone has it at all. */
    fun isHere(context: Context): Boolean

    /** Only [asking] may show something to the player. */
    fun connect(activity: Activity, asking: Boolean, answer: (Boolean) -> Unit)

    fun give(activity: Activity, achievement: Achievement, steps: Int, answer: (Boolean) -> Unit)

    fun list(activity: Activity, answer: (Intent?) -> Unit)

    /** The best time of the run, in milliseconds. */
    fun rank(activity: Activity, time: Long, answer: (Boolean) -> Unit)

    fun ranking(activity: Activity, answer: (Intent?) -> Unit)

    /** The best climb of the HARDCORE mode, in one number, and where those of others are: nothing, where there is no such ranking. */
    fun rankClimb(activity: Activity, climb: Long, answer: (Boolean) -> Unit) = answer(false)

    fun rankingOfClimbs(activity: Activity, answer: (Intent?) -> Unit) = answer(null)
}
