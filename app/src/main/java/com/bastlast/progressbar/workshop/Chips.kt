package com.bastlast.progressbar.workshop

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.text.Spannable
import android.text.SpannableStringBuilder
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.ReplacementSpan
import android.view.ContextThemeWrapper
import android.view.Gravity
import android.view.Menu
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.TextView
import androidx.appcompat.widget.PopupMenu
import androidx.core.graphics.drawable.toDrawable
import androidx.core.view.MenuCompat
import com.bastlast.progressbar.Look
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.roundToInt

/** A sign, or a picture, among letters, in the middle of their line. */
private class SignSpan(private val name: String?, private val picture: Bitmap?, private val size: Float) : ReplacementSpan() {
    private val paint = Signs.paint()

    override fun getSize(letters: Paint, text: CharSequence?, start: Int, end: Int, metrics: Paint.FontMetricsInt?): Int {
        // As high as the letters, even where there is none
        if (metrics != null) letters.getFontMetricsInt(metrics)
        return size.roundToInt()
    }

    override fun draw(canvas: Canvas, text: CharSequence?, start: Int, end: Int, x: Float, top: Int, y: Int, bottom: Int, letters: Paint) {
        canvas.save()
        canvas.translate(x, y + (letters.ascent() + letters.descent()) / 2 - size / 2)
        if (picture != null) canvas.drawBitmap(picture, 0f, 0f, null)
        if (name != null) Signs.draw(canvas, name, size, paint.apply { color = letters.color })
        canvas.restore()
    }
}

private fun SpannableStringBuilder.span(span: Any, start: Int) = apply { setSpan(span, start, length, Spannable.SPAN_EXCLUSIVE_EXCLUSIVE) }

/** What can be chosen in a menu: something to do, or a menu within. */
class Choice(
    val title: String,
    val sign: String? = null,
    /** In the place of a sign. */
    val picture: Bitmap? = null,
    /** More about it, paler. */
    val note: String? = null,
    /** Whether it is the one chosen now, among others of which one is. */
    val isOn: Boolean? = null,
    val isOff: Boolean = false,
    /** A colour shown before it. */
    val colour: Int? = null,
    /** Kept apart from those above by a line. */
    val isApart: Boolean = false,
    val inside: List<Choice>? = null,
    val act: () -> Unit = {}
) {
    /** The same, kept apart from those above. */
    fun apart() = Choice(title, sign, picture, note, isOn, isOff, colour, true, inside, act)
}

/** A small key of the workshop, which does something at once or opens a menu. Found by its [name] in the tests. */
fun Page.chip(title: String, name: String? = null, sign: String? = null, isStrong: Boolean = false, said: String? = null, picture: Bitmap? = null, act: ((View) -> Unit)? = null): Button =
    (layoutInflater.inflate(R.layout.chip, null, false) as Button).apply {
        tag = name
        label(title, sign, picture)
        if (said != null) contentDescription = said
        if (isStrong) {
            setBackgroundResource(R.drawable.chip_strong)
            setTextColor(paint(R.attr.on_fill))
        }
        if (act != null) setOnClickListener(act)
    }

/** A letter a sign takes the place of: a blank would not be drawn at the end of a line. */
private const val OBJECT = "\uFFFC"

fun TextView.label(title: String, sign: String?, picture: Bitmap? = null) {
    if (title.isNotEmpty()) contentDescription = title
    text = if (sign == null && picture == null) title else SpannableStringBuilder(OBJECT).also {
        it.span(SignSpan(if (picture == null) sign else null, picture, picture?.width?.toFloat() ?: (textSize * if (title.isEmpty()) 1.35f else 1.15f)), 0)
        if (title.isNotEmpty()) it.append("  ").append(title)
    }
}

fun View.allow(isAllowed: Boolean) = apply {
    isEnabled = isAllowed
    alpha = if (isAllowed) 1f else 0.3f
}

/** The same key, for a menu that is made when it is asked for. */
fun <V : View> V.opens(choices: () -> List<Choice>): V = apply {
    setTag(R.id.choices, choices)
    setOnClickListener { openMenu(it, choices()) }
}

@Suppress("UNCHECKED_CAST")
val View.choices: List<Choice>? get() = (getTag(R.id.choices) as? () -> List<Choice>)?.invoke()

/** A menu of Android, next to a view. */
fun openMenu(view: View, choices: List<Choice>) {
    // As the screen it is over: its colour is that of the level
    val context = ContextThemeWrapper(view.context, R.style.Menus).apply { Look.COLOUR.dress(theme, (view.context as? Page)?.colour ?: 0) }
    PopupMenu(context, view, Gravity.NO_GRAVITY).apply {
        setForceShowIcon(true)
        MenuCompat.setGroupDividerEnabled(menu, true)
        fill(menu, choices, context)
        show()
    }
}

private fun fill(menu: Menu, choices: List<Choice>, context: Context) {
    val size = (20 * context.resources.displayMetrics.density).roundToInt()
    var group = 1
    for ((index, choice) in choices.withIndex()) {
        if (choice.isApart && index > 0) group++
        val title = SpannableStringBuilder(choice.title)
        if (choice.note != null) {
            val start = title.append("   ").length
            title.append(choice.note).span(RelativeSizeSpan(0.85f), start).span(ForegroundColorSpan(0xFFA0A0A0.toInt()), start)
        }
        val item = if (choice.inside == null) menu.add(group, index, index, title) else menu.addSubMenu(group, index, index, title).also { fill(it, choice.inside, context) }.item
        when {
            choice.colour != null -> item.icon = SignDrawable("disc", choice.colour, size)
            choice.picture != null -> item.icon = choice.picture.toDrawable(context.resources)
            choice.sign != null -> item.icon = SignDrawable(choice.sign, 0xFFFFFFFF.toInt(), size)
        }
        item.isEnabled = !choice.isOff && choice.inside?.isEmpty() != true
        if (choice.isOn != null) {
            item.isCheckable = true
            item.isChecked = choice.isOn
        }
        if (choice.inside == null) item.setOnMenuItemClickListener {
            choice.act()
            true
        }
    }
    // One of each group at most: told by round marks rather than by boxes
    choices.scanIndexed(1) { index, now, choice -> if (choice.isApart && index > 0) now + 1 else now }.drop(1).distinct().forEach { one ->
        val isPicked = (0 until menu.size()).map(menu::getItem).filter { it.groupId == one }.let { items -> items.isNotEmpty() && items.all { it.isCheckable } }
        if (isPicked) menu.setGroupCheckable(one, true, true)
    }
}

/** Puts views side by side, going on below when there is no room left: a sentence made of keys. */
class Sentence(context: Context) : ViewGroup(context) {
    private val gap = (7 * resources.displayMetrics.density).roundToInt()
    private val between = (1 * resources.displayMetrics.density).roundToInt()

    /** What the first line leaves free at its end, and how far to the right a line that goes on begins. */
    var kept = 0
    var indent = 0

    /** The views a new line starts with. */
    private val starts = mutableSetOf<View>()

    fun line(views: List<View>) = apply {
        views.forEachIndexed { index, view ->
            if (index == 0) starts += view
            addView(view)
        }
    }

    private inline fun lay(width: Int, place: (view: View, x: Int, y: Int, high: Int) -> Unit): Int {
        var x = 0
        var y = 0
        var high = 0
        val room = width - paddingLeft - paddingRight
        for (index in 0 until childCount) {
            val view = getChildAt(index)
            val isNew = index > 0 && view in starts
            // The corner is only taken on the very first line
            val end = if (y == 0) room - kept else room
            if (isNew || x > 0 && x + view.measuredWidth > end) {
                x = if (isNew) 0 else indent
                y += high + between
                high = 0
            }
            high = maxOf(high, view.measuredHeight)
            place(view, paddingLeft + x, paddingTop + y, high)
            x += view.measuredWidth + gap
        }
        return y + high + paddingTop + paddingBottom
    }

    override fun onMeasure(widthSpec: Int, heightSpec: Int) {
        val width = MeasureSpec.getSize(widthSpec)
        val room = width - paddingLeft - paddingRight - indent
        for (index in 0 until childCount) {
            val view = getChildAt(index)
            val asked = view.layoutParams
            view.measure(MeasureSpec.makeMeasureSpec(room, MeasureSpec.AT_MOST), if (asked.height > 0) MeasureSpec.makeMeasureSpec(asked.height, MeasureSpec.EXACTLY) else MeasureSpec.UNSPECIFIED)
        }
        setMeasuredDimension(width, lay(width) { _, _, _, _ -> })
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        lay(right - left) { view, x, y, _ -> view.layout(x, y, x + view.measuredWidth, y + view.measuredHeight) }
    }

    override fun generateDefaultLayoutParams() = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT)
}
