package com.bastlast.progressbar

import android.view.View
import android.view.ViewGroup
import androidx.core.view.children
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.Scene
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import org.junit.Test

/** A screen that turns may be laid out once with no size at all: no level may mind. */
class SizelessTest : LevelPlayer() {
    @Test fun everyLevelBearsToHaveNoSize() = LEVELS.filter { it.isPlayableOn(context) }.forEach { level ->
        open(level.id).run {
            onScreen {
                val screen = findViewById<ViewGroup>(R.id.level)
                fun size(view: View, wide: Int, high: Int) {
                    view.measure(View.MeasureSpec.makeMeasureSpec(wide, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(high, View.MeasureSpec.EXACTLY))
                    view.layout(0, 0, wide, high)
                }
                size(screen, 0, 0)
                screen.children.filterIsInstance<Scene>().forEach { it.layout(0, 0, 0, 0) }
            }
            rest(60)
            onScreen { findViewById<View>(R.id.level).requestLayout() }
            rest(60)
        }
    }
}
