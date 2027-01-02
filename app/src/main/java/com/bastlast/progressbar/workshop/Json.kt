package com.bastlast.progressbar.workshop

/**
 * Reads and writes JSON, as strictly as the iPhone does: what a stranger sent is taken as it is written, or not at all.
 * Objects are maps, arrays are lists, whole numbers are longs and the others doubles.
 */
object Json {
    class Broken(what: String) : Exception(what)

    /** Nothing of ours goes this deep: a file made to exhaust the phone does. */
    private const val DEEPEST = 32

    fun read(text: String): Any? = Reader(text).whole()

    fun write(value: Any?): String = StringBuilder().also { write(value, it) }.toString()

    private fun write(value: Any?, to: StringBuilder) {
        when (value) {
            is Map<*, *> -> {
                to.append('{')
                value.entries.forEachIndexed { index, (key, one) ->
                    if (index > 0) to.append(',')
                    quote(key.toString(), to)
                    to.append(':')
                    write(one, to)
                }
                to.append('}')
            }
            is List<*> -> {
                to.append('[')
                value.forEachIndexed { index, one ->
                    if (index > 0) to.append(',')
                    write(one, to)
                }
                to.append(']')
            }
            is String -> quote(value, to)
            // A whole number of seconds is written as the iPhone does
            is Double -> if (value == Math.rint(value) && Math.abs(value) < 1e15) to.append(value.toLong()) else to.append(value)
            else -> to.append(value)
        }
    }

    private fun quote(text: String, to: StringBuilder) {
        to.append('"')
        for (letter in text) {
            when {
                letter == '"' || letter == '\\' -> to.append('\\').append(letter)
                letter < ' ' -> to.append("\\u").append(letter.code.toString(16).padStart(4, '0'))
                else -> to.append(letter)
            }
        }
        to.append('"')
    }

    private class Reader(private val text: String) {
        private var at = 0

        fun whole(): Any? = value(0).also {
            skipBlanks()
            if (at < text.length) fail()
        }

        private fun fail(): Nothing = throw Broken("at $at")

        private fun skipBlanks() {
            while (at < text.length && text[at] in " \t\r\n") at++
        }

        private fun next(): Char = if (at < text.length) text[at] else fail()

        private fun eat(letter: Char): Boolean {
            skipBlanks()
            if (at < text.length && text[at] == letter) {
                at++
                return true
            }
            return false
        }

        private fun need(letter: Char) {
            if (!eat(letter)) fail()
        }

        private fun word(word: String, value: Any?): Any? = if (text.startsWith(word, at)) value.also { at += word.length } else fail()

        private fun value(depth: Int): Any? {
            if (depth > DEEPEST) fail()
            skipBlanks()
            return when (next()) {
                '{' -> things(depth)
                '[' -> list(depth)
                '"' -> string()
                't' -> word("true", true)
                'f' -> word("false", false)
                'n' -> word("null", null)
                else -> number()
            }
        }

        private fun things(depth: Int): Map<String, Any?> {
            val all = LinkedHashMap<String, Any?>()
            need('{')
            if (eat('}')) return all
            do {
                skipBlanks()
                if (next() != '"') fail()
                val key = string()
                need(':')
                all[key] = value(depth + 1)
            } while (eat(','))
            need('}')
            return all
        }

        private fun list(depth: Int): List<Any?> {
            val all = mutableListOf<Any?>()
            need('[')
            if (eat(']')) return all
            do all += value(depth + 1) while (eat(','))
            need(']')
            return all
        }

        private fun string(): String {
            at++
            val read = StringBuilder()
            while (true) {
                val letter = next()
                at++
                when {
                    letter == '"' -> return read.toString()
                    letter < ' ' -> fail()
                    letter == '\\' -> read.append(escaped())
                    else -> read.append(letter)
                }
            }
        }

        private fun escaped(): Char {
            val letter = next()
            at++
            return when (letter) {
                '"', '\\', '/' -> letter
                'n' -> '\n'
                't' -> '\t'
                'r' -> '\r'
                'b' -> '\b'
                'f' -> '\u000C'
                'u' -> {
                    val code = text.substring(at, minOf(at + 4, text.length)).takeIf { it.length == 4 && it.all { one -> one in "0123456789abcdefABCDEF" } } ?: fail()
                    at += 4
                    code.toInt(16).toChar()
                }
                else -> fail()
            }
        }

        private fun number(): Any {
            val found = NUMBER.find(text, at)?.takeIf { it.range.first == at }?.value ?: fail()
            at += found.length
            return found.toLongOrNull() ?: found.toDouble().takeIf { it.isFinite() } ?: fail()
        }
    }

    private val NUMBER = Regex("-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?")
}

/**
 * What an object of ours says under each name; what is missing is as it is by default, what is of another sort is refused,
 * and so is what a later version says under a name that is not among the [known] ones, where those are given.
 */
internal class Fields(value: Any?, vararg known: String) {
    private val all = value as? Map<*, *> ?: throw Json.Broken("no object")

    init {
        if (known.isNotEmpty()) all.forEach { (name, one) -> if (name !in known && !isBlank(one)) throw Json.Broken("unknown $name") }
    }

    private fun isBlank(one: Any?) = one == null || one == false || one == "" || one is Number && one.toDouble() == 0.0 || one is List<*> && one.isEmpty()

    private fun wrong(name: String): Nothing = throw Json.Broken(name)

    operator fun get(name: String): Any? = all[name]

    fun intOrNull(name: String): Int? = when (val one = all[name]) {
        null -> null
        is Long -> one.takeIf { it in Int.MIN_VALUE..Int.MAX_VALUE }?.toInt() ?: wrong(name)
        is Double -> one.toInt().takeIf { it.toDouble() == one } ?: wrong(name)
        else -> wrong(name)
    }

    fun int(name: String, usual: Int): Int = intOrNull(name) ?: usual

    fun int(name: String): Int = intOrNull(name) ?: wrong(name)

    fun double(name: String, usual: Double): Double = when (val one = all[name]) {
        null -> usual
        is Number -> one.toDouble()
        else -> wrong(name)
    }

    fun flag(name: String): Boolean = when (val one = all[name]) {
        null -> false
        is Boolean -> one
        else -> wrong(name)
    }

    fun stringOrNull(name: String): String? = when (val one = all[name]) {
        null -> null
        is String -> one
        else -> wrong(name)
    }

    fun string(name: String, usual: String = ""): String = stringOrNull(name) ?: usual

    fun <T> listOrNull(name: String, read: (Any?) -> T): List<T>? = when (val one = all[name]) {
        null -> null
        is List<*> -> one.map(read)
        else -> wrong(name)
    }

    fun <T> list(name: String, read: (Any?) -> T): List<T> = listOrNull(name, read) ?: emptyList()

    fun <T : Named> oneOf(name: String, all: List<T>): T? = stringOrNull(name)?.let { key -> all.firstOrNull { it.key == key } ?: wrong(name) }
}

/** What is written by its name, which is for ever: SWIPE_LEFT is swipeLeft. */
interface Named {
    val name: String
    val key: String get() = keyOf(name)
}

internal fun keyOf(name: String): String = name.lowercase().split('_').let { parts -> parts.first() + parts.drop(1).joinToString("") { it.replaceFirstChar(Char::uppercaseChar) } }
