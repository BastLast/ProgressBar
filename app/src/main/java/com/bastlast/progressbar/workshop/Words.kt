package com.bastlast.progressbar.workshop

/**
 * The only words a level can be written with. Whoever receives it reads them in their own language, and nobody can
 * write an insult, an address or a name. A text is the keys of its words, with a space between them.
 */
object Words {
    const val MOST = 8
    private const val LONGEST = 120

    val GROUPS: List<Pair<String, List<String>>> = listOf(
        "doing" to "press hold release wait shake tilt turn flip knock swipe pinch pull drag lift plug hide look listen count sleep",
        "things" to "finger phone screen bar button number light sound charger table sky door cat banana nothing everything",
        "where" to "flat left right up down here elsewhere behind inside north",
        "how" to "fast slow long short big small hot cold dark bright empty full first last together alone",
        "links" to "not more less and or then before after until with without too never always now again",
        "talking" to "hello ok yes no thanks sorry bravo almost help lost patience easy hard secret trap lie truth maybe",
        "signs" to "! ? … + - % 0 1 2 3 4 5 6 7 8 9"
    ).map { (name, keys) -> name to keys.split(' ') }

    private val known = GROUPS.flatMap { it.second }.toSet()
    private val asTheyAre = GROUPS.last().second.toSet()
    private val tight = setOf("!", "?", "…", "%")

    fun split(words: String): List<String> = words.split(' ').filter(String::isNotEmpty)

    fun areKnown(words: String): Boolean = words.length <= LONGEST && words.toByteArray().size <= LONGEST && split(words).let { it.size <= MOST && it.all(known::contains) }

    /** [text] tells what is under a name in the language of the player. */
    fun one(key: String, text: (String) -> String): String = if (key in asTheyAre) key else text("word_$key")

    /** As it is read: a capital first, and figures side by side. */
    fun read(words: String, text: (String) -> String): String {
        val line = StringBuilder()
        var last = ""
        for (key in split(words).filter(known::contains)) {
            val isTight = key in asTheyAre && (last in asTheyAre || key in tight)
            if (line.isNotEmpty() && !isTight) line.append(' ')
            line.append(one(key, text))
            last = key
        }
        return line.toString().replaceFirstChar(Char::uppercaseChar)
    }
}
