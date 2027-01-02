package com.bastlast.progressbar.workshop

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The levels of the game made again in the workshop: what it can do on an iPhone, it has to do here. */
class RemakeTest {
    @Test fun everyLevelWasTried() = assertEquals(100, Remake.ALL.map { it.id }.toSet().size)

    @Test fun eachIsWonItsOwnWay() {
        assertEquals(emptyList<String>(), Remake.ALL.flatMap { it.problems() })
        val made = Remake.ALL.count { it.verdict != "none" }
        val same = Remake.ALL.count { it.verdict == "same" }
        println("remakes: $same the same, ${made - same} close, ${Remake.ALL.size - made} out of reach")
        assertTrue("$made", made >= 98)
        assertTrue("$same", same >= 74)
    }

    @Test fun eachComesBackTheSameFromItsFile() {
        for (remake in Remake.ALL) {
            val recipe = remake.recipe ?: continue
            assertEquals("${remake.id}", recipe, Recipe.of(Json.read(Json.write(recipe.toJson()))))
        }
    }

    /** What is written in a file is the same on both: a name that one of them lacks would be refused there. */
    @Test fun theNamesAreThoseOfTheIPhone() {
        val code = File(ROOT, "ios/ProgressBar/Workshop/Recipe.swift").readText()
        /** The names of an enumeration, written before anything else it holds. */
        fun cases(owner: String, name: String) = code.substringAfter("struct $owner: Codable, Equatable {").substringAfter("enum $name: String, Codable, CaseIterable {")
            .replace(Regex("/\\*.*?\\*/|(?<!/)//(?!/).*"), "").split("}", "///", " var ").first()
            .split(Regex("\\bcase\\b|,")).map(String::trim).filter(String::isNotEmpty)
        for ((names, all) in listOf(
            ("When" to "Kind") to When.Kind.entries, ("Step" to "Kind") to Step.Kind.entries, ("Step" to "Tune") to Step.Tune.entries, ("Thing" to "Kind") to Thing.Kind.entries,
            ("Thing" to "Roam") to Thing.Roam.entries, ("Thing" to "Loose") to Thing.Loose.entries, ("Thing" to "Tint") to Thing.Tint.entries,
            ("Thing" to "Mood") to Thing.Mood.entries
        )) assertEquals("$names", cases(names.first, names.second), all.map { it.key })
        // And what each of them says the other one lacks
        fun listed(name: String) = code.substringAfter("static let $name: Set<Kind> = [").substringBefore("]").split(',').map { it.trim().removePrefix(".") }.toSet()
        assertEquals(listed("onlyAndroid"), When.ONLY_ANDROID.map { it.key }.toSet())
        assertEquals(listed("rare"), When.RARE.map { it.key }.toSet())
        val quoted = Regex("\"([^\"]+)\"")
        assertEquals(quoted.findAll(code.substringAfter("static let signs = [").substringBefore("]")).map { it.groupValues[1] }.toList(), Thing.SIGNS)
        for ((name, all) in listOf("actors" to Thing.ACTORS, "decors" to Recipe.DECORS)) {
            assertEquals(name, quoted.findAll(code.substringAfter("static let $name = [").substringBefore("]")).map { it.groupValues[1] }.toList(), all)
        }
        val words = File(ROOT, "ios/ProgressBar/Workshop/Words.swift").readText().substringAfter("let groups").substringBefore("\n    ]")
        assertEquals(quoted.findAll(words).map { it.groupValues[1] }.toList(), Words.GROUPS.flatMap { (name, keys) -> listOf(name) + keys })
    }
}
