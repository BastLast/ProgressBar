package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.TheShop
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

/**
 * A cat sleeps on the bar. It is not to be pushed: it purrs. A finger wriggling further away leads a spot of
 * light, which the cat gets up to chase; once it is off the bar, the bar fills.
 */
class SleepingCat : Level() {
    @VisibleForTesting
    internal val scene: Scene by lazy { Scene(this, R.string.scene97, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where its paws are. */
    @VisibleForTesting
    internal var x = 0f
        private set

    @VisibleForTesting
    internal var y = ON_THE_BAR
        private set

    private var facing = 1f

    /** Seconds before it falls asleep again; how far it is up, from 0 lying to 1 standing. */
    private var awake = 0f
    private var up = 0f
    private var walked = 0f
    private var hurry = 0f
    private var leap = 0f

    private var spot: PointF? = null
    private var wriggled = 0f
    private var pushing = false
    private var purring = 0f
    private var lastPurr = 0f

    /** Seconds it was stroked while asleep. */
    private var stroked = 0f
    private var lastBreath = -BREATH
    private var amount = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.doOnLayout { bar.translationY = BAR_Y * scene.unit }
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                wriggled = 0f
                pushing = isOnTheCat(finger)
                if (!pushing) spot = PointF(finger.x, finger.y)
            }
            MotionEvent.ACTION_MOVE -> {
                if (pushing) {
                    purring = 0.8f
                    return
                }
                val before = spot ?: return
                wriggled += hypot(finger.x - before.x, finger.y - before.y)
                before.set(finger.x, finger.y)
                if (wriggled > ENTICING && awake > 0 || wriggled > ENTICING && !isOnTheCat(finger)) {
                    awake = CURIOSITY
                }
                if (awake <= 0) awake = 0f
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (pushing) purring = 0.8f
                pushing = false
                spot = null
                wriggled = 0f
            }
        }
    }

    private fun isOnTheCat(finger: PointF) = abs(finger.x - x) < 122 && finger.y > y - 112 && finger.y < y + 24

    private fun step(seconds: Float) {
        awake -= seconds
        purring = (purring - seconds).coerceAtLeast(0f)
        up = (up + (if (awake > 0) seconds else -seconds) / RISING_SECONDS).coerceIn(0f, 1f)
        chase(seconds)
        purr()
        stroke(seconds)
        val isOnTheBar = abs(y - ON_THE_BAR) < CLEAR && abs(x) < scene.reach + 50
        amount = (amount + seconds * if (isOnTheBar) -60 else 75).coerceIn(0f, FULL.toFloat())
        filled = amount.toInt()
    }

    private fun chase(seconds: Float) {
        val target = spot
        var speed = 0f
        if (target != null && awake > 0 && up == 1f) {
            val edges = scene.edges
            val toX = target.x.coerceIn(edges.left + 120, edges.right - 120) - x
            val toY = (target.y + 34).coerceIn(edges.top + 140, edges.bottom - 14) - y
            val distance = hypot(toX, toY)
            if (abs(target.x - x) > 24) {
                facing = facing.towards(if (target.x > x) 1f else -1f, 14f, seconds)
            }
            if (distance > CAUGHT) {
                speed = min(FASTEST, 110 + distance * 1.6f)
                x += toX / distance * speed * seconds
                y += toY / distance * speed * seconds
                // Up and down it leaps rather than walks
                leap += seconds * 2.2f * abs(toY) / distance
            }
        }
        if (speed == 0f || leap % 1 > 0.94f) {
            leap = if (leap % 1 > 0.06f && leap % 1 < 0.94f) leap + seconds * 3 else 0f
        }
        hurry = hurry.towards(speed / FASTEST, 10f, seconds)
        walked += speed * seconds
    }

    private fun purr() {
        if (purring > 0 && scene.time - lastBreath >= BREATH) {
            lastBreath = scene.time
            play(Sound.PURR)
        }
        if (purring > 0 && scene.time - lastPurr > 0.11f) {
            lastPurr = scene.time
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
    }

    private fun stroke(seconds: Float) {
        if (purring == 0f || awake > 0 || up > 0 || stroked >= LONG_STROKED) {
            return
        }
        stroked += seconds
        if (stroked >= LONG_STROKED) {
            Achievements.earn(this, Achievement.PURR)
            TheShop.count(this)
        }
    }

    private fun Canvas.paint() {
        val height = sin(leap % 1 * PI.toFloat()) * 38
        if (abs(y - ON_THE_BAR) > 4) {
            val size = 76 - height * 0.5f
            drawOval(x - size, y - 5, x + size, y + 7, scene.solid(scene.ink.faded(0.16f)))
        }
        withTranslation(x + if (purring > 0) sin(scene.time * 90) * 1.3f else 0f, y - height) {
            // Turning round, it is seen thinner for an instant
            val turn = if (abs(facing) < 0.25f) 0.25f * (if (facing < 0) -1 else 1) else facing
            withScale(turn * SIZE, SIZE) { if (up < 0.5f) lying() else standing() }
            if (awake <= 0 && up == 0f && purring == 0f) snore()
        }
        spot?.let {
            for (halo in 3 downTo 1) {
                drawCircle(it.x, it.y, 7f + halo * 6, scene.solid(scene.fill.faded(0.13f)))
            }
            drawCircle(it.x, it.y, 10f, scene.solid(scene.ground))
            drawCircle(it.x, it.y, 7.5f, scene.solid(scene.fill))
        }
    }

    /** Every part has a thin blank around it, which draws the cat in one ink whatever the look. */
    private fun Canvas.part(path: Path) {
        drawPath(path, scene.line(scene.ground, 7f))
        drawPath(path, scene.solid(scene.ink))
    }

    private fun Canvas.limb(path: Path, width: Float, colour: Int = scene.ink) {
        drawPath(path, scene.line(scene.ground, width + 7))
        drawPath(path, scene.line(colour, width))
    }

    private fun Canvas.stripe(fromX: Float, fromY: Float, toX: Float, toY: Float, bend: Float) {
        drawPath(Path().apply {
            moveTo(fromX, fromY)
            quadTo((fromX + toX) / 2 + bend, (fromY + toY) / 2, toX, toY)
        }, scene.line(scene.ground, 4.5f))
    }

    /** Curled up, its chin on its paws and its tail around it. */
    private fun Canvas.lying() {
        val breath = sin(scene.time * 1.9f)
        val rise = up * 2
        withScale(1 - rise * 0.05f, 1 + breath * 0.022f + rise * 0.14f) {
            part(Path().apply {
                moveTo(-70f, 0f)
                cubicTo(-102f, -8f, -92f, -52f, -54f, -66f)
                cubicTo(-20f, -78f, 34f, -74f, 62f, -46f)
                cubicTo(84f, -24f, 84f, 0f, 62f, 0f)
                close()
            })
            stripe(-28f, -71f, -20f, -54f, -5f)
            stripe(-10f, -73f, -3f, -53f, -5f)
            stripe(8f, -72f, 13f, -55f, -4f)
            // The thigh
            drawPath(Path().apply {
                moveTo(-20f, -8f)
                cubicTo(-10f, -34f, -40f, -50f, -62f, -36f)
            }, scene.line(scene.ground, 4f))
        }
        val flick = sin(scene.time * 1.1f).coerceAtLeast(0.6f) - 0.6f
        limb(Path().apply {
            moveTo(-74f, -12f)
            cubicTo(-66f, 4f, -34f, -4f, -10f, -7f)
            quadTo(4f, -9f, 14f, -8f - flick * 26)
        }, 13f)
        limb(Path().apply {
            moveTo(40f, -6f)
            lineTo(82f, -6f)
        }, 11f)
        withTranslation(54f, -30f - breath * 0.8f - rise * 8) { head(if (awake > 0) (rise * 1.6f).coerceAtMost(1f) else 0f, 0f) }
    }

    private fun Canvas.standing() {
        val stretch = 0.72f + 0.28f * (up * 2 - 1)
        val stride = walked / 17
        val swing = 11 * hurry
        withScale(1f, stretch) {
            legs(stride + PI.toFloat() / 2, swing, scene.shade(0.62f), 6f)
            val wag = sin(scene.time * 5)
            limb(Path().apply {
                moveTo(-48f, -44f)
                cubicTo(-88f, -40f, -92f, -70f, -78f + wag * 5, -84f)
                quadTo(-68f + wag * 7, -96f, -80f + wag * 11, -106f)
            }, 12f)
            legs(stride, swing, scene.ink, 0f)
            withRotation(sin(stride * 2) * 1.6f * hurry) {
                part(Path().apply {
                    moveTo(-60f, -34f)
                    cubicTo(-64f, -62f, -34f, -66f, -6f, -61f)
                    cubicTo(24f, -58f, 52f, -70f, 58f, -46f)
                    cubicTo(62f, -22f, 38f, -20f, 8f, -23f)
                    cubicTo(-22f, -20f, -56f, -14f, -60f, -34f)
                    close()
                })
                stripe(-34f, -62f, -30f, -46f, -4f)
                stripe(-17f, -61f, -12f, -44f, -4f)
                stripe(0f, -59f, 4f, -44f, -4f)
            }
        }
        withTranslation(60f, -72f * stretch + sin(stride * 2) * 1.8f * hurry) { head(1f, 4f) }
    }

    private fun Canvas.legs(stride: Float, swing: Float, colour: Int, inwards: Float) {
        for ((hip, phase) in listOf(-46f + inwards * 2.2f to 0f, 36f - inwards * 2 to PI.toFloat())) {
            val step = sin(stride + phase) * swing
            val lift = cos(stride + phase).coerceAtLeast(0f) * swing * 0.55f
            limb(Path().apply {
                moveTo(hip, -34f)
                quadTo(hip + step * 0.2f - 2, -18f, hip + step, -6f - lift)
                lineTo(hip + step + 5, -6f - lift)
            }, 12f, colour)
        }
    }

    /** Its origin is the middle of the head; the eyes follow the spot. */
    private fun Canvas.head(open: Float, tilt: Float) = withRotation(tilt * sin(scene.time * 1.3f)) {
        part(Path().apply {
            moveTo(-29f, 2f)
            cubicTo(-31f, -8f, -31f, -30f, -27f, -42f)
            quadTo(-25f, -46f, -21f, -42f)
            lineTo(-9f, -26f)
            quadTo(0f, -28f, 9f, -26f)
            lineTo(21f, -42f)
            quadTo(25f, -46f, 27f, -42f)
            cubicTo(31f, -30f, 31f, -8f, 29f, 2f)
            cubicTo(28f, 18f, 13f, 23f, 0f, 23f)
            cubicTo(-13f, 23f, -28f, 18f, -29f, 2f)
            close()
        })
        for (side in listOf(-1f, 1f)) {
            drawLine(side * 21, -33f, side * 18, -26f, scene.line(scene.ground, 4f))
            eye(side * 13f, open)
            for (whisker in listOf(-1f, 1f)) {
                drawLine(side * 19, 10 + whisker * 2, side * 40, 9 + whisker * 6, scene.line(scene.ground, 5f))
                drawLine(side * 28, 9.8f + whisker * 3.4f, side * 41, 9 + whisker * 6, scene.line(scene.ink, 2f))
                drawLine(side * 18, 10 + whisker * 2, side * 27, 9.8f + whisker * 3.3f, scene.line(scene.ground, 2f))
            }
        }
        for (mark in -1..1) {
            drawLine(mark * 7f, -22f, mark * 6f, if (mark == 0) -12f else -15f, scene.line(scene.ground, 3.5f))
        }
        drawPath(NOSE, scene.solid(scene.ground))
        drawPath(MOUTH, scene.line(scene.ground, 2.5f))
    }

    private fun Canvas.eye(x: Float, open: Float) {
        if (open < 0.15f) {
            val bend = if (purring > 0) -6f else 6f
            drawPath(Path().apply {
                moveTo(x - 7, 0f)
                quadTo(x, bend, x + 7, 0f)
            }, scene.line(scene.ground, 3.5f))
            return
        }
        withTranslation(x, 0f) {
            withScale(1f, open) {
                drawCircle(0f, 0f, 9.5f, scene.solid(scene.ground))
                drawCircle(0f, 0f, 7.5f, scene.solid(scene.fill))
                val target = spot
                val angle = if (target == null) 0f else atan2(target.y - (y - 80), (target.x - this@SleepingCat.x) * (if (facing < 0) -1 else 1) - 78)
                val away = if (target == null) 0f else 2.6f
                val wide = 2.6f + 1.7f * up
                drawOval(cos(angle) * away - wide, sin(angle) * away - 5.2f, cos(angle) * away + wide, sin(angle) * away + 5.2f, scene.solid(scene.ground))
            }
        }
    }

    /** Small z rise from its head. */
    private fun Canvas.snore() {
        for (letter in 0..1) {
            val age = (scene.time * 0.32f + letter * 0.5f) % 1
            val opacity = sin(age * PI.toFloat()) * 0.75f
            drawText("z", (if (facing < 0) -1 else 1) * (118 + sin(age * 5) * 5 + age * 10), -74 - age * 44, scene.lettering(scene.ink.faded(opacity), 17 + age * 12))
        }
    }

    internal companion object {
        /** How much lower than usual the bar is, for the cat to have room on it. */
        private const val BAR_Y = 112f

        @VisibleForTesting
        const val ON_THE_BAR = BAR_Y - 5

        private const val SIZE = 1.28f

        /** How far above or under the bar its paws have to be. */
        private const val CLEAR = 40f
        private const val ENTICING = 90f
        private const val CURIOSITY = 1.3f
        private const val RISING_SECONDS = 0.45f
        private const val BREATH = 0.27f
        private const val CAUGHT = 70f
        private const val FASTEST = 330f
        private const val LONG_STROKED = 5f

        private val NOSE = Path().apply {
            moveTo(-4.5f, 7f)
            quadTo(0f, 5f, 4.5f, 7f)
            lineTo(0f, 12f)
            close()
        }
        private val MOUTH = Path().apply {
            moveTo(-7f, 15f)
            quadTo(-3f, 18f, 0f, 13f)
            quadTo(3f, 18f, 7f, 15f)
        }
    }
}
