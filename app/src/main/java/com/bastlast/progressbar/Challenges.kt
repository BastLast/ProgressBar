package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Paint
import android.os.Bundle
import android.util.AttributeSet
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.graphics.withTranslation

/** Where who knows all the levels goes next: against the clock, or against oneself. */
class Challenges : Screen(R.layout.activity_challenges) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        findViewById<View>(R.id.card_speedrun).setOnClickListener { startActivity(Intent(this, Speedrun::class.java)) }
        findViewById<View>(R.id.card_hardcore).setOnClickListener { startActivity(Intent(this, HardPage::class.java)) }
    }

    override fun onResume() {
        super.onResume()
        Run.putAside(this)
        findViewById<View>(R.id.card_speedrun).run {
            isEnabled = Run.isUnlocked(context)
            alpha = if (isEnabled) 1f else DIM
        }
        findViewById<TextView>(R.id.speedrun_record).text = Run.record(this)?.let { getString(R.string.run_record, Run.write(it)) } ?: getString(R.string.speedrun_short)
        findViewById<TextView>(R.id.hardcore_record).text = Hard.best(this)?.let { (falls, time) -> getString(R.string.hard_record, falls, Hard.write(time)) } ?: getString(R.string.hard_short)
    }

    private companion object {
        const val DIM = 0.45f
    }
}

/** What each of the two challenges is about: a bar that goes fast, or one in pieces. */
class ChallengeSign(context: Context, attributes: AttributeSet) : View(context, attributes) {
    private val isHard = tag == "hardcore"
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeCap = Paint.Cap.ROUND }
    private val fills = if (isHard) (0..3).map { Hardcore.painted(context, it * Hardcore.HEAT_LEVELS + 1).paint(R.attr.fill) } else listOf(context.paint(R.attr.fill))
    private val line = context.paint(R.attr.line_color)

    override fun onDraw(canvas: Canvas) {
        val dp = resources.displayMetrics.density
        canvas.scale(dp, dp)
        canvas.translate(width / dp / 2 - WIDE / 2, height / dp / 2)
        if (isHard) {
            fills.forEachIndexed { piece, fill ->
                canvas.withTranslation(piece * 62f + 31, DROPS[piece]) {
                    rotate(TURNS[piece])
                    val round = if (piece == 0 || piece == fills.lastIndex) 9f else 3f
                    drawRoundRect(-27f, -9f, 27f, 9f, round, round, paint.apply { color = fill })
                }
            }
            return
        }
        paint.color = line
        paint.strokeWidth = 4f
        canvas.drawLine(24f, -9f, 58f, -9f, paint)
        canvas.drawLine(0f, 0f, 46f, 0f, paint)
        canvas.drawLine(36f, 9f, 58f, 9f, paint)
        canvas.drawRoundRect(70f, -9f, WIDE, 9f, 9f, 9f, paint.apply { color = fills.first() })
    }

    private companion object {
        const val WIDE = 250f
        val DROPS = floatArrayOf(-2f, 4f, -4f, 3f)
        val TURNS = floatArrayOf(-3f, 7f, -6f, 4f)
    }
}

/** A row that shrinks as a whole, rather than squeeze its last one, when a language or a phone leaves too little room. */
class ShrinkingRow(context: Context, attributes: AttributeSet) : LinearLayout(context, attributes) {
    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        super.onMeasure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), heightMeasureSpec)
        val room = MeasureSpec.getSize(widthMeasureSpec)
        val share = if (MeasureSpec.getMode(widthMeasureSpec) == MeasureSpec.UNSPECIFIED || measuredWidth <= room) 1f else room.toFloat() / measuredWidth
        scaleX = share
        scaleY = share
    }
}
