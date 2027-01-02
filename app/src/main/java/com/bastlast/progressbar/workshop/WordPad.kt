package com.bastlast.progressbar.workshop

import android.annotation.SuppressLint
import android.text.TextUtils
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.max

/** Every word a level can be written with, to be pressed one after the other. */
@SuppressLint("ViewConstructor")
class WordPad(page: Page, now: String, private val done: (String) -> Unit) : LinearLayout(page) {
    private var keys = Words.split(now)
    private val line = page.lettering("", 22f, isHeavy = true).apply {
        tag = "words_line"
        maxLines = 1
        ellipsize = TextUtils.TruncateAt.START
        accessibilityLiveRegion = ACCESSIBILITY_LIVE_REGION_POLITE
    }
    private val chips = mutableListOf<View>()

    init {
        orientation = VERTICAL
        isClickable = true
        setBackgroundColor(page.paint(R.attr.ground))
        ViewCompat.setOnApplyWindowInsetsListener(this) { view, insets ->
            val camera = insets.getInsets(WindowInsetsCompat.Type.displayCutout())
            max(max(camera.left, camera.right), page.dp(16)).let { view.updatePadding(left = it, right = it) }
            insets
        }
        val top = page.row(
            line, page.chip("", "words_erase", "erase", said = page.words("w_erase")) { change(keys.dropLast(1)) }, page.chip("OK", "words_done", isStrong = true) { close() }
        )
        (line.layoutParams as LayoutParams).run {
            width = 0
            weight = 1f
            marginStart = page.dp(6)
        }
        addView(top, LayoutParams(LayoutParams.MATCH_PARENT, page.dp(56)))
        val list = LinearLayout(page).apply {
            orientation = VERTICAL
            setPadding(0, 0, 0, page.dp(12))
        }
        for ((name, words) in Words.GROUPS) {
            list.addView(page.lettering(page.words("w_words_$name"), 13f).apply { setPadding(page.dp(6), page.dp(6), 0, 0) })
            list.addView(Sentence(page).line(words.map { key -> page.chip(Words.one(key, page::words), "word_$key") { change(keys + key) }.also { chips += it } }), LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT)
        }
        addView(ScrollView(page).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT)) }, LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f))
        layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        change(keys)
    }

    /** Those of the screen were given before it came. */
    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        ViewCompat.requestApplyInsets(this)
    }

    private fun change(new: List<String>) {
        keys = new
        line.alpha = if (keys.isEmpty()) 0.5f else 1f
        line.text = if (keys.isEmpty()) context.words("w_choose_words") else context.read(keys.joinToString(" "))
        chips.forEach { it.allow(keys.size < Words.MOST) }
    }

    fun close() = done(keys.joinToString(" "))
}
