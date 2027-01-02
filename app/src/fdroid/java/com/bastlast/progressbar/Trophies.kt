package com.bastlast.progressbar

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Outline
import android.view.View
import android.view.ViewOutlineProvider
import android.widget.ImageView
import androidx.core.content.edit
import androidx.core.content.res.use

/** The achievements as the player sees them. One that was announced is earned for good. */
object Trophies {
    /** That of [Achievements]. */
    private const val FILE = "achievements"
    private const val TOLD = "told"

    private const val ICON_CORNER = 0.24f

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    private fun told(context: Context): Set<String> = kept(context).getStringSet(TOLD, null).orEmpty()

    fun steps(context: Context, achievement: Achievement): Int =
        if (achievement.name in told(context)) achievement.steps else Achievements.steps(context, achievement)

    fun isEarned(context: Context, achievement: Achievement) = steps(context, achievement) == achievement.steps

    fun countEarned(context: Context) = Achievements.all(context).count { isEarned(context, it) }

    /** The first one earned that the player does not know of. */
    fun untold(context: Context): Achievement? = told(context).let { told -> Achievements.all(context).firstOrNull { it.name !in told && isEarned(context, it) } }

    fun tell(context: Context, achievement: Achievement) = kept(context).edit { putStringSet(TOLD, told(context) + achievement.name) }

    // The lists of trophies.xml are in the order of the achievements

    fun isSecret(context: Context, achievement: Achievement) = context.resources.getIntArray(R.array.trophy_secrets)[achievement.ordinal] == 1

    fun name(context: Context, achievement: Achievement): String = context.resources.getStringArray(R.array.trophy_names)[achievement.ordinal]

    fun text(context: Context, achievement: Achievement): String = context.resources.getStringArray(R.array.trophy_texts)[achievement.ordinal]

    /** Paints its drawing, which is far larger than it is ever shown, without its colours in a game in black and white. */
    fun paint(view: ImageView, achievement: Achievement, isGrey: Boolean) {
        val id = view.resources.obtainTypedArray(R.array.trophy_icons).use { it.getResourceId(achievement.ordinal, 0) }
        view.setImageBitmap(decode(view, id))
        view.colorFilter = if (isGrey) ColorMatrixColorFilter(ColorMatrix().apply { setSaturation(0f) }) else null
        view.clipToOutline = true
        view.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) = outline.setRoundRect(0, 0, view.width, view.height, view.width * ICON_CORNER)
        }
    }

    private fun decode(view: View, id: Int): Bitmap =
        BitmapFactory.decodeResource(view.resources, id, BitmapFactory.Options().apply { inScaled = false; inSampleSize = 2 })
}
