package com.bastlast.progressbar

import android.os.Bundle
import android.widget.GridLayout
import android.widget.TextView
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.isPlayableOn

/** Every level, to play one again; those not reached yet stay dim. */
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
        val reached = Progress.reached(this)
        LEVELS.forEachIndexed { index, screen ->
            grid.getChildAt(index).apply {
                isEnabled = index < reached && screen.isPlayableOn(this@LevelChoice)
                alpha = if (isEnabled) 1f else 0.25f
                setOnClickListener { startActivity(Progress.screenOf(this@LevelChoice, index + 1)) }
            }
        }
    }

    private companion object {
        const val CASCADE_MS = 15L
        const val POP_MS = 180L
    }
}
