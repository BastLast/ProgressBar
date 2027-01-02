package com.bastlast.progressbar.workshop

import android.annotation.SuppressLint
import android.view.Gravity
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout
import androidx.core.view.updatePadding
import com.bastlast.progressbar.R
import com.bastlast.progressbar.paint
import kotlin.math.max

/** Pictures to choose from, over the screen: a character or a backdrop is known by what it looks like, not by its name. */
@SuppressLint("ViewConstructor")
class Gallery(page: Page, title: String, pictures: List<Picture>, now: String?, private val done: (String?) -> Unit) : FrameLayout(page) {
    /** What it stands for, its name, and the level it shows. */
    class Picture(val key: String, val name: String, val recipe: Recipe)

    init {
        isClickable = true
        setBackgroundColor(page.paint(R.attr.ground))
        ViewCompat.setOnApplyWindowInsetsListener(this) { view, insets ->
            val camera = insets.getInsets(WindowInsetsCompat.Type.displayCutout())
            max(max(camera.left, camera.right), page.dp(12)).let { view.updatePadding(left = it, right = it) }
            insets
        }
        val list = LinearLayout(page).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            updatePadding(top = page.dp(6), bottom = page.dp(20))
        }
        val scroll = ScrollView(page).apply { addView(list, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT)) }
        addView(scroll)
        addView(page.chip("", "close_gallery", "back", said = page.getString(R.string.back)) { close() }, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT).apply { topMargin = page.dp(4) })
        layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        scroll.doOnLayout {
            // Nothing under the way back
            val tiles = Tiles(page, list, scroll.width - 2 * page.dp(52), pops = true)
            tiles.section(title, pictures.map { one ->
                tiles.new().level(one.recipe, caption = one.name).named("pick_" + one.key.ifEmpty { "none" }) { done(one.key) }.apply { if (one.key == now) mark() }
            })
            list.post { list.requestLayout() }
        }
    }

    /** Those of the screen were given before it came. */
    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        ViewCompat.requestApplyInsets(this)
    }

    /** With nothing chosen. */
    fun close() = done(null)
}
