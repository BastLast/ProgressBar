package com.bastlast.progressbar

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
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
        val id = activity.getString(achievement.id)
        if (id.isEmpty()) {
            // Not created in the Play Console yet
            answer(false)
            return
        }
        val achievements = PlayGames.getAchievementsClient(activity)
        (if (achievement.steps > 1) achievements.setStepsImmediate(id, steps) else achievements.unlockImmediate(id))
            .addOnCompleteListener { answer(it.isSuccessful) }
    }

    override fun rank(activity: Activity, time: Long, answer: (Boolean) -> Unit) {
        val id = activity.getString(R.string.leaderboard_speedrun)
        if (id.isEmpty()) {
            answer(false)
            return
        }
        PlayGames.getLeaderboardsClient(activity).submitScoreImmediate(id, time).addOnCompleteListener { answer(it.isSuccessful) }
    }

    override fun ranking(activity: Activity, answer: (Intent?) -> Unit) {
        val id = activity.getString(R.string.leaderboard_speedrun)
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
