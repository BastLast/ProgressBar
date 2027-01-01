package com.bastlast.progressbar.workshop

import android.app.Activity
import android.content.Intent
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.core.view.descendants
import com.bastlast.progressbar.Player
import com.bastlast.progressbar.R
import java.io.File
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Before

/** Who makes levels, on a shelf of their own. */
abstract class WorkshopPlayer : Player() {
    private val file by lazy { File(context.cacheDir, "levels-test.json") }
    protected lateinit var shelf: Shelf

    @Before fun takeANewShelf() {
        listOf("achievements", "run").forEach { context.getSharedPreferences(it, 0).edit().clear().commit() }
        context.getSharedPreferences("achievements", 0).edit().putBoolean("offered", true).commit()
        file.delete()
        shelf = Shelf(file)
        Workshop.tested = shelf
        Workshop.isTried = true
        Draft.now = null
    }

    @After fun putTheShelfBack() {
        Workshop.tested = null
        Workshop.isTried = null
        Workshop.late = null
        file.delete()
    }

    /** The shelf as it is written. */
    protected fun kept() = Shelf(file)

    protected fun open(screen: Class<out Activity>) = open(Intent(context, screen))

    protected fun edit(recipe: Recipe): Pair<Activity, Draft> {
        val draft = Draft(Shelf.Item(listOf(recipe)), shelf)
        return open(Editor.of(context, draft)) to draft
    }

    protected fun <T : Activity> waitFor(screen: Class<T>): T {
        assertTrue("${screen.simpleName} and not ${shown()}", waitUntil { shown()?.javaClass == screen })
        rest(300)
        @Suppress("UNCHECKED_CAST")
        return shown() as T
    }

    private fun Activity.all() = (window.decorView as ViewGroup).descendants.toList()

    /** Seen or further down the list; the last one there is, as a screen may be drawn again meanwhile. */
    protected fun Activity.find(name: String, rank: Int = 0): View? = onScreen { all().filter { it.tag == name && it.visibility == View.VISIBLE }.getOrNull(rank) }

    protected fun Activity.key(name: String, rank: Int = 0): View {
        assertTrue("$name on $this", waitUntil(8) { find(name, rank) != null })
        return find(name, rank)!!
    }

    protected fun Activity.press(name: String, rank: Int = 0) {
        val key = key(name, rank)
        onScreen {
            assertTrue("$name can be pressed", key.isEnabled)
            key.performClick()
        }
        instrumentation.waitForIdleSync()
    }

    /** Chooses in the menu of a key, as if it were open: each name is a step further in. */
    protected fun Activity.choose(name: String, vararg path: String, rank: Int = 0) {
        val key = key(name, rank)
        onScreen {
            var choices = key.choices ?: throw AssertionError("$name has no menu")
            path.forEachIndexed { index, title ->
                val choice = choices.firstOrNull { it.title == title } ?: throw AssertionError("$title is not in ${choices.map { it.title }}")
                if (index < path.size - 1) choices = choice.inside!! else choice.act()
            }
        }
        instrumentation.waitForIdleSync()
    }

    protected fun Activity.reads(name: String, rank: Int = 0) = key(name, rank).let { onScreen { (it as TextView).text.toString() } }.replace("\uFFFC", "").trim()

    protected fun Activity.question(): String? = onScreen { findViewById<TextView>(R.id.question_text)?.text?.toString() }

    protected fun Activity.asks(text: String) = assertTrue("$text, not ${question()}", waitUntil(8) { question() == text })

    /** The middle of a thing, where the finger finds it. */
    protected fun Stage.at(x: Double, y: Double): Pair<Float, Float> = onScreen {
        val place = IntArray(2).also(::getLocationOnScreen)
        val (left, top) = toView(Spot(x, y))
        place[0] + left to place[1] + top
    }

    protected fun Stage.middle(id: Int) = onScreen { state(id)!!.let { it.x / 1000 * board.width to it.y / 1000 * board.height } }.let { (x, y) -> at(x, y) }

    protected fun drag(from: Pair<Float, Float>, to: Pair<Float, Float>, steps: Int = 20) {
        val down = SystemClock.uptimeMillis()
        send(MotionEvent.ACTION_DOWN, down, from)
        for (step in 1..steps) {
            send(MotionEvent.ACTION_MOVE, down, from.first + (to.first - from.first) * step / steps to from.second + (to.second - from.second) * step / steps)
            rest(10)
        }
        send(MotionEvent.ACTION_UP, down, to)
        instrumentation.waitForIdleSync()
    }

    protected fun words(key: String) = context.words(key)

    protected fun on(kind: When.Kind, thing: Int? = null, other: Int? = null, amount: Int = 0) = When(kind, thing, other, amount)

    protected fun rule(on: When, vararg then: Step) = Rule(on, then = then.toList())

    /** Won as soon as it opens. */
    protected fun instant(colour: Int = 1) = Recipe(colour = colour, rules = listOf(rule(on(When.Kind.START), Step(Step.Kind.WIN))))
}
