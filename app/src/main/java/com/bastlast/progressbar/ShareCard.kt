package com.bastlast.progressbar

import android.content.ClipData
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.icu.text.MeasureFormat
import android.icu.util.Measure
import android.icu.util.MeasureUnit
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.core.content.res.ResourcesCompat
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.createBitmap
import androidx.core.graphics.withTranslation
import java.io.File
import java.util.Locale
import kotlin.math.min

/** As 1 h 4 min 5 s, in the language of the game: nobody takes minutes for seconds. */
internal fun spell(time: Long, isToTheMinute: Boolean = false): String {
    val seconds = time / 1_000
    val parts = listOf(seconds / 3_600 to MeasureUnit.HOUR, seconds / 60 % 60 to MeasureUnit.MINUTE, (if (isToTheMinute) 0 else seconds % 60) to MeasureUnit.SECOND)
    val told = parts.filter { it.first > 0 }.ifEmpty { listOf(1L to if (isToTheMinute) MeasureUnit.MINUTE else MeasureUnit.SECOND) }
    // One by one: together they would be joined as in a sentence
    val writer = MeasureFormat.getInstance(Locale.getDefault(), MeasureFormat.FormatWidth.SHORT)
    return told.joinToString(" ") { writer.formatMeasures(Measure(it.first, it.second)) }.replace('\u00a0', ' ').replace('\u202f', ' ')
}

/** What a player is proud of, drawn for others to see and to know where the game is to be had. The same on iPhone. */
internal class ShareCard(private val screen: Screen, private val kind: String?, private val title: String, private val line: String, said: String, private val drawWall: (Canvas) -> Unit) {
    /** What goes with the picture, wherever it is sent. */
    val words = "$said https://$SITE"

    fun send() {
        val file = File(File(screen.cacheDir, "shared").apply { mkdirs() }, "progressbar.png")
        file.outputStream().use { picture().compress(Bitmap.CompressFormat.PNG, 100, it) }
        val picture = FileProvider.getUriForFile(screen, "${screen.packageName}.shared", file)
        val send = Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM, picture).putExtra(Intent.EXTRA_TEXT, words)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // Without it the sheet of Android shows no picture
        send.clipData = ClipData.newRawUri(null, picture)
        screen.startActivity(Intent.createChooser(send, null))
    }

    fun picture(): Bitmap {
        val picture = createBitmap(WIDE, HIGH)
        val canvas = Canvas(picture)
        val ground = screen.paint(R.attr.ground)
        val ink = screen.paint(R.attr.ink)
        val fill = screen.paint(R.attr.fill)
        val onFill = screen.paint(R.attr.on_fill)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        /** Around that height; returns how wide it is. */
        fun write(text: String, font: Int, size: Float, colour: Int, x: Float, y: Float, align: Paint.Align = Paint.Align.CENTER): Float {
            paint.typeface = runCatching { ResourcesCompat.getFont(screen, font) }.getOrNull()
            paint.color = colour
            paint.textAlign = align
            paint.textSize = size
            // In the longest languages too
            paint.textSize = size * min(1f, 1_080 / paint.measureText(text))
            canvas.drawText(text, x, y + paint.textSize * 0.364f, paint)
            return paint.measureText(text)
        }
        canvas.drawColor(ground)
        write(screen.getString(R.string.title), R.font.inter_heavy, 44f, ink, 60f, 62f, Paint.Align.LEFT)
        write(screen.getString(R.string.share_on, "Android"), R.font.inter_medium, 24f, ColorUtils.blendARGB(ground, ink, 0.62f), 60f, 108f, Paint.Align.LEFT)
        if (kind != null) {
            paint.typeface = runCatching { ResourcesCompat.getFont(screen, R.font.inter_heavy) }.getOrNull()
            paint.textSize = 28f
            val wide = paint.measureText(kind) + 44
            canvas.drawRoundRect(1_140 - wide, 46f, 1_140f, 98f, 26f, 26f, paint.apply { color = fill })
            write(kind, R.font.inter_heavy, 28f, onFill, 1_140 - wide / 2, 72f)
        }
        write(title, R.font.inter_heavy, if (title.length < 4) 160f else 130f, ink, 600f, 208f)
        write(line, R.font.inter_medium, 32f, ink, 600f, 312f)
        canvas.withTranslation(600f, 452f) {
            scale(1.8f, 1.76f)
            drawWall(this)
        }
        // Where to get it
        canvas.drawRect(0f, 579f, WIDE.toFloat(), HIGH.toFloat(), paint.apply { color = fill })
        write(SITE, R.font.inter_heavy, 36f, onFill, 60f, 627f, Paint.Align.LEFT)
        var x = 1_140f
        for ((name, logo) in listOf(TheShop.name to TheShop.logo, "App Store" to R.drawable.app_store)) {
            val wide = write(name, R.font.inter_medium, 26f, onFill, x, 627f, Paint.Align.RIGHT)
            if (logo != 0) ContextCompat.getDrawable(screen, logo)?.mutate()?.run {
                setTint(onFill)
                setBounds((x - wide - 47).toInt(), 610, (x - wide - 13).toInt(), 644)
                draw(canvas)
            }
            x -= wide + if (logo != 0) 84 else 46
        }
        return picture
    }

    companion object {
        const val SITE = "progressbar.bastlast.com"
        const val WIDE = 1200
        const val HIGH = 675

        fun ofRun(screen: Screen, time: Long, levels: Int, passed: Int, isRecord: Boolean) = screen.run {
            val line = listOfNotNull(getString(R.string.share_levels, levels), if (passed > 0) getString(R.string.run_passed, passed) else null, if (isRecord) getString(R.string.run_new_record) else null)
            ShareCard(this, "SPEEDRUN", spell(time), line.joinToString(" · "), getString(R.string.share_run, levels, spell(time))) { Wall.drawWhole(it, this) }
        }

        fun ofClimb(screen: Screen, time: Long, levels: Int, total: Int) = screen.run {
            val line = listOfNotNull(if (total == 0) null else getString(R.string.hard_falls), getString(R.string.share_in, levels, Hard.write(time)))
            ShareCard(this, getString(R.string.hardcore), if (total == 0) getString(R.string.hard_none) else total.toString(), line.joinToString(" · "), getString(R.string.share_hard, levels, Hard.write(time), total)) { Wall.draw(it, this) }
        }

        fun ofTheEnd(screen: Screen, levels: Int) = screen.run {
            ShareCard(this, null, "$levels / $levels", getString(R.string.the_end).lines().first(), getString(R.string.share_end, levels)) { Wall.drawWhole(it, this) }
        }
    }
}
