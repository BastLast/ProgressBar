package com.bastlast.progressbar

import android.content.Context
import androidx.core.content.edit
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import com.bastlast.progressbar.workshop.Samples
import com.bastlast.progressbar.workshop.Shelf
import com.bastlast.progressbar.workshop.Templates
import com.bastlast.progressbar.workshop.Thing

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

    // Those of the workshop: made, chained, shared, received
    HOME_MADE,
    FOREMAN(5),
    NO_BAR,
    SCIENTIST,
    OWN_TRAP,
    CHAIN_REACTION,
    YOUR_TURN,
    ONE_AFTER_ANOTHER,
    MAIL,
    PARCEL,
    AUDIENCE(10),

    // Those of the HARDCORE mode, told of by Hard
    OUCH,
    WARMING_UP,
    WHITE_HOT,
    UNBREAKABLE,
    NOT_A_SCRATCH,
    TENTH_ROUND,
    MASTERSTROKE,
    CLOSE_CALL,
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
    private const val MADE = "made"
    private const val TRAPS = "traps"
    private const val RECEIVED = "received"

    private const val QUICK_LEVELS = 10
    private const val QUICK_MS = 10 * 60_000L
    private const val STUBBORN_SECONDS = 10 * 60
    private const val NO_NET_LEVELS = 10
    private const val HIGH_WIRE_LEVELS = 25
    private const val SCIENTIST_SENSORS = 3
    private const val TRAPS_NEEDED = 10
    private const val LONG_CHAIN = 3

    /** Out of reach without codes, and then not told of. */
    private val OF_CODES = setOf(Achievement.YOUR_TURN, Achievement.ONE_AFTER_ANOTHER, Achievement.MAIL, Achievement.PARCEL, Achievement.AUDIENCE)

    /** Won by leaving them: coming back to them is no rematch. */
    private val WON_BY_LEAVING = setOf(29, 83)

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    private fun Context.all(key: String): Set<String> = kept(this).getStringSet(key, null).orEmpty()

    private fun Context.keep(key: String, values: Set<String>) = kept(this).edit { putStringSet(key, values) }

    fun earn(context: Context, achievement: Achievement) = context.keep(EARNED, context.all(EARNED) + achievement.name)

    /** A level opened again without having been won since the last time had been left. */
    fun open(context: Context, id: Int) {
        val level = id.toString()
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
    fun win(context: Context, id: Int, look: Look, hinted: Boolean, seconds: Int, now: Long = System.currentTimeMillis()) {
        val level = id.toString()
        val won = Progress.won(context)
        if (id in won) {
            context.keep(REPLAYED, context.all(REPLAYED) + level)
        }
        if (isFull(context, won + id)) {
            earn(context, Achievement.BRIM)
        }
        context.keep(LOOKS, context.all(LOOKS) + look.name)

        val withoutHint = if (hinted) emptySet() else context.all(WITHOUT_HINT) + level
        context.keep(WITHOUT_HINT, withoutHint)
        if (withoutHint.size >= NO_NET_LEVELS) earn(context, Achievement.NO_NET)
        if (withoutHint.size >= HIGH_WIRE_LEVELS) earn(context, Achievement.HIGH_WIRE)

        val lastWins = lastWins(context).filterValues { now - it in 0..QUICK_MS } + (id to now)
        context.keep(LAST_WINS, lastWins.map { "${it.key}:${it.value}" }.toSet())
        if (lastWins.size >= QUICK_LEVELS) earn(context, Achievement.QUICK)

        if (seconds >= STUBBORN_SECONDS) earn(context, Achievement.STUBBORN)
        if (level in context.all(LEFT) && id !in WON_BY_LEAVING) earn(context, Achievement.REMATCH)
        context.keep(OPENED, context.all(OPENED) - level)
        context.keep(LEFT, context.all(LEFT) - level)
    }

    // What happens in the workshop

    /** One's own level is won. One of the templates, untouched, is not one's own yet. */
    fun wonOwn(context: Context, item: Shelf.Item) {
        val recipe = item.recipes.singleOrNull()
        if (item.isReceived || item.isChain || recipe == null || (Templates.ALL.map { it.second } + Samples.ALL).any { it.things == recipe.things && it.rules == recipe.rules }) {
            return
        }
        earn(context, Achievement.HOME_MADE)
        context.keep(MADE, context.all(MADE) + item.id)
        if (recipe.things.none { it.kind == Thing.Kind.BAR }) earn(context, Achievement.NO_BAR)
        if (recipe.sensors.size >= SCIENTIST_SENSORS) earn(context, Achievement.SCIENTIST)
    }

    /** Tried one's own level without winning it. */
    fun lostOwn(context: Context) {
        val traps = kept(context).getInt(TRAPS, 0) + 1
        kept(context).edit { putInt(TRAPS, traps) }
        if (traps >= TRAPS_NEEDED) earn(context, Achievement.OWN_TRAP)
    }

    /** A level that came by a code is won, alone or in its chain. */
    fun wonReceived(context: Context, code: String, rank: Int) = context.keep(RECEIVED, context.all(RECEIVED) + "$code $rank")

    fun finishedChain(context: Context, count: Int) {
        if (count >= LONG_CHAIN) earn(context, Achievement.CHAIN_REACTION)
    }

    fun shared(context: Context, item: Shelf.Item) = earn(context, if (item.isChain) Achievement.ONE_AFTER_ANOTHER else Achievement.YOUR_TURN)

    fun received(context: Context, item: Shelf.Item) = earn(context, if (item.isChain) Achievement.PARCEL else Achievement.MAIL)

    /** When each of the last levels won was. */
    private fun lastWins(context: Context): Map<Int, Long> = context.all(LAST_WINS).associate { entry ->
        entry.split(':').let { (id, time) -> id.toInt() to time.toLong() }
    }

    private fun isFull(context: Context, won: Set<Int>) = LEVELS.all { it.id in won || !it.isPlayableOn(context) }

    /** How many steps of an achievement are done. */
    fun steps(context: Context, achievement: Achievement): Int = when (achievement) {
        Achievement.FIRST_DROP, Achievement.HANDFUL, Achievement.RISING, Achievement.QUARTER, Achievement.HALF -> Progress.won(context).size
        Achievement.OUTFITS -> context.all(LOOKS).size
        Achievement.MISTAKES -> kept(context).getInt(MISTAKES, 0)
        Achievement.FOR_FUN -> context.all(REPLAYED).size
        Achievement.FOREMAN -> context.all(MADE).size
        Achievement.AUDIENCE -> context.all(RECEIVED).size
        Achievement.GOOD_COMPANY -> if (Tokens.isCodeUsed(context)) 1 else 0
        // Once earned, it stays so whatever levels come later
        Achievement.BRIM -> if (achievement.name in context.all(EARNED) || isFull(context, Progress.won(context))) 1 else 0
        else -> if (achievement.name in context.all(EARNED)) 1 else 0
    }.coerceAtMost(achievement.steps)

    /** Those that can be earned in this game. */
    fun all(context: Context): List<Achievement> = Achievement.entries.filter { it !in OF_CODES || TheMail.isHere(context) }

    fun countEarned(context: Context): Int = all(context).count { steps(context, it) == it.steps }
}
