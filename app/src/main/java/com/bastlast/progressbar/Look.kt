package com.bastlast.progressbar

import android.content.Context
import android.content.res.Resources
import android.view.ContextThemeWrapper
import android.view.LayoutInflater
import androidx.annotation.AttrRes
import androidx.annotation.StringRes
import androidx.annotation.StyleRes
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.edit
import androidx.core.content.withStyledAttributes

/** How the game is painted, chosen in the settings; the first one is that of who never chose. */
enum class Look(@param:StyleRes private val style: Int, @param:StringRes val label: Int) {
    COLOUR(R.style.Look_Colour, R.string.look_colour),
    MONO(R.style.Look_Mono, R.string.look_mono),
    FULL(R.style.Look_Full, R.string.look_full);

    /** Paints a theme with the colour of a level; 0 is the menu. */
    fun dress(theme: Resources.Theme, level: Int) {
        theme.applyStyle(PALETTES[level % PALETTES.size], true)
        theme.applyStyle(style, true)
    }

    /** Inflates views with the colour of another level than that of their screen. */
    fun inflater(screen: AppCompatActivity, level: Int): LayoutInflater =
        screen.layoutInflater.cloneInContext(ContextThemeWrapper(screen, R.style.Game).also { dress(it.theme, level) })

    companion object {
        private const val FILE = "settings"
        private const val KEY = "look"

        private val PALETTES = listOf(
            R.style.Palette_Yellow, R.style.Palette_Coral, R.style.Palette_Blue, R.style.Palette_Green,
            R.style.Palette_Violet, R.style.Palette_Orange, R.style.Palette_Pink
        )

        fun of(context: Context): Look {
            val name = context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getString(KEY, null)
            return entries.firstOrNull { it.name == name } ?: entries.first()
        }

        fun choose(context: Context, look: Look) =
            context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit { putString(KEY, look.name) }
    }
}

/** A colour of the theme this context is painted with. */
fun Context.paint(@AttrRes color: Int): Int {
    var value = 0
    withStyledAttributes(attrs = intArrayOf(color)) { value = getColor(0, 0) }
    return value
}
