package com.bastlast.progressbar.workshop

import android.content.Context
import com.bastlast.progressbar.R

/** The texts of the workshop, by their names: those of the iPhone, which scripts/workshop-texts.py brings here. */
object Texts {
    private var language: String? = null
    private var all: Map<String, String> = emptyMap()

    private fun all(context: Context): Map<String, String> {
        val now = context.resources.configuration.locales.toLanguageTags()
        if (now != language) {
            all = context.resources.openRawResource(R.raw.workshop).bufferedReader().useLines { lines ->
                lines.associate { line -> line.substringBefore('=') to line.substringAfter('=').replace("\\n", "\n").replace("\\\\", "\\") }
            }
            language = now
        }
        return all
    }

    fun find(context: Context, key: String): String? = all(context)[key]
}

/** What is under a name in the language of the player; the name itself if there is nothing, which no player should see. */
fun Context.words(key: String): String = Texts.find(this, key) ?: key

fun Context.words(key: String, vararg values: Any): String = words(key).format(*values)

/** Words of a level, as they are read. */
fun Context.read(words: String): String = Words.read(words, ::words)

// A whole phrase where nothing else says what it is about: in a menu

fun Context.pick(kind: When.Kind): String = Texts.find(this, "w_pick_${kind.key}") ?: words("w_when_${kind.key}")

fun Context.pick(kind: Step.Kind): String = Texts.find(this, "w_pick_do_${kind.key}") ?: words("w_do_${kind.key}")
