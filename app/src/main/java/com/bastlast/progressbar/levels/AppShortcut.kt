package com.bastlast.progressbar.levels

import android.content.Intent
import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.createBitmap
import androidx.core.graphics.drawable.IconCompat
import com.bastlast.progressbar.Hard
import com.bastlast.progressbar.MainActivity
import com.bastlast.progressbar.Mode
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/**
 * The button is on the icon of the game, among its shortcuts: press the icon for long on the home screen. The one
 * drawn here only leaves like an app that is closed.
 *
 * HARDCORE: there are three buttons on the icon, a sum on each, and only one of them makes a hundred. Any other is a fall.
 */
class AppShortcut : Level() {
    override val whenLeft = WhenLeft.BURNS

    private val scene: Scene by lazy { Scene(this, R.string.scene83, behind = true, step = ::step, draw = { paint() }, touch = ::touch) }
    private val icon by lazy {
        createBitmap(ICON_PIXELS, ICON_PIXELS).also {
            applicationInfo.loadIcon(packageManager).apply { setBounds(0, 0, ICON_PIXELS, ICON_PIXELS) }.draw(Canvas(it))
        }
    }

    private val home by lazy { HomeScreen(scene, icon, isHard) }
    override val fuse = 90

    private var pressed = 0f
    private var isPressing = false

    /** The drawing going away after a long press, from 0 to 1, then back. */
    private var leaving = 0f

    /** Shown from its shortcut, the level is won: its bar only has to fill. */
    private val isFromShortcut get() = intent.action == PRESSED

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        // Kept from before the player started over, or from another climb: this level is not for now
        val isForNow = when (mode) {
            Mode.BASE -> !isFromShortcut || Progress.isOpen(this, javaClass)
            Mode.CLIMB -> Hard.next(this) == javaClass
            Mode.PRACTICE -> true
        }
        if (!isForNow) {
            removeShortcut()
            finish()
        }
    }

    override fun onResume() {
        super.onResume()
        if (isFinishing || isLeft()) {
            return
        }
        if (isFromShortcut) {
            after(WIN_AFTER_MS) { filled = FULL }
        } else if (intent.action == WRONG) {
            // It can be seen why: too little, or so much that the bar cannot hold it
            after(WIN_AFTER_MS) { filled = intent.getIntExtra(MAKES, 0).coerceAtMost(FULL - 1) }
        } else {
            addShortcut()
        }
    }

    /** It stays while the player looks for it, even away from this level; until it is won or passed over. */
    override fun onPause() {
        super.onPause()
        if (isLeft()) {
            removeShortcut()
        }
    }

    /** Won or passed over: nothing else fills the bar here. */
    private fun isLeft() = bar.progress == FULL

    private fun addShortcut() {
        removeShortcut()
        val shortcuts = if (isHard) sums().mapIndexed { index, (one, other) ->
            shortcut(SHORTCUT + index, "$one × $other", if (one * other == FULL) PRESSED else WRONG, one * other)
        } else listOf(shortcut(SHORTCUT, getString(R.string.level83_shortcut), PRESSED, FULL))
        ShortcutManagerCompat.enableShortcuts(this, shortcuts)
        ShortcutManagerCompat.addDynamicShortcuts(this, shortcuts)
    }

    /** One that makes a hundred, one that makes less, one that makes more. */
    private fun sums() = listOf(RIGHT, LESS, MORE).map { it.random() }.shuffled()

    private fun shortcut(id: String, label: String, action: String, makes: Int): ShortcutInfoCompat {
        val menu = Intent(Intent.ACTION_MAIN, null, this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        return ShortcutInfoCompat.Builder(this, id)
            .setShortLabel(label)
            .setIcon(IconCompat.createWithResource(this, R.drawable.level83_shortcut))
            // Over the menu, as when the level is opened from it
            .setIntents(arrayOf(menu, mode.open(this, javaClass).setAction(action).putExtra(MAKES, makes)))
            .build()
    }

    /** Disabled too, for who dragged it to the home screen. */
    private fun removeShortcut() {
        val all = listOf(SHORTCUT) + List(3) { SHORTCUT + it }
        ShortcutManagerCompat.disableShortcuts(this, all, null)
        ShortcutManagerCompat.removeDynamicShortcuts(this, all)
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> isPressing = abs(finger.x) < HomeScreen.SIZE && abs(finger.y - HomeScreen.MIDDLE) < HomeScreen.SIZE && leaving == 0f
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> isPressing = false
        }
    }

    private fun step(seconds: Float) {
        // In the time of the drawing: on a phone that lags too, it must come late enough to count
        if (intent.action == WRONG && scene.time > WRONG_SECONDS) fall()
        pressed = if (isPressing) pressed + seconds else 0f
        if (pressed > LONG_PRESS_SECONDS) {
            isPressing = false
            leaving = 0.001f
        }
        if (leaving > 0) {
            leaving += seconds / LEAVING_SECONDS
            if (leaving >= 1) leaving = 0f
        }
    }

    /** Gone for most of the time, then back where it was. */
    private fun Canvas.paint() = home.draw(this, (sin(leaving * PI.toFloat()) * 1.6f).coerceAtMost(1f), isPressing, filled / FULL.toFloat())

    private companion object {
        const val SHORTCUT = "level83"
        const val PRESSED = "com.bastlast.progressbar.PRESSED"
        const val WRONG = "com.bastlast.progressbar.PRESSED_WRONG"
        const val MAKES = "makes"
        val RIGHT = listOf(4 to 25, 5 to 20, 25 to 4, 20 to 5)
        val LESS = listOf(7 to 14, 8 to 12, 9 to 11, 4 to 24, 6 to 16)
        val MORE = listOf(6 to 17, 7 to 15, 4 to 26, 8 to 13, 9 to 12)
        const val ICON_PIXELS = 432
        const val LONG_PRESS_SECONDS = 0.45f
        const val LEAVING_SECONDS = 1.1f
        const val WIN_AFTER_MS = 700L
        const val WRONG_SECONDS = 2.4f
    }
}
