package com.bastlast.progressbar

import android.content.Context
import androidx.core.content.edit
import java.io.File

/** What passing over a level is paid with. Everyone starts with one; a token spent comes back once its level is won. */
object Tokens {
    private const val FILE = "tokens"
    private const val LEFT = "left"
    private const val CODE_USED = "codeUsed"
    private const val STARTED_OVER = "startedOver"

    /** Where the save of the first 36 levels was. */
    private const val OLD_SAVE = "save"

    /** Hidden among the advice given by Crownicles; a wink more than a secret. */
    private const val CODE = "fzbyeifea"

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun left(context: Context): Int = kept(context).getInt(LEFT, 1)

    private fun add(context: Context, tokens: Int) = kept(context).edit { putInt(LEFT, left(context) + tokens) }

    fun spend(context: Context) = add(context, -1)

    /** Gives back the token a level was passed over with, once, when it is won at last. Whether there was one. */
    fun giveBack(context: Context, birth: Int): Boolean {
        if (Progress.skipped(context)[birth] != Payment.TOKEN) {
            return false
        }
        Progress.skip(context, birth, Payment.GIVEN_BACK)
        add(context, 1)
        return true
    }

    fun isCodeUsed(context: Context): Boolean = kept(context).getBoolean(CODE_USED, false)

    enum class Answer { WRONG, ALREADY_USED, GOOD }

    fun enter(context: Context, code: String): Answer = when {
        code.filterNot(Char::isWhitespace).lowercase() != CODE -> Answer.WRONG
        isCodeUsed(context) -> Answer.ALREADY_USED
        else -> {
            kept(context).edit { putBoolean(CODE_USED, true) }
            add(context, 1)
            Answer.GOOD
        }
    }

    /** Whether this player had won levels before they were all shuffled, and has not been told yet. */
    fun mustStartOver(context: Context): Boolean =
        File(context.filesDir, OLD_SAVE).let { it.exists() && (it.readText().trim().toIntOrNull() ?: 1) > 1 }

    /** One more token to be forgiven for it; only one, even if Android brings the old save back. */
    fun startOver(context: Context) {
        context.deleteFile(OLD_SAVE)
        if (!kept(context).getBoolean(STARTED_OVER, false)) {
            kept(context).edit { putBoolean(STARTED_OVER, true) }
            add(context, 1)
        }
    }
}
