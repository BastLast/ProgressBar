package com.bastlast.progressbar

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.annotation.StringRes
import com.google.android.gms.games.PlayGames
import com.google.android.gms.games.PlayGamesSdk

/**
 * The only door to the library of Google. It would start with the game if the manifest did not forbid it: here it
 * starts at the first connection, which only a player who turned it on ever makes.
 */
object GooglePlayGames : Games {
    private const val PLAY_SERVICES = "com.google.android.gms"

    override fun isHere(context: Context): Boolean = try {
        context.packageManager.getApplicationInfo(PLAY_SERVICES, 0).enabled
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }

    override fun connect(activity: Activity, asking: Boolean, answer: (Boolean) -> Unit) {
        if (!isHere(activity)) {
            answer(false)
            return
        }
        PlayGamesSdk.initialize(activity)
        val door = PlayGames.getGamesSignInClient(activity)
        (if (asking) door.signIn() else door.isAuthenticated).addOnCompleteListener {
            answer(it.isSuccessful && it.result.isAuthenticated && !activity.isDestroyed)
        }
    }

    override fun give(activity: Activity, achievement: Achievement, steps: Int, answer: (Boolean) -> Unit) {
        val id = activity.getString(id(achievement))
        if (id.isEmpty()) {
            // Not created in the Play Console yet
            answer(false)
            return
        }
        val achievements = PlayGames.getAchievementsClient(activity)
        (if (achievement.steps > 1) achievements.setStepsImmediate(id, steps) else achievements.unlockImmediate(id))
            .addOnCompleteListener { answer(it.isSuccessful) }
    }

    /** What the Play Console calls it. */
    @StringRes
    internal fun id(achievement: Achievement): Int = when (achievement) {
        Achievement.FIRST_DROP -> R.string.achievement_first_drop
        Achievement.HANDFUL -> R.string.achievement_a_handful
        Achievement.RISING -> R.string.achievement_on_the_rise
        Achievement.NUDGE -> R.string.achievement_a_little_nudge
        Achievement.OUTFITS -> R.string.achievement_change_of_outfit
        Achievement.QUARTER -> R.string.achievement_a_quarter_full
        Achievement.HALF -> R.string.achievement_half_full
        Achievement.BRIM -> R.string.achievement_full_to_the_brim
        Achievement.NO_NET -> R.string.achievement_no_safety_net
        Achievement.HIGH_WIRE -> R.string.achievement_high_wire
        Achievement.QUICK -> R.string.achievement_against_the_clock
        Achievement.STUBBORN -> R.string.achievement_stubborn
        Achievement.REMATCH -> R.string.achievement_rematch
        Achievement.MISTAKES -> R.string.achievement_practice_makes_perfect
        Achievement.FOR_FUN -> R.string.achievement_just_for_fun
        Achievement.HOME_MADE -> R.string.achievement_home_made
        Achievement.FOREMAN -> R.string.achievement_foreman
        Achievement.NO_BAR -> R.string.achievement_not_a_bar_in_sight
        Achievement.SCIENTIST -> R.string.achievement_mad_scientist
        Achievement.OWN_TRAP -> R.string.achievement_own_trap
        Achievement.CHAIN_REACTION -> R.string.achievement_chain_reaction
        Achievement.YOUR_TURN -> R.string.achievement_your_turn
        Achievement.ONE_AFTER_ANOTHER -> R.string.achievement_one_after_another
        Achievement.MAIL -> R.string.achievement_you_have_mail
        Achievement.PARCEL -> R.string.achievement_special_delivery
        Achievement.AUDIENCE -> R.string.achievement_good_audience
        Achievement.OUCH -> R.string.achievement_ouch
        Achievement.WARMING_UP -> R.string.achievement_warming_up
        Achievement.WHITE_HOT -> R.string.achievement_white_hot
        Achievement.UNBREAKABLE -> R.string.achievement_unbreakable
        Achievement.NOT_A_SCRATCH -> R.string.achievement_not_a_scratch
        Achievement.TENTH_ROUND -> R.string.achievement_tenth_round
        Achievement.MASTERSTROKE -> R.string.achievement_masterstroke
        Achievement.CLOSE_CALL -> R.string.achievement_close_call
        Achievement.COOL_HEAD -> R.string.achievement_cool_head
        Achievement.STEADY_HAND -> R.string.achievement_steady_hand
        Achievement.PURR -> R.string.achievement_purr
        Achievement.GOOD_COMPANY -> R.string.achievement_in_good_company
    }

    override fun rank(activity: Activity, time: Long, answer: (Boolean) -> Unit) = submit(activity, activity.getString(R.string.leaderboard_speedrun), time, answer)

    override fun rankClimb(activity: Activity, climb: Long, answer: (Boolean) -> Unit) = submit(activity, Hardcore.RANKING, climb, answer)

    private fun submit(activity: Activity, id: String, time: Long, answer: (Boolean) -> Unit) {
        if (id.isEmpty()) {
            answer(false)
            return
        }
        PlayGames.getLeaderboardsClient(activity).submitScoreImmediate(id, time).addOnCompleteListener { answer(it.isSuccessful) }
    }

    override fun ranking(activity: Activity, answer: (Intent?) -> Unit) = show(activity, activity.getString(R.string.leaderboard_speedrun), answer)

    override fun rankingOfClimbs(activity: Activity, answer: (Intent?) -> Unit) = show(activity, Hardcore.RANKING, answer)

    private fun show(activity: Activity, id: String, answer: (Intent?) -> Unit) {
        if (id.isEmpty()) {
            answer(null)
            return
        }
        PlayGames.getLeaderboardsClient(activity).getLeaderboardIntent(id).addOnCompleteListener { answer(if (it.isSuccessful) it.result else null) }
    }

    override fun list(activity: Activity, answer: (Intent?) -> Unit) {
        PlayGames.getAchievementsClient(activity).achievementsIntent.addOnCompleteListener { answer(if (it.isSuccessful) it.result else null) }
    }
}
