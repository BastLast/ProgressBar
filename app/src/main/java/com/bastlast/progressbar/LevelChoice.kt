package com.bastlast.progressbar

import android.content.Intent
import android.os.Bundle
import android.widget.GridLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.id

/** Every level, to play one again; those passed over are paler, over a bar still to fill, those not reached yet dim. */
class LevelChoice : Screen(R.layout.activity_level_choice) {
    private var current: Class<*>? = null

    /** Whether these are the levels of the HARDCORE mode, to train for nothing. */
    private val isPractice by lazy { Mode.of(intent) == Mode.PRACTICE }

    override fun dress() = if (isPractice) Hardcore.dress(theme, look, 1) else super.dress()

    private fun inflater(place: Int) = if (isPractice) layoutInflater.cloneInContext(Hardcore.painted(this, place)) else look.inflater(this, place)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val grid = findViewById<GridLayout>(R.id.levels)
        LEVELS.forEachIndexed { index, _ ->
            inflater(index + 1).inflate(R.layout.level_choice_item, grid)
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
        if (isPractice) {
            offerPractice(grid)
            return
        }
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
                setBackgroundResource(
                    when {
                        screen == here -> R.drawable.here
                        isEnabled && screen.id in skipped -> R.drawable.still_empty
                        else -> 0
                    }
                )
                // The number stays in the middle, whatever is drawn behind
                setPadding(0, 0, 0, 0)
                setOnClickListener { startActivity(Intent(this@LevelChoice, screen)) }
            }
        }
        // Opens where the player is, with the row above in sight; or where the list was left, if no level was reached since
        current = Progress.current(this)
        val place = LEVELS.indexOf(current).coerceAtLeast(0)
        val left = left?.takeIf { it.first == current }?.second
        grid.doOnLayout { (grid.parent as ScrollView).scrollTo(0, left ?: (grid.getChildAt(place).top - grid.getChildAt(place).height)) }
    }

    private fun offerPractice(grid: GridLayout) = LEVELS.forEachIndexed { index, level ->
        grid.getChildAt(index).run {
            isEnabled = Hard.canPractise(context, level)
            alpha = if (isEnabled) 1f else 0.25f
            setOnClickListener { startActivity(Mode.PRACTICE.open(context, level)) }
        }
    }

    override fun onPause() {
        super.onPause()
        if (isPractice) return
        left = current to (findViewById<GridLayout>(R.id.levels).parent as ScrollView).scrollY
    }

    private companion object {
        /** While the game is open: the next level when the list was left, and how far it was scrolled. */
        var left: Pair<Class<*>?, Int>? = null

        const val CASCADE_MS = 15L
        const val POP_MS = 180L
    }
}
