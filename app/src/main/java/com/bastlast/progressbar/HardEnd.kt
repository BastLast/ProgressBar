package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.os.Bundle
import android.util.AttributeSet
import android.view.View
import android.view.animation.LinearInterpolator
import android.widget.TextView
import androidx.core.content.FileProvider
import androidx.core.content.res.ResourcesCompat
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.id
import java.io.File
import kotlin.math.min

/** The top: how many falls, and the wall of the bars they broke. */
class HardEnd : Screen(R.layout.activity_hard_end) {
    override fun dress() = Hardcore.dress(theme, look, LEVELS.size)

    private val total by lazy { Hard.total(this) }
    private val title get() = if (total == 0) getString(R.string.hard_none) else total.toString()
    private val line get() = listOfNotNull(if (total == 0) null else getString(R.string.hard_falls), Hard.write(Hard.elapsed(this))).joinToString(" · ")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val count = findViewById<TextView>(R.id.hard_count)
        count.text = title
        if (total == 0) count.textSize = UNSCATHED_SP
        findViewById<TextView>(R.id.hard_text).text = listOfNotNull(line, if (Hard.isRecord) getString(R.string.hard_new_record) else null).joinToString(" · ")
        if (savedInstanceState != null) return
        play(Sound.ACHIEVEMENT)
        findViewById<Wall>(R.id.wall).cascade()
        listOf(View.SCALE_X, View.SCALE_Y).forEach { ObjectAnimator.ofFloat(count, it, 1f, HOP, 1f).setDuration(HOP_MS).start() }
    }

    fun restart(view: View) {
        startActivity(Hard.start(this))
        finish()
    }

    fun leave(view: View) {
        startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        finish()
    }

    fun share(view: View) {
        val file = File(File(cacheDir, SHARED).apply { mkdirs() }, "hardcore.png")
        file.outputStream().use { picture().compress(Bitmap.CompressFormat.PNG, 100, it) }
        val picture = FileProvider.getUriForFile(this, "$packageName.shared", file)
        val send = Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM, picture).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // Without it the sheet of Android shows no picture
        send.clipData = android.content.ClipData.newRawUri(null, picture)
        startActivity(Intent.createChooser(send, null))
    }

    /** The same, without the keys, for others to see. */
    internal fun picture(): Bitmap {
        val picture = createBitmap(WIDE, HIGH)
        val canvas = Canvas(picture)
        canvas.drawColor(paint(R.attr.ground))
        val words = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = paint(R.attr.ink); textAlign = Paint.Align.CENTER }
        fun write(text: String, font: Int, size: Float, y: Float) {
            words.typeface = runCatching { ResourcesCompat.getFont(this, font) }.getOrNull()
            words.textSize = size
            // In the longest languages too
            words.textSize = size * min(1f, (WIDE - 80) / words.measureText(text))
            canvas.drawText(text, WIDE / 2f, y, words)
        }
        write("${getString(R.string.title)} · ${getString(R.string.hardcore)}", R.font.inter_heavy, 34f, 78f)
        write(title, R.font.inter_heavy, if (total == 0) 120f else 190f, if (total == 0) 250f else 278f)
        write(line, R.font.inter_medium, 34f, 346f)
        canvas.withTranslation(WIDE / 2f, 510f) {
            scale(1.75f, 1.75f)
            Wall.draw(this, this@HardEnd)
        }
        return picture
    }

    private companion object {
        const val SHARED = "shared"
        const val WIDE = 1200
        const val HIGH = 675
        const val UNSCATHED_SP = 64f
        const val HOP = 1.15f
        const val HOP_MS = 400L
    }
}

/** A bar for each level: whole where nobody fell, in as many pieces as needed elsewhere, empty where the level was left. */
class Wall(context: Context, attributes: AttributeSet) : View(context, attributes) {
    private var shown = LEVELS.size.toFloat()

    /** Laid one after the other, from the first level up. */
    fun cascade() {
        if (isCalm) return
        ValueAnimator.ofFloat(0f, LEVELS.size + 1f).apply {
            duration = CASCADE_MS
            startDelay = 300
            interpolator = LinearInterpolator()
            addUpdateListener { shown = it.animatedValue as Float; invalidate() }
            shown = 0f
            start()
        }
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val dp = resources.displayMetrics.density
        setMeasuredDimension((COLUMNS * CELL_WIDE * dp).toInt(), ((LEVELS.size + COLUMNS - 1) / COLUMNS * CELL_HIGH * dp).toInt())
    }

    override fun onDraw(canvas: Canvas) {
        canvas.translate(width / 2f, height / 2f)
        resources.displayMetrics.density.let { canvas.scale(it, it) }
        draw(canvas, context, shown)
    }

    companion object {
        private const val COLUMNS = 10
        private const val CELL_WIDE = 60f
        private const val CELL_HIGH = 11f
        private const val LONG = 52f
        private const val GAP = 4f
        private const val CASCADE_MS = 1_400L
        private val DROPS = floatArrayOf(-0.6f, 1.2f, -1.4f, 0.8f, -0.4f)
        private val TURNS = floatArrayOf(-5.7f, 9.2f, -8f, 11.5f, -6.9f)

        /** Around its middle, the first ones only when asked so. */
        fun draw(canvas: Canvas, context: Context, shown: Float = LEVELS.size.toFloat()) {
            val falls = Hard.falls(context)
            val passed = Hard.passed(context)
            val inks = (0..3).map { heat -> Hardcore.painted(context, heat * Hardcore.HEAT_LEVELS + 1).run { intArrayOf(paint(R.attr.fill), paint(R.attr.track_color), paint(R.attr.line_color)) } }
            val rows = (LEVELS.size + COLUMNS - 1) / COLUMNS
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = 1f }
            LEVELS.forEachIndexed { index, level ->
                if (index >= shown) return
                val (fill, track, line) = inks[Hardcore.heat(index + 1)]
                val isPassed = level.id in passed
                val pieces = ((falls[level.id] ?: 0) + 1).coerceAtMost(5)
                val wide = (LONG - GAP * (pieces - 1)) / pieces
                val round = if (pieces == 1) 3f else 1.5f
                canvas.withTranslation((index % COLUMNS + 0.5f - COLUMNS / 2f) * CELL_WIDE, (index / COLUMNS + 0.5f - rows / 2f) * CELL_HIGH) {
                    for (piece in 0 until pieces) withTranslation(-LONG / 2 + wide / 2 + piece * (wide + GAP), if (pieces == 1) 0f else DROPS[piece]) {
                        // Always the same for the same fall: it is a picture one may look at again
                        if (pieces > 1) rotate(TURNS[(piece + index) % 5])
                        drawRoundRect(-wide / 2, -3f, wide / 2, 3f, round, round, paint.apply { color = if (isPassed) track else fill; style = Paint.Style.FILL })
                        if (isPassed) drawRoundRect(-wide / 2, -3f, wide / 2, 3f, round, round, paint.apply { color = line; style = Paint.Style.STROKE })
                    }
                }
            }
        }
    }
}
