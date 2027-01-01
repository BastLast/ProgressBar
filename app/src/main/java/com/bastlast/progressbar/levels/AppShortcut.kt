package com.bastlast.progressbar.levels

import android.content.Intent
import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.createBitmap
import androidx.core.graphics.drawable.IconCompat
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.MainActivity
import com.bastlast.progressbar.Progress
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/**
 * The button is on the icon of the game, among its shortcuts: press the icon for long on the home screen. The one
 * drawn here only leaves like an app that is closed.
 */
class AppShortcut : Level() {
    override val whenLeft = WhenLeft.BURNS

    private val scene: Scene by lazy { Scene(this, R.string.scene83, step = ::step, draw = { paint() }, touch = ::touch) }
    private val icon by lazy {
        createBitmap(ICON_PIXELS, ICON_PIXELS).also {
            applicationInfo.loadIcon(packageManager).apply { setBounds(0, 0, ICON_PIXELS, ICON_PIXELS) }.draw(Canvas(it))
        }
    }

    private var pressed = 0f
    private var isPressing = false

    /** The drawing going away after a long press, from 0 to 1, then back. */
    private var leaving = 0f

    /** Shown from its shortcut, the level is won: its bar only has to fill. */
    private val isFromShortcut get() = intent.action == PRESSED

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        if (isFromShortcut && !Progress.isOpen(this, javaClass)) {
            // Kept from before the player started over: this level is not for now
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
        val menu = Intent(Intent.ACTION_MAIN, null, this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        val shortcut = ShortcutInfoCompat.Builder(this, SHORTCUT)
            .setShortLabel(getString(R.string.level83_shortcut))
            .setIcon(IconCompat.createWithResource(this, R.drawable.level83_shortcut))
            // Over the menu, as when the level is opened from it
            .setIntents(arrayOf(menu, Intent(PRESSED, null, this, javaClass)))
            .build()
        ShortcutManagerCompat.enableShortcuts(this, listOf(shortcut))
        ShortcutManagerCompat.addDynamicShortcuts(this, listOf(shortcut))
    }

    /** Disabled too, for who dragged it to the home screen. */
    private fun removeShortcut() {
        ShortcutManagerCompat.disableShortcuts(this, listOf(SHORTCUT), null)
        ShortcutManagerCompat.removeDynamicShortcuts(this, listOf(SHORTCUT))
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> isPressing = abs(finger.x) < ICON && abs(finger.y - MIDDLE) < ICON && leaving == 0f
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> isPressing = false
        }
    }

    private fun step(seconds: Float) {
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

    private fun Canvas.paint() {
        // Gone for most of the time, then back where it was
        val gone = (sin(leaving * PI.toFloat()) * 1.6f).coerceAtMost(1f)
        val size = (if (isPressing) 0.92f else 1f) * (1 - 0.75f * gone)
        withTranslation(0f, MIDDLE + gone * (scene.edges.bottom - MIDDLE + 40)) {
            scale(size, size)
            // Round whatever the home screen makes of it, with an edge: it is as black as most grounds of the game
            withClip(Path().apply { addCircle(0f, 0f, ICON / 2, Path.Direction.CW) }) {
                drawBitmap(icon, null, RectF(-ICON / 2, -ICON / 2, ICON / 2, ICON / 2), scene.solid(scene.ink))
            }
            drawCircle(0f, 0f, ICON / 2, scene.line(scene.shade(0.55f), 4f))
        }
        if (leaving == 0f && !isPressing) {
            finger()
        }
    }

    /** It comes down, stays there while the rings grow, and goes up again. */
    private fun Canvas.finger() {
        val way = scene.time % CYCLE_SECONDS
        val up = when {
            way < 0.3f -> 1 - way / 0.3f
            way < CYCLE_SECONDS - 0.7f -> 0f
            else -> ((way - CYCLE_SECONDS + 0.7f) / 0.3f).coerceAtMost(1f)
        }
        if (up == 0f) {
            for (ring in 0..2) {
                val age = (way - 0.3f - ring * 0.5f) / 1f
                if (age in 0f..1f) {
                    drawCircle(TIP_X, TIP_Y, 14 + age * 66, scene.line(scene.ground.faded(1 - age), 11f))
                    drawCircle(TIP_X, TIP_Y, 14 + age * 66, scene.line(scene.ink.faded(1 - age), 5f))
                }
            }
        }
        withTranslation(TIP_X + up * 22, TIP_Y + up * 16) {
            withRotation(-32f) {
                drawRoundRect(-19f, -19f, 19f, 260f, 19f, 19f, scene.solid(scene.ground))
                drawRoundRect(-19f, -19f, 19f, 260f, 19f, 19f, scene.line(scene.ink, 5f))
                // The nail
                drawRoundRect(-9f, -12f, 9f, 10f, 9f, 9f, scene.line(scene.ink, 3.5f))
            }
        }
    }

    private companion object {
        const val SHORTCUT = "level83"
        const val PRESSED = "com.bastlast.progressbar.PRESSED"
        const val ICON = 112f
        const val ICON_PIXELS = 432
        const val MIDDLE = 96f
        const val TIP_X = 24f
        const val TIP_Y = 126f
        const val CYCLE_SECONDS = 3.2f
        const val LONG_PRESS_SECONDS = 0.45f
        const val LEAVING_SECONDS = 1.1f
        const val WIN_AFTER_MS = 700L
    }
}
