package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Level
import com.bastlast.progressbar.levels.birth
import com.bastlast.progressbar.levels.isPlayableOn
import java.io.File
import java.io.IOException

/** The levels won and those passed over, by the number they were born with: their order may change. */
object Progress {
    private const val WON = "done"
    private const val SKIPPED = "skipped"

    fun won(context: Context): Set<Int> = read(context, WON).mapNotNull(String::toIntOrNull).toSet()

    fun win(context: Context, birth: Int) = write(context, WON, won(context) + birth)

    /** How each level passed over was paid for. */
    fun skipped(context: Context): Map<Int, Payment> = read(context, SKIPPED).mapNotNull { entry ->
        val (birth, payment) = entry.split(':').takeIf { it.size == 2 } ?: return@mapNotNull null
        (birth.toIntOrNull() ?: return@mapNotNull null) to (Payment.entries.firstOrNull { it.name == payment } ?: Payment.FREE)
    }.toMap()

    fun skip(context: Context, birth: Int, payment: Payment) =
        write(context, SKIPPED, (skipped(context) + (birth to payment)).map { "${it.key}:${it.value}" })

    /** The first level neither won nor passed over, or null once the game is over. */
    fun current(context: Context): Class<out Level>? {
        val behind = won(context) + skipped(context).keys
        return LEVELS.firstOrNull { it.birth !in behind && it.isPlayableOn(context) }
    }

    fun isOpen(context: Context, level: Class<out Level>): Boolean =
        level.isPlayableOn(context) && (level.birth in won(context) || level.birth in skipped(context) || level == current(context))

    /** Where a player who comes back goes on. */
    fun resume(context: Context): Intent = Intent(context, current(context) ?: TheEnd::class.java)

    /**
     * The screen that follows a level. After one just won, that is where the player was: levels slipped in between two
     * versions must not make anyone go through all the later ones again. After one played again, the next in order.
     */
    fun after(context: Context, level: Class<out Level>, isNew: Boolean): Intent {
        val next = LEVELS.drop(LEVELS.indexOf(level) + 1).firstOrNull { it.isPlayableOn(context) && isOpen(context, it) }
        return Intent(context, next.takeUnless { isNew } ?: current(context) ?: TheEnd::class.java)
    }

    private fun read(context: Context, file: String): List<String> = try {
        context.openFileInput(file).bufferedReader().use { it.readText() }.split(',').map(String::trim).filter(String::isNotEmpty)
    } catch (_: IOException) {
        emptyList()
    }

    /** Written aside then renamed, so that a phone dying halfway never leaves half a save. */
    private fun write(context: Context, file: String, values: Collection<Any>) {
        val aside = File(context.filesDir, "$file.new")
        aside.writeText(values.joinToString(","))
        aside.renameTo(File(context.filesDir, file))
    }
}

/** What passing over a level cost: a token, lent until the level is won, or nothing. */
enum class Payment { TOKEN, FREE, GIVEN_BACK }
