package com.bastlast.progressbar

import android.content.Intent
import android.os.Bundle
import android.widget.GridLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.birth

/** Every level, to play one again; those passed over are paler, those not reached yet dim. */
class LevelChoice : Screen(R.layout.activity_level_choice) {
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
        val skipped = Progress.skipped(this).keys - Progress.won(this)
        LEVELS.forEachIndexed { index, screen ->
            grid.getChildAt(index).apply {
                isEnabled = Progress.isOpen(this@LevelChoice, screen)
                alpha = when {
                    !isEnabled -> 0.25f
                    screen.birth in skipped -> 0.6f
                    else -> 1f
                }
                setOnClickListener { startActivity(Intent(this@LevelChoice, screen)) }
            }
        }
        // Opens where the player is, with the row above in sight
        val current = LEVELS.indexOf(Progress.current(this)).coerceAtLeast(0)
        grid.doOnLayout { (grid.parent as ScrollView).scrollTo(0, grid.getChildAt(current).top - grid.getChildAt(current).height) }
    }

    private companion object {
        const val CASCADE_MS = 15L
        const val POP_MS = 180L
    }
}
