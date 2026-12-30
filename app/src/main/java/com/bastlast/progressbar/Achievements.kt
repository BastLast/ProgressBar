package com.bastlast.progressbar

import android.content.Context
import androidx.core.content.edit
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.birth
import com.bastlast.progressbar.levels.isPlayableOn

/** What the game rewards. More than one step makes a progressive achievement; both are as in store/succes. */
enum class Achievement(val steps: Int = 1) {
    FIRST_DROP,
    HANDFUL(5),
    RISING(10),
    NUDGE,
    OUTFITS(3),
    QUARTER(25),
    HALF(50),
    BRIM,
    NO_NET,
    HIGH_WIRE,
    QUICK,
    STUBBORN,
    REMATCH,
    MISTAKES(100),
    FOR_FUN(10),
    COOL_HEAD,
    STEADY_HAND,
    PURR,
    GOOD_COMPANY
}

/** Counts on the phone what the player achieves. What becomes of it is up to the [Shop]. */
object Achievements {
    private const val FILE = "achievements"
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
}
