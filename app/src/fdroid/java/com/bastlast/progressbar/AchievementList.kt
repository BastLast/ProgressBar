package com.bastlast.progressbar

import android.content.res.ColorStateList
import android.view.View
import android.view.ViewGroup
import android.widget.GridLayout
import android.widget.ImageView
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.view.ViewCompat
import androidx.core.view.isVisible

/** Every achievement: those earned stand out, the others tell how far they are, the secret ones only that they exist. */
class AchievementList : Screen(R.layout.activity_achievement_list) {
    override fun onResume() {
        super.onResume()
        findViewById<TextView>(R.id.achievements_title).text =
            getString(R.string.achievements_title, Trophies.countEarned(this), Achievement.entries.size)
        val list = findViewById<GridLayout>(R.id.trophies)
        Achievement.entries.forEach { achievement ->
            if (list.childCount <= achievement.ordinal) layoutInflater.inflate(R.layout.achievement_row, list)
            fill(list.getChildAt(achievement.ordinal) as ViewGroup, achievement)
        }
    }

    private fun fill(row: ViewGroup, achievement: Achievement) {
        val isEarned = Trophies.isEarned(this, achievement)
        val isHidden = !isEarned && Trophies.isSecret(this, achievement)
        val steps = Trophies.steps(this, achievement)
        val name = if (isHidden) getString(R.string.achievement_secret) else Trophies.name(this, achievement)
        val text = if (isHidden) null else Trophies.text(this, achievement)
        val progress = if (!isEarned && achievement.steps > 1) "$steps/${achievement.steps}" else null

        row.setBackgroundResource(if (isEarned) R.drawable.trophy_earned else R.drawable.outline)
        row.findViewById<ImageView>(R.id.trophy_icon).run {
            alpha = if (isEarned) 1f else DIM
            if (isHidden) {
                setImageResource(R.drawable.trophy)
                imageTintList = ColorStateList.valueOf(paint(R.attr.ink))
            } else {
                imageTintList = null
                Trophies.paint(this, achievement, isGrey || !isEarned)
            }
        }
        row.findViewById<TextView>(R.id.trophy_name).text = name
        row.findViewById<TextView>(R.id.trophy_text).run {
            isVisible = text != null
            this.text = text
        }
        row.findViewById<View>(R.id.trophy_check).isVisible = isEarned
        row.findViewById<View>(R.id.trophy_progress).isVisible = progress != null
        row.findViewById<ProgressBar>(R.id.trophy_bar).run {
            max = achievement.steps
            this.progress = steps
        }
        row.findViewById<TextView>(R.id.trophy_steps).text = progress
        // Read all at once
        ViewCompat.setScreenReaderFocusable(row, true)
        row.contentDescription = listOfNotNull(name, text, progress, if (isEarned) getString(R.string.achievement_earned) else null).joinToString("\n")
    }

    fun leave(view: View) {
        finish()
    }

    private companion object {
        const val DIM = 0.4f
    }
}
