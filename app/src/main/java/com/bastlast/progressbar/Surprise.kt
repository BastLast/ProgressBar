package com.bastlast.progressbar

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.view.View
import android.view.ViewGroup
import android.view.animation.LinearInterpolator
import androidx.core.animation.doOnEnd
import androidx.core.graphics.withTranslation
import kotlin.random.Random

/** What some words do where the secret code goes; they are worth nothing but a smile. */
enum class Surprise(private vararg val words: String) {
    /** In every language of the game. */
    BANANAS("banane", "bananen", "banana", "bananas", "bananes", "plátano", "platano", "pisang", "バナナ", "ばなな", "바나나", "banaan", "banan", "банан", "бананы", "muz", "香蕉", "🍌"),
    CROWNICLES("crownicles", "draftbot");

    companion object {
        fun of(text: String): Surprise? = text.filterNot(Char::isWhitespace).lowercase().let { word -> entries.firstOrNull { word in it.words } }
    }
}

/** A shower of bananas over a screen, which stays usable under it and is left clean. */
@SuppressLint("ViewConstructor")
class BananaRain(context: Context) : View(context) {
    /** All in parts of the screen, or of the shower for [start]. */
    private class Banana(val x: Float, val start: Float, val size: Float, val angle: Float, val spin: Float)

    private val bananas = List(COUNT) {
        Banana(Random.nextFloat(), Random.nextFloat() * (1 - FALL), 28 + Random.nextFloat() * 34, Random.nextFloat() * 360, Random.nextFloat() * 720 - 360)
    }
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER }
    private val shower = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = SHOWER_MS
        interpolator = LinearInterpolator()
        addUpdateListener { invalidate() }
        doOnEnd { post { (parent as? ViewGroup)?.removeView(this@BananaRain) } }
    }

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        shower.start()
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        shower.cancel()
    }

    override fun onDraw(canvas: Canvas) {
        val dp = resources.displayMetrics.density
        for (banana in bananas) {
            val fallen = (shower.animatedValue as Float - banana.start) / FALL
            if (fallen !in 0f..1f) continue
            val size = banana.size * dp
            paint.textSize = size
            // Faster and faster, as whatever falls
            canvas.withTranslation(banana.x * width, -size + (height + 2 * size) * fallen * (0.4f + 0.6f * fallen)) {
                rotate(banana.angle + banana.spin * fallen)
                drawText("🍌", 0f, size * 0.35f, paint)
            }
        }
    }

    private companion object {
        const val COUNT = 70
        const val SHOWER_MS = 4_200L

        /** How long one banana takes, as a part of the shower. */
        const val FALL = 0.38f
    }
}
