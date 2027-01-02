package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.SystemClock
import androidx.annotation.VisibleForTesting
import androidx.core.content.edit
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn

/** How a level is played. It is told to each one by what opens it, and is no setting of the game. */
enum class Mode {
    /** The game itself, and its run. */
    BASE,

    /** HARDCORE, and every fall counts. */
    CLIMB,

    /** HARDCORE, a level already behind, for nothing. */
    PRACTICE;

    val isHard get() = this != BASE

    /** Opens a screen in this mode. */
    fun open(context: Context, screen: Class<*>?): Intent = Intent(context, screen).putExtra(KEY, name)

    companion object {
        private const val KEY = "mode"

        fun of(intent: Intent?): Mode = intent?.getStringExtra(KEY)?.let { name -> entries.firstOrNull { it.name == name } } ?: BASE
    }
}

/**
 * The climb of the HARDCORE mode: every level in a row, each in its hard version, for the fewest falls. All is written
 * down as it goes, apart from the game: nothing done here changes anything there.
 */
object Hard {
    /** What is kept for this mode is in files that start so. */
    const val FILE = "hard"
    private const val NEXT = "next"
    private const val FALLS = "falls"
    private const val PASSED = "passed"
    private const val ELAPSED = "elapsed"
    private const val ATTEMPT = "attempt"
    private const val LEFT = "left"
    private const val BURNT = "burnt"
    private const val LEFT_AT = "leftAt"
    private const val DONE = "done"
    private const val ON = "menu"

    /** Levels won since the last fall. */
    private const val ROW = "row"
    private const val BEST_FALLS = "bestFalls"
    private const val BEST_TIME = "bestTime"
    private const val BEST_LEVELS = "bestLevels"

    private var startedAt = 0L

    /** Whether everything is open to who tries the game; null is as Android says. */
    @VisibleForTesting
    internal var isTried: Boolean? = null

    private fun isTried(context: Context) = isTried ?: (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0)

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    private fun levels(context: Context) = LEVELS.filter { it.isPlayableOn(context) }

    /** As the run is, once the game is finished; and at once in the builds made to be tried. */
    fun isUnlocked(context: Context) = Progress.current(context) == null || isTried(context)

    /** Whether the menu is turned to this mode. */
    fun isShown(context: Context) = kept(context).getBoolean(ON, false) && isUnlocked(context)

    fun show(context: Context, isOn: Boolean) = kept(context).edit { putBoolean(ON, isOn) }

    /** Where the climb has got to, from 1. */
    fun place(context: Context): Int = (LEVELS.indexOf(next(context)) + 1).coerceAtLeast(1)

    // The climb under way

    /** The level the climb goes on with; null when none is under way. */
    fun next(context: Context): Class<out Level>? {
        val id = kept(context).getInt(NEXT, 0)
        return levels(context).firstOrNull { it.id == id }
    }

    /** How many times one fell on each level of this climb, by their ids. */
    fun falls(context: Context): Map<Int, Int> = kept(context).getString(FALLS, null).orEmpty().split(',').mapNotNull { entry ->
        entry.split(':').mapNotNull(String::toIntOrNull).takeIf { it.size == 2 }?.let { (id, falls) -> id to falls }
    }.toMap()

    fun fallsOn(context: Context, id: Int) = falls(context)[id] ?: 0

    fun total(context: Context) = falls(context).values.sum()

    /** Those left to go on without them. */
    fun passed(context: Context): Set<Int> = ids(context, PASSED)

    private fun ids(context: Context, key: String) = kept(context).getStringSet(key, null).orEmpty().mapNotNull(String::toIntOrNull).toSet()

    fun start(context: Context): Intent {
        startedAt = 0
        kept(context).edit {
            putInt(NEXT, levels(context).first().id)
            listOf(FALLS, PASSED, ROW, ELAPSED, ATTEMPT, LEFT, BURNT, LEFT_AT).forEach(::remove)
        }
        return goOn(context)
    }

    /** The level to play now, or the end. Who killed the game in the middle of a try has fallen. */
    fun goOn(context: Context): Intent {
        val next = next(context) ?: return Intent(context, HardEnd::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
        if (kept(context).getInt(ATTEMPT, 0) == next.id) fall(context, next.id)
        return Mode.CLIMB.open(context, next)
    }

    fun startClock() {
        startedAt = SystemClock.elapsedRealtime()
    }

    fun stopClock(context: Context) {
        val elapsed = elapsed(context)
        startedAt = 0
        kept(context).edit { putLong(ELAPSED, elapsed) }
    }

    fun elapsed(context: Context): Long =
        kept(context).getLong(ELAPSED, 0) + if (startedAt > 0) SystemClock.elapsedRealtime() - startedAt else 0

    // A try

    /** Written down at once as soon as a level is touched, and rubbed out once it is over. */
    fun begin(context: Context, id: Int) = kept(context).edit(commit = true) { putInt(ATTEMPT, id) }

    private fun forgetAttempt(context: Context) = kept(context).edit { listOf(ATTEMPT, LEFT, BURNT, LEFT_AT).forEach(::remove) }

    fun fall(context: Context, id: Int) {
        setFalls(context, id, (fallsOn(context, id) + 1).coerceAtMost(Hardcore.CAP))
        breakRow(context)
        Achievements.earn(context, Achievement.OUCH)
        forgetAttempt(context)
    }

    private fun setFalls(context: Context, id: Int, count: Int) {
        val falls = falls(context) + (id to count)
        kept(context).edit { putString(FALLS, falls.map { "${it.key}:${it.value}" }.joinToString(",")) }
    }

    private fun breakRow(context: Context) = kept(context).edit { remove(ROW) }

    /** Won with so many milliseconds [left] to burn. */
    fun win(context: Context, id: Int, left: Long = Long.MAX_VALUE) {
        val falls = fallsOn(context, id)
        val row = if (falls == 0) kept(context).getInt(ROW, 0) + 1 else 0
        kept(context).edit { putInt(ROW, row) }
        if (row >= Hardcore.SPOTLESS) Achievements.earn(context, Achievement.NOT_A_SCRATCH)
        if (falls >= Hardcore.TENTH_ROUND) Achievements.earn(context, Achievement.TENTH_ROUND)
        if (left < Hardcore.CLOSE_MS) Achievements.earn(context, Achievement.CLOSE_CALL)
        leave(context, id)
    }

    /** What passing over this level costs in all. */
    fun cost(context: Context, id: Int, isMissing: Boolean) = maxOf(fallsOn(context, id), if (isMissing) Hardcore.MISSING else Hardcore.CAP)

    fun passOver(context: Context, id: Int, isMissing: Boolean) {
        setFalls(context, id, cost(context, id, isMissing))
        breakRow(context)
        kept(context).edit { putStringSet(PASSED, (passed(context) + id).map(Int::toString).toSet()) }
        leave(context, id)
    }

    /** The level is behind; the best climb is kept at the top. */
    private fun leave(context: Context, id: Int) {
        forgetAttempt(context)
        stopClock(context)
        val levels = levels(context)
        val next = levels.getOrNull(levels.indexOfFirst { it.id == id } + 1)
        kept(context).edit {
            putInt(NEXT, next?.id ?: 0)
            putStringSet(DONE, (ids(context, DONE) + id).map(Int::toString).toSet())
        }
        // By the places: those left to go on, or that this phone cannot play, are behind too
        val behind = if (next == null) LEVELS.size else LEVELS.indexOf(next)
        if (behind >= Hardcore.WARM) Achievements.earn(context, Achievement.WARMING_UP)
        if (behind >= Hardcore.WHITE_HOT) Achievements.earn(context, Achievement.WHITE_HOT)
        if (next != null) return
        val falls = total(context)
        Achievements.earn(context, Achievement.UNBREAKABLE)
        if (falls < Hardcore.MASTERLY) Achievements.earn(context, Achievement.MASTERSTROKE)
        val time = elapsed(context)
        isRecord = best(context).let { it == null || falls < it.first || falls == it.first && time < it.second }
        if (isRecord) {
            kept(context).edit {
                putInt(BEST_FALLS, falls)
                putLong(BEST_TIME, time)
                putInt(BEST_LEVELS, levels.size)
            }
        }
    }

    // A level one may walk away from

    /** How far the fuse had burnt when the level was left, for those where leaving is the level. */
    fun keep(context: Context, id: Int, burnt: Long, now: Long = System.currentTimeMillis()) = kept(context).edit(commit = true) {
        putInt(LEFT, id)
        putLong(BURNT, burnt)
        putLong(LEFT_AT, now)
    }

    /** The level that was left so, if any: that is where who comes back by the icon of the game wants to be. */
    fun left(context: Context): Int? = kept(context).getInt(LEFT, 0).takeIf { it > 0 && it == next(context)?.id }

    /** What is burnt now, whether or not the fuse burnt meanwhile; null when it was not left so. Once. */
    fun takeBurnt(context: Context, id: Int, whileAway: Boolean, now: Long = System.currentTimeMillis()): Long? {
        if (left(context) != id) return null
        val burnt = kept(context).getLong(BURNT, 0) + if (whileAway) (now - kept(context).getLong(LEFT_AT, now)).coerceAtLeast(0) else 0
        forgetAttempt(context)
        return burnt
    }

    // The best climb

    /** Whether the climb that has just ended is the best one. */
    var isRecord = false
        private set

    /** Its falls and its time, on as many levels as there are now. */
    fun best(context: Context): Pair<Int, Long>? = kept(context).run {
        (getInt(BEST_FALLS, 0) to getLong(BEST_TIME, 0)).takeIf { it.second > 0 && getInt(BEST_LEVELS, 0) == levels(context).size }
    }

    /** As others see it, in one number: the levels this phone cannot play cost something, for all to climb as high. */
    fun ranked(context: Context): Long? = best(context)?.takeIf { it.second >= Hardcore.SOONEST_MS }
        ?.let { (falls, time) -> Hardcore.score(falls + (LEVELS.size - levels(context).size) * Hardcore.MISSING, time) }

    /** The time without its seconds: they are not what counts here. */
    /** To the minute, which is all that counts in a climb. */
    fun write(time: Long): String = spell(time, isToTheMinute = true)

    // Practice

    /** Any level already behind; all of them in the builds made to be tried. */
    fun canPractise(context: Context, level: Class<out Level>) = level.isPlayableOn(context) && (isTried(context) || level.id in ids(context, DONE))

    fun hasPractice(context: Context) = LEVELS.any { canPractise(context, it) }
}
