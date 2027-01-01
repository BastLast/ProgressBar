package com.bastlast.progressbar

import android.content.Intent
import android.os.Bundle
import android.widget.GridLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.doOnLayout
import androidx.core.widget.TextViewCompat
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.id

/** Every level, to play one again; those passed over are paler, over a bar still to fill, those not reached yet dim. */
class LevelChoice : Screen(R.layout.activity_level_choice) {
    private var current: Class<*>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val grid = findViewById<GridLayout>(R.id.levels)
        LEVELS.forEachIndexed { index, _ ->
            look.inflater(this, index + 1).inflate(R.layout.level_choice_item, grid)
            (grid.getChildAt(index) as TextView).apply {
                text = (index + 1).toString()
                scaleX = 0f
                scaleY = 0f
                animate().scaleX(1f).scaleY(1f).setStartDelay(index * CASCADE_MS).duration = POP_MS
            }
        }
    }

    override fun onResume() {
        super.onResume()
        val grid = findViewById<GridLayout>(R.id.levels)
        val here = Progress.current(this)
        val skipped = Progress.skipped(this).keys - Progress.won(this)
        LEVELS.forEachIndexed { index, screen ->
            grid.getChildAt(index).apply {
                isEnabled = Progress.isOpen(this@LevelChoice, screen)
                alpha = when {
                    !isEnabled -> 0.25f
                    screen.id in skipped -> 0.7f
                    else -> 1f
                }
                val isPassed = isEnabled && screen.id in skipped
                (this as TextView).setCompoundDrawablesRelativeWithIntrinsicBounds(0, 0, 0, if (isPassed) R.drawable.still_empty else 0)
                TextViewCompat.setCompoundDrawableTintList(this, textColors)
                // Where the player is
                setBackgroundResource(if (screen == here) R.drawable.here else 0)
                setOnClickListener { startActivity(Intent(this@LevelChoice, screen)) }
            }
        }
        // Opens where the player is, with the row above in sight; or where the list was left, if no level was reached since
        current = Progress.current(this)
        val place = LEVELS.indexOf(current).coerceAtLeast(0)
        val left = left?.takeIf { it.first == current }?.second
        grid.doOnLayout { (grid.parent as ScrollView).scrollTo(0, left ?: (grid.getChildAt(place).top - grid.getChildAt(place).height)) }
    }

    override fun onPause() {
        super.onPause()
        left = current to (findViewById<GridLayout>(R.id.levels).parent as ScrollView).scrollY
    }

    private companion object {
        /** While the game is open: the next level when the list was left, and how far it was scrolled. */
        var left: Pair<Class<*>?, Int>? = null

        const val CASCADE_MS = 15L
        const val POP_MS = 180L
    }
}
