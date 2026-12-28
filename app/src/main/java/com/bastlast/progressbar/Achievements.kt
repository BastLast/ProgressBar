package com.bastlast.progressbar

import android.app.Activity
import android.content.Context
import android.content.Intent
import androidx.annotation.StringRes
import androidx.annotation.VisibleForTesting
import androidx.core.content.edit
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.birth
import com.bastlast.progressbar.levels.isPlayableOn

/** What the game rewards. More than one step makes a progressive achievement; both are as in store/succes. */
enum class Achievement(@param:StringRes val id: Int, val steps: Int = 1) {
    FIRST_DROP(R.string.achievement_first_drop),
    HANDFUL(R.string.achievement_a_handful, 5),
    RISING(R.string.achievement_on_the_rise, 10),
    NUDGE(R.string.achievement_a_little_nudge),
    OUTFITS(R.string.achievement_change_of_outfit, 3),
    QUARTER(R.string.achievement_a_quarter_full, 25),
    HALF(R.string.achievement_half_full, 50),
    BRIM(R.string.achievement_full_to_the_brim),
    NO_NET(R.string.achievement_no_safety_net),
    HIGH_WIRE(R.string.achievement_high_wire),
    QUICK(R.string.achievement_against_the_clock),
    STUBBORN(R.string.achievement_stubborn),
    REMATCH(R.string.achievement_rematch),
    MISTAKES(R.string.achievement_practice_makes_perfect, 100),
    FOR_FUN(R.string.achievement_just_for_fun, 10),
    COOL_HEAD(R.string.achievement_cool_head),
    STEADY_HAND(R.string.achievement_steady_hand),
    PURR(R.string.achievement_purr),
    GOOD_COMPANY(R.string.achievement_in_good_company)
}

/**
 * Counts on the phone what the player achieves, whether or not Google Play Games is on. It is off until chosen,
 * in the settings or by opening the list, and nothing of Google starts before; once on, all that is due is sent, however old.
 */
object Achievements {
    private const val FILE = "achievements"
    private const val ON = "on"
    private const val OFFERED = "offered"
    private const val EARNED = "earned"
    private const val LOOKS = "looks"
    private const val MISTAKES = "mistakes"
    private const val REPLAYED = "replayed"
    private const val OPENED = "opened"
    private const val LEFT = "left"
    private const val WITHOUT_HINT = "withoutHint"
    private const val LAST_WINS = "lastWins"

    private const val QUICK_LEVELS = 10
    private const val QUICK_MS = 10 * 60_000L
    private const val STUBBORN_SECONDS = 10 * 60
    private const val NO_NET_LEVELS = 10
    private const val HIGH_WIRE_LEVELS = 25

    /** Won by leaving them: coming back to them is no rematch. */
    private val WON_BY_LEAVING = setOf(29, 83)

    @VisibleForTesting
    internal var games: Games = GooglePlayGames

    /** What Google has already been told since the game was started. */
    private val sent = mutableMapOf<Achievement, Int>()
    private var sentTime: Long? = null

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    private fun Context.all(key: String): Set<String> = kept(this).getStringSet(key, null).orEmpty()

    private fun Context.keep(key: String, values: Set<String>) = kept(this).edit { putStringSet(key, values) }

    fun earn(context: Context, achievement: Achievement) = context.keep(EARNED, context.all(EARNED) + achievement.name)

    /** A level opened again without having been won since the last time had been left. */
    fun open(context: Context, birth: Int) {
        val level = birth.toString()
        if (level in context.all(OPENED)) {
            context.keep(LEFT, context.all(LEFT) + level)
        }
        context.keep(OPENED, context.all(OPENED) + level)
    }

    fun readHint(context: Context) {
        earn(context, Achievement.NUDGE)
        context.keep(WITHOUT_HINT, emptySet())
    }

    /** The bar emptied or shaken, once for each mistake. */
    fun mistake(context: Context) = kept(context).edit { putInt(MISTAKES, kept(context).getInt(MISTAKES, 0) + 1) }

    /** To be told before the win is saved, which is how a level won again is known. */
    fun win(context: Context, birth: Int, look: Look, hinted: Boolean, seconds: Int, now: Long = System.currentTimeMillis()) {
        val level = birth.toString()
        val won = Progress.won(context)
        if (birth in won) {
            context.keep(REPLAYED, context.all(REPLAYED) + level)
        }
        if (isFull(context, won + birth)) {
            earn(context, Achievement.BRIM)
        }
        context.keep(LOOKS, context.all(LOOKS) + look.name)

        val withoutHint = if (hinted) emptySet() else context.all(WITHOUT_HINT) + level
        context.keep(WITHOUT_HINT, withoutHint)
        if (withoutHint.size >= NO_NET_LEVELS) earn(context, Achievement.NO_NET)
        if (withoutHint.size >= HIGH_WIRE_LEVELS) earn(context, Achievement.HIGH_WIRE)

        val lastWins = lastWins(context).filterValues { now - it in 0..QUICK_MS } + (birth to now)
        context.keep(LAST_WINS, lastWins.map { "${it.key}:${it.value}" }.toSet())
        if (lastWins.size >= QUICK_LEVELS) earn(context, Achievement.QUICK)

        if (seconds >= STUBBORN_SECONDS) earn(context, Achievement.STUBBORN)
        if (level in context.all(LEFT) && birth !in WON_BY_LEAVING) earn(context, Achievement.REMATCH)
        context.keep(OPENED, context.all(OPENED) - level)
        context.keep(LEFT, context.all(LEFT) - level)
    }

    /** When each of the last levels won was. */
    private fun lastWins(context: Context): Map<Int, Long> = context.all(LAST_WINS).associate { entry ->
        entry.split(':').let { (birth, time) -> birth.toInt() to time.toLong() }
    }

    private fun isFull(context: Context, won: Set<Int>) = LEVELS.all { it.birth in won || !it.isPlayableOn(context) }

    /** How many steps of an achievement are done. */
    fun steps(context: Context, achievement: Achievement): Int = when (achievement) {
        Achievement.FIRST_DROP, Achievement.HANDFUL, Achievement.RISING, Achievement.QUARTER, Achievement.HALF -> Progress.won(context).size
        Achievement.OUTFITS -> context.all(LOOKS).size
        Achievement.MISTAKES -> kept(context).getInt(MISTAKES, 0)
        Achievement.FOR_FUN -> context.all(REPLAYED).size
        Achievement.GOOD_COMPANY -> if (Tokens.isCodeUsed(context)) 1 else 0
        // Once earned, it stays so whatever levels come later
        Achievement.BRIM -> if (achievement.name in context.all(EARNED) || isFull(context, Progress.won(context))) 1 else 0
        else -> if (achievement.name in context.all(EARNED)) 1 else 0
    }.coerceAtMost(achievement.steps)

    fun countEarned(context: Context): Int = Achievement.entries.count { steps(context, it) == it.steps }

    fun canBeOn(context: Context): Boolean = games.isHere(context)

    /** Whether to tell, once, a player who has just earned something that it can be kept. Not one who already chose. */
    fun mustOffer(context: Context): Boolean =
        canBeOn(context) && !kept(context).contains(ON) && !kept(context).getBoolean(OFFERED, false) && countEarned(context) > 0

    fun offered(context: Context) = kept(context).edit { putBoolean(OFFERED, true) }

    fun isOn(context: Context): Boolean = kept(context).getBoolean(ON, false)

    /** Asks Google, then the player if need be; without a yes from both, it stays off. */
    fun turnOn(activity: Activity, answer: (Boolean) -> Unit) = games.connect(activity, asking = true) { connected ->
        if (connected) {
            kept(activity).edit { putBoolean(ON, true) }
            sent.clear()
            sentTime = null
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
                Achievement.entries.associateWith { steps(activity, it) }.filter { (achievement, steps) -> steps > (sent[achievement] ?: 0) }.forEach { (achievement, steps) ->
                    games.give(activity, achievement, steps) { given -> if (given) sent[achievement] = steps }
                }
                Run.rankedTime(activity)?.takeIf { it != sentTime }?.let { time ->
                    games.rank(activity, time) { given -> if (given) sentTime = time }
                }
            }
        }
    }

    /** The list of Google, for which it is turned on if it was not; null when it cannot be had. */
    fun list(activity: Activity, answer: (Intent?) -> Unit) = open(activity, answer, games::list)

    /** The best times of the run, likewise. */
    fun ranking(activity: Activity, answer: (Intent?) -> Unit) = open(activity, answer, games::ranking)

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
}
