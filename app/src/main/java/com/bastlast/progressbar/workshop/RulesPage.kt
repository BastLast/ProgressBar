package com.bastlast.progressbar.workshop

import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.ViewCompat
import androidx.core.view.doOnLayout
import androidx.core.view.updatePadding
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.roundToInt

/** The rules of a level, each as a sentence made of menus: when this, if that, then so. */
class RulesPage : DraftPage() {
    private val scroll by lazy { ScrollView(this).apply { tag = "rules_list" } }
    private val list by lazy {
        LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            updatePadding(top = dp(2), bottom = dp(14))
        }
    }
    private lateinit var undo: Button
    private lateinit var new: Button

    /** What the cards on the screen were made from: one is only made again when something in it changes. */
    private var drawn: Recipe? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val draft = draft ?: return
        undo = chip(words("w_undo"), "undo", "undo") {
            draft.undo()
            refresh()
        }
        // Asks first when, as a sentence begins
        new = chip(words("w_new_rule"), "new_rule", "add").opens {
            whens(draft, null, onlyStates = false) { on ->
                change { it.copy(rules = it.rules + Rule(on, goesOn = on.kind == When.Kind.ALWAYS, then = listOf(draft.usualStep(on.kind)))) }
                showEnd()
            }
        }
        fun put(view: View, gravity: Int) = page.addView(view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, gravity).apply { topMargin = dp(4) })
        put(row(chip("", "back", "back", said = getString(R.string.back)) { finish() }, undo), Gravity.TOP or Gravity.START)
        put(lettering(words("w_rules"), 24f, isHeavy = true).apply {
            minHeight = dp(48)
            gravity = Gravity.CENTER
            ViewCompat.setAccessibilityHeading(this, true)
        }, Gravity.TOP or Gravity.CENTER_HORIZONTAL)
        put(chip(words("w_try"), "try", "play", isStrong = true) { tryOut(draft) }, Gravity.TOP or Gravity.END)
        scroll.addView(list, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        page.addView(scroll, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT).apply { topMargin = dp(56) })
        list.addView(new, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            topMargin = dp(4)
        })
        refresh()
        if (savedInstanceState == null && intent.getBooleanExtra(AT_END, false)) showEnd() else scroll.doOnLayout { scroll.scrollTo(0, draft.place) }
    }

    override fun onPause() {
        super.onPause()
        draft?.place = scroll.scrollY
    }

    private fun change(how: (Recipe) -> Recipe) {
        draft?.change(how)
        refresh()
    }

    /** Brought into sight, and pointed at. */
    private fun show(index: Int) = scroll.post {
        val card = list.getChildAt(index) ?: return@post
        scroll.smoothScrollTo(0, (if (card == new) list.getChildAt(index - 1) ?: card else card).let { if (index >= list.childCount - 2) list.height else it.top - dp(8) })
        card.animate().scaleX(1.02f).scaleY(1.03f).setDuration(POINT_MS).withEndAction { card.animate().scaleX(1f).scaleY(1f).duration = POINT_MS }
    }

    /** The one that was just made. */
    private fun showEnd() = show(list.childCount - 2)

    private fun refresh() {
        val draft = draft ?: return
        val recipe = draft.recipe
        val before = drawn
        undo.allow(draft.canUndo)
        new.allow(recipe.rules.size < Recipe.MOST_RULES)
        new.isSelected = recipe.rules.isEmpty()
        // The names of the things are in every sentence, and how many ways there are to win in some
        val isAlike = before != null && before.things == recipe.things && wins(before) == wins(recipe) && (before.rules.size < Recipe.MOST_RULES) == (recipe.rules.size < Recipe.MOST_RULES)
        while (list.childCount - 1 > recipe.rules.size) list.removeViewAt(list.childCount - 2)
        for ((index, rule) in recipe.rules.withIndex()) {
            val isThere = index < list.childCount - 1
            if (isThere && isAlike && before?.rules?.getOrNull(index) == rule) continue
            if (isThere) list.removeViewAt(index)
            list.addView(card(draft, index, rule), index, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { bottomMargin = dp(10) })
        }
        drawn = recipe
    }

    private fun wins(recipe: Recipe) = recipe.rules.count { rule -> rule.steps.any { it.kind == Step.Kind.WIN } }

    // A rule

    private fun often(nth: Int, isSingle: Boolean, isLucky: Boolean) = when {
        isSingle -> words("w_first_only")
        isLucky -> words("w_one_chance", nth)
        nth == 1 -> words("w_once")
        else -> words("w_one_in", nth)
    }

    private fun card(draft: Draft, index: Int, rule: Rule): View {
        val card = FrameLayout(this).apply {
            tag = "rule${index + 1}"
            background = GradientDrawable().apply {
                setStroke(dp(1), paint(R.attr.line_color))
                cornerRadius = dp(18).toFloat()
            }
        }
        fun set(how: (Rule) -> Rule) = change { it.changeRule(index, how) }
        val sentence = Sentence(this).apply {
            setPadding(dp(14), dp(5), dp(12), dp(7))
            kept = dp(108)
            indent = dp(26)
        }
        card.addView(sentence)

        // When
        val first = mutableListOf<View>()
        if (rule.on.kind != When.Kind.EVERY) first += say("w_when")
        first += chips(draft, rule.on, onlyStates = false, goesOn = rule.goesOn) { new ->
            set {
                val now = it.copy(on = new, goesOn = it.goesOn && new.kind.isState)
                if (new.kind == When.Kind.ALWAYS) now.copy(goesOn = true, wait = 0.0, nth = 1, isSingle = false, isLucky = false) else now
            }
        }
        if (rule.on.kind != When.Kind.ALWAYS && rule.on.kind != When.Kind.EVERY && rule.on.kind != When.Kind.START) {
            first += chip(if (rule.goesOn) words("w_as_long") else often(rule.nth, rule.isSingle, rule.isLucky), "often").opens { oftens(rule, ::set) }
        }
        if (rule.ifs.size < Recipe.MOST_STEPS) {
            first += chip(words("w_if"), "add_if", "add").opens {
                whens(draft, null, onlyStates = true, about = rule.on, orNot = { new -> set { it.copy(ifs = it.ifs + Condition(new, isNot = true)) } }) { new -> set { it.copy(ifs = it.ifs + Condition(new)) } }
            }
        }
        sentence.line(first)
        // If
        for ((place, condition) in rule.ifs.withIndex()) {
            fun put(new: Condition?) = set { one ->
                val ifs = one.ifs.toMutableList().apply { if (new == null) removeAt(place) else this[place] = new }
                one.copy(ifs = ifs, orElse = if (ifs.isEmpty()) emptyList() else one.orElse)
            }
            val sign = chip(words(if (condition.isNot) "w_if_not" else "w_if"), "if").opens {
                listOf(false, true).map { isNot -> Choice(words(if (isNot) "w_if_not" else "w_if"), isOn = condition.isNot == isNot) { put(condition.copy(isNot = isNot)) } }
            }
            sentence.line(listOf<View>(sign) + chips(draft, condition.on, onlyStates = true, about = rule.on) { new -> put(condition.copy(on = new)) } + cross { put(null) })
        }
        // Then, which may be later: all of it
        for ((place, step) in rule.then.withIndex()) {
            fun put(new: Step?) = set { one -> one.copy(then = one.then.toMutableList().apply { if (new == null) removeAt(place) else this[place] = new }) }
            val line = mutableListOf<View>(say(if (place == 0) "w_then" else "w_and"))
            if (!rule.goesOn) {
                val tenths = if (place == 0) (rule.wait * 10).roundToInt() else step.after
                line += chip((if (place == 0) "" else "+ ") + amount(tenths, " s", true), if (place == 0) "delay" else "pause", "clock").opens {
                    amounts(tenths, listOf(0, 2, 5, 10, 20, 30, 50), " s", isInTenths = true) { typed ->
                        val new = typed.coerceIn(0, 600)
                        if (place == 0) set { it.copy(wait = new / 10.0) } else put(step.copy(after = new))
                    }
                }
            }
            line += chips(draft, step, rule.goesOn, rule.on, if (rule.then.size > 1) { { put(null) } } else null) { put(it) }
            if (place == rule.then.size - 1) {
                if (rule.then.size < Recipe.MOST_STEPS) line += chip("", "add_step", "add", said = words("w_add")).opens { steps(draft, null, rule.on) { new -> set { it.copy(then = it.then + new) } } }
                if (rule.ifs.isNotEmpty() && rule.orElse.isEmpty()) line += addElse(draft, rule, words("w_else"), ::set)
            }
            sentence.line(line)
        }
        // Otherwise
        for ((place, step) in rule.orElse.withIndex()) {
            fun put(new: Step?) = set { one -> one.copy(orElse = one.orElse.toMutableList().apply { if (new == null) removeAt(place) else this[place] = new }) }
            val line = listOf<View>(say(if (place == 0) "w_else" else "w_and")) + chips(draft, step, rule.goesOn, rule.on, { put(null) }) { put(it) }
            sentence.line(if (place == rule.orElse.size - 1 && rule.orElse.size < Recipe.MOST_STEPS) line + addElse(draft, rule, "", ::set) else line)
        }
        notes(draft, rule).forEach { sentence.line(listOf(lettering(it, 13f).apply { setPadding(0, dp(5), 0, dp(3)) })) }

        // In the corner, where the sentence does not go
        val twin = chip("", "twin_rule", "twin", said = words("w_twin")) {
            change { it.copy(rules = it.rules.take(index + 1) + rule + it.rules.drop(index + 1)) }
            show(index + 1)
        }.allow(draft.recipe.rules.size < Recipe.MOST_RULES)
        val bin = chip("", "remove_rule", "trash", said = words("w_delete")) { leave(card, index) }
        card.addView(row(twin, bin), FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP or Gravity.END).apply {
            topMargin = dp(5)
            marginEnd = dp(8)
        })
        return card
    }

    private fun addElse(draft: Draft, rule: Rule, title: String, set: ((Rule) -> Rule) -> Unit) =
        chip(title, "add_else", "add", said = words("w_else")).opens { steps(draft, null, rule.on) { new -> set { it.copy(orElse = it.orElse + new) } } }

    /** Shrinks away, before those below come up. */
    private fun leave(card: View, index: Int) {
        if (!card.isEnabled) return
        card.isEnabled = false
        card.animate().alpha(0f).scaleX(0.94f).scaleY(0.94f).setDuration(LEAVE_MS).withEndAction { if (!isDestroyed) change { it.copy(rules = it.rules.filterIndexed { place, _ -> place != index }) } }
    }

    private fun oftens(rule: Rule, set: ((Rule) -> Rule) -> Unit): List<Choice> {
        fun way(nth: Int, isSingle: Boolean = false, isLucky: Boolean = false) = Choice(often(nth, isSingle, isLucky), isOn = !rule.goesOn && rule.nth == nth && rule.isSingle == isSingle && rule.isLucky == isLucky) {
            set { it.copy(nth = nth, isSingle = isSingle, isLucky = isLucky, goesOn = false) }
        }
        return listOfNotNull(
            way(1), way(1, isSingle = true),
            if (rule.on.kind.isState) Choice(words("w_as_long"), isOn = rule.goesOn) { set { it.copy(nth = 1, isSingle = false, isLucky = false, goesOn = true, wait = 0.0) } } else null,
            Choice(words("w_count_times"), isApart = true, inside = listOf(2, 3, 4, 5, 7, 10).map { way(it) }),
            Choice(words("w_by_chance"), inside = listOf(2, 3, 5, 10).map { way(it, isLucky = true) })
        )
    }

    private fun notes(draft: Draft, rule: Rule): List<String> = buildList {
        // Two ways to win are seldom meant
        val wins = wins(draft.recipe)
        if (wins > 1 && rule.steps.any { it.kind == Step.Kind.WIN }) add(words("w_ways_to_win", wins))
        // What not every phone can feel is told at once, not to who receives the level
        val felt = listOf(rule.on.kind) + rule.ifs.map { it.on.kind } + if (rule.steps.any { it.kind == Step.Kind.READ_NORTH }) listOf(When.Kind.NORTH) else emptyList()
        for (kind in felt.distinct()) {
            // Some are both: not on an iPhone, nor on every Android
            if (kind in When.ONLY_ANDROID) add("⚠ " + words("w_only_android"))
            if (kind in When.RARE) add("⚠ " + words("w_rare_${kind.key}"))
        }
    }.distinct()

    /** Takes one line away. */
    private fun cross(act: () -> Unit) = chip("", "cross", "cross", said = words("w_delete")) { act() }.apply { setBackgroundColor(0) }

    private fun say(key: String): TextView = lettering(words(key), 16f, isHeavy = true).apply {
        minHeight = dp(48)
        gravity = Gravity.CENTER_VERTICAL
    }

    // Menus

    /** What is meant, when nothing says it: [about] is the trigger of the rule, where there is one already. */
    private fun guess(draft: Draft, suits: (Thing) -> Boolean, isTouched: Boolean = false, isMoved: Boolean = false, isShown: Boolean = false, about: When? = null): Int? {
        val things = draft.recipe.things.filter(suits)
        fun first(fits: (Thing) -> Boolean) = (things.firstOrNull { it.id == draft.selected && fits(it) } ?: things.firstOrNull(fits))?.id
        fun spoken(fits: (Thing) -> Boolean) = things.firstOrNull { about?.names(it.id) == true && fits(it) }?.id
        // What is shown was hidden
        if (isShown) first { it.isHidden }?.let { return it }
        return when {
            // A finger is for buttons, hardly ever for bars
            isTouched -> spoken { !it.counts } ?: first { it.kind == Thing.Kind.BUTTON } ?: first { !it.counts && it.kind != Thing.Kind.WORDS }
            // Of two that meet, the one the player brought
            isMoved -> spoken { it.loose != Thing.Loose.NO } ?: spoken { !it.counts } ?: first { it.loose != Thing.Loose.NO } ?: first { !it.counts && it.kind != Thing.Kind.WORDS }
            else -> spoken { true } ?: first { true }
        } ?: things.firstOrNull()?.id
    }

    private fun other(draft: Draft, than: Int?, needsCount: Boolean) = draft.recipe.things.firstOrNull { it.id != than && (!needsCount || it.counts) }?.id ?: than

    private fun things(draft: Draft, now: Int?, suits: (Thing) -> Boolean, done: (Int) -> Unit): View {
        val thing = draft.recipe.thing(now)
        return chip(draft.name(now, ::words), "thing", if (thing?.kind == Thing.Kind.SIGN) sign(thing) else null, picture = portrait(thing)).opens {
            draft.recipe.things.filter(suits).map { Choice(draft.name(it.id, ::words), sign(it), portrait(it), isOn = it.id == now) { done(it.id) } } +
                // What is missing is made from here, and can be placed later
                Choice(words("w_add"), "add", isApart = true, inside = if (draft.recipe.things.size >= Recipe.MOST_THINGS) emptyList() else Thing.Kind.entries.filter { suits(Thing.of(0, it)) }.map { kind ->
                    // A character is chosen by its picture first
                    if (kind == Thing.Kind.ACTOR) Choice(words("w_actor") + "…", "actor") {
                        pickActor { name ->
                            draft.addActor(name)
                            draft.selected?.let(done)
                        }
                    } else Choice(words("w_${kind.key}"), kind.key) {
                        draft.add(kind)
                        draft.selected?.let(done)
                    }
                })
        }
    }

    /** What most levels are made of comes first, all the rest one step further. */
    private fun whens(draft: Draft, now: When?, onlyStates: Boolean, about: When? = null, orNot: ((When) -> Unit)? = null, done: (When) -> Unit): List<Choice> {
        fun moods(done: (When) -> Unit): List<Choice> {
            val id = (if (now?.kind == When.Kind.MOOD) now.thing else guess(draft, When.Kind.MOOD::suits, about = about)) ?: return emptyList()
            return moods(now?.mood, draft.recipe.thing(id), { words("w_mood_${it.key}") }) { mood -> done(When(When.Kind.MOOD, id, mood = mood)) }
        }

        fun one(kind: When.Kind, done: (When) -> Unit): Choice {
            val thing = guess(draft, kind::suits, isTouched = kind.isTouch, about = about)
            return Choice(pick(kind), note = if (kind in When.ONLY_ANDROID) words("w_only_android") else if (kind in When.RARE) words("w_not_all") else null, isOff = kind.takesThing && thing == null) {
                // From a bar that fills to a finger that presses, it is rarely the same thing
                val kept = if (now?.kind?.needsCount == kind.needsCount) draft.recipe.thing(now.thing)?.id else null
                val what = if (kind.takesThing) kept ?: thing else null
                done(When(
                    kind, what, if (kind.takesOther) other(draft, what, kind.needsCount) else null,
                    if (!kind.takesAmount || kind == When.Kind.AT_MOST) 0 else if (kind.isInSeconds) 20 else if (draft.recipe.thing(what)?.kind == Thing.Kind.NUMBER) 10 else 100
                ))
            }
        }

        fun groups(done: (When) -> Unit) = When.GROUPS.mapNotNull { (name, all) ->
            val inside = if (name == "actor") moods(done) else all.filter { it.isState || !onlyStates }.map { one(it, done) }
            if (inside.isEmpty()) null else Choice(words("w_group_$name"), GROUP_SIGNS[name], inside = inside)
        }
        // No more than a phone shows at once: what most levels need, then everything, by sort
        val usual = if (onlyStates) listOf(When.Kind.AT_LEAST) else listOf(When.Kind.PRESS, When.Kind.AT_LEAST)
        return (if (now?.kind == When.Kind.MOOD) moods(done) else emptyList()) + usual.mapIndexed { index, kind -> one(kind, done).let { if (index == 0) it.apart() else it } } + groups(done) + listOfNotNull(orNot?.let { Choice(words("w_if_not"), "not", isApart = true, inside = groups(it)) })
    }

    /** "Every 2 s" begins its sentence, where the others follow "when". */
    private fun start(kind: When.Kind) = words("w_when_${kind.key}").let { if (kind == When.Kind.EVERY) it.replaceFirstChar(Char::uppercaseChar) else it }

    private fun chips(draft: Draft, on: When, onlyStates: Boolean, goesOn: Boolean = false, about: When? = null, done: (When) -> Unit): List<View> {
        val title = if (on.kind.takesMood) words("w_when_mood_${(on.mood ?: Thing.Mood.CALM).key}") else if (onlyStates || goesOn) Texts.find(this, "w_if_${on.kind.key}") ?: words("w_when_${on.kind.key}") else start(on.kind)
        val all = mutableListOf<View>(chip(title, "when", picture = if (on.kind.takesMood) portrait(draft.recipe.thing(on.thing), on.mood) else null).opens { whens(draft, on, onlyStates, about, done = done) })
        // "The bar reaches", but "the finger presses the button"
        if (on.kind.takesThing) all.add(if (on.kind.isTouch) 1 else 0, things(draft, on.thing, on.kind::suits) { done(on.copy(thing = it)) })
        if (on.kind.takesOther) all += things(draft, on.other, on.kind::suits) { done(on.copy(other = it)) }
        if (on.kind.isInSeconds) {
            all += chip(amount(on.amount, " s", true), "amount").opens { amounts(on.amount, listOf(5, 10, 20, 30, 50, 100), " s", isInTenths = true) { done(on.copy(amount = it.coerceIn(0, 1000))) } }
        } else if (on.kind.takesAmount) {
            val some = if (draft.recipe.thing(on.thing)?.kind == Thing.Kind.BAR) listOf(0, 10, 25, 50, 75, 100) else listOf(0, 1, 2, 3, 5, 7, 10, 20)
            all += chip("${on.amount}", "amount").opens { amounts(on.amount, some) { done(on.copy(amount = it)) } }
        }
        return all
    }

    private fun steps(draft: Draft, now: Step?, about: When?, done: (Step) -> Unit): List<Choice> {
        fun one(kind: Step.Kind): Choice {
            val writes = kind == Step.Kind.WRITE
            val thing = if (writes) draft.recipe.things.firstOrNull { it.kind == Thing.Kind.WORDS || it.kind == Thing.Kind.BUTTON }?.id
            else guess(draft, kind::suits, isMoved = kind.isMove, isShown = kind == Step.Kind.SHOW, about = about)
            return Choice(pick(kind), isOff = kind.takesThing && thing == null) {
                // From counting to moving, it is rarely the same thing
                val isAlike = now != null && !writes && now.kind.takesThing && kind != Step.Kind.SHOW && now.kind.needsCount == kind.needsCount
                val what = if (!kind.takesThing) null else (if (isAlike) draft.recipe.thing(now.thing)?.takeIf(kind::suits)?.id else null) ?: thing
                done(Step(
                    kind, what, if (kind.takesOther) other(draft, what, kind.otherCounts) else null,
                    if (!kind.takesAmount) 0 else if ((kind == Step.Kind.ADD || kind == Step.Kind.TAKE) && draft.recipe.thing(what)?.kind == Thing.Kind.NUMBER) 1 else usual(kind),
                    words = if (writes) "bravo" else ""
                ))
            }
        }
        fun moods(): List<Choice> {
            val id = (if (now?.kind == Step.Kind.MOOD) now.thing else guess(draft, Step.Kind.MOOD::suits, about = about)) ?: return emptyList()
            return moods(now?.mood, draft.recipe.thing(id), { words("w_do_mood_${it.key}").trimEnd(':', '：') }) { mood -> done(Step(Step.Kind.MOOD, id, mood = mood)) }
        }
        // Nobody thinks of setting to nothing what is to be emptied
        val empty = guess(draft, Thing::counts, about = about)?.let { id -> Choice(words("w_pick_empty")) { done(Step(Step.Kind.SET, id)) } }
        return (if (now?.kind == Step.Kind.MOOD) moods() else emptyList()) + listOf(one(Step.Kind.WIN).apart(), one(Step.Kind.RESET)) + Step.GROUPS.mapNotNull { (name, kinds) ->
            val inside = if (name == "actor") moods() else (if (name == "count") listOfNotNull(empty) else emptyList()) + kinds.map(::one)
            if (inside.isEmpty()) null else Choice(words("w_steps_$name"), GROUP_SIGNS[name], inside = inside)
        }
    }

    private fun usual(kind: Step.Kind) = when (kind) {
        Step.Kind.ADD, Step.Kind.TAKE, Step.Kind.WIDEN, Step.Kind.HEIGHTEN -> 10
        Step.Kind.SET -> 0
        Step.Kind.RANDOM -> 6
        Step.Kind.TURN -> 90
        Step.Kind.ROLL, Step.Kind.SLIDE -> 300
        Step.Kind.DRIFT, Step.Kind.LEAN -> 100
        else -> 50
    }

    private fun chips(draft: Draft, step: Step, goesOn: Boolean, about: When?, remove: (() -> Unit)?, done: (Step) -> Unit): List<View> {
        val kind = step.kind
        val isEmptying = kind == Step.Kind.SET && step.amount == 0
        val title = if (kind.takesMood) "w_do_mood_${(step.mood ?: Thing.Mood.CALM).key}" else if (!isEmptying) "w_do_${kind.key}" else if (draft.recipe.thing(step.thing)?.kind == Thing.Kind.BAR) "w_empty_bar" else "w_empty"
        val all = mutableListOf<View>(chip(words(title), "step", picture = if (kind.takesMood) portrait(draft.recipe.thing(step.thing), step.mood) else null, isStrong = kind == Step.Kind.NOTHING).opens { steps(draft, step, about, done) })
        if (kind.takesThing) all.add(if (kind.comesAfter) 0 else 1, things(draft, step.thing, kind::suits) { done(step.copy(thing = it)) })
        if (kind.takesOther) all += things(draft, step.other, { !kind.otherCounts || it.counts }) { done(step.copy(other = it)) }
        if (kind.takesAmount && !isEmptying) {
            val isInPoints = kind == Step.Kind.TOWARD || kind == Step.Kind.WIDEN || kind == Step.Kind.HEIGHTEN || kind in Step.Kind.LEFT..Step.Kind.DOWN
            val isInTime = goesOn && kind != Step.Kind.SET && kind != Step.Kind.RANDOM && kind != Step.Kind.DRIFT && kind != Step.Kind.LEAN
            val unit = (if (isInPoints) " px" else "") + if (isInTime) " /s" else ""
            val sign = if (kind == Step.Kind.ADD && step.amount >= 0) "+" else if (kind == Step.Kind.TAKE) "−" else ""
            all += chip("$sign${step.amount}$unit", "amount").opens {
                amounts(step.amount, if (kind.needsCount) listOf(0, 1, 2, 5, 10, 20, 50, 100) else listOf(10, 20, 50, 100, 200, 400), unit) { done(step.copy(amount = it)) }
            }
        }
        when (kind) {
            Step.Kind.WRITE -> all += chip(if (step.words.isEmpty()) "…" else read(step.words), "step_words", "words") { openWords(step.words) { done(step.copy(words = it)) } }
            Step.Kind.SOUND -> all += chip(words("w_tune_${step.tune.key}"), "tune").opens { Step.Tune.entries.map { tune -> Choice(words("w_tune_${tune.key}"), isOn = tune == step.tune) { done(step.copy(tune = tune)) } } }
            Step.Kind.PAINT -> all += chip(words("w_tint_${step.tint.key}"), "step_tint").opens { tints(step.tint) { done(step.copy(tint = it)) } }
            else -> Unit
        }
        if (remove != null) all += cross(remove)
        return all
    }

    companion object {
        /** Opened on its last rule, when that one has just been made. */
        const val AT_END = "atEnd"
        private const val POINT_MS = 150L
        private const val LEAVE_MS = 160L
        private val GROUP_SIGNS = mapOf(
            "finger" to "button", "hand" to "turn", "phone" to "iphone", "time" to "clock", "screen" to "shown",
            "count" to "bar", "move" to "loose", "look" to "shown", "actor" to "actor", "read" to "level", "feel" to "music.note"
        )
    }
}
