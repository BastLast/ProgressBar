package com.bastlast.progressbar

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.util.AttributeSet
import android.view.View
import android.widget.LinearLayout
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.levels.LEVELS

/** The switch of the menu that turns it to the HARDCORE mode, for who knows all the levels: a flame in its knob. */
class HardSwitch(context: Context, attributes: AttributeSet) : View(context, attributes) {
    private val isOn = Hard.isShown(context)
    private val hot = Hardcore.painted(context, Hard.place(context))
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val flame = (if (isOn) hot else context).getDrawable(R.drawable.flame)?.mutate()?.apply { if (!isOn) setTint(context.paint(R.attr.ink)) }

    override fun onDraw(canvas: Canvas) {
        val dp = resources.displayMetrics.density
        canvas.scale(dp, dp)
        canvas.translate(width / dp / 2, height / dp / 2)
        canvas.drawRoundRect(-32f, -17f, 32f, 17f, 17f, 17f, paint.apply { color = if (isOn) hot.paint(R.attr.fill) else context.paint(R.attr.track_color) })
        canvas.withTranslation(if (isOn) 15f else -15f, 0f) {
            drawCircle(0f, 0f, 14f, paint.apply { color = if (isOn) hot.paint(R.attr.ground) else context.paint(R.attr.ground) })
            flame?.setBounds(-9, -9, 9, 9)
            flame?.draw(this)
        }
    }
}

/** The bar of the menu once in the HARDCORE mode: in pieces, hotter and hotter, lit as far as the climb has got. */
class BrokenBar(context: Context, attributes: AttributeSet) : View(context, attributes) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val track = context.paint(R.attr.track_color)
    private val fills = TURNS.indices.map { Hardcore.painted(context, it * LEVELS.size / TURNS.size + 1).paint(R.attr.fill) }

    /** From 0 to 1. */
    var share = 0f
        set(value) {
            field = value
            invalidate()
        }

    override fun onDraw(canvas: Canvas) {
        val dp = resources.displayMetrics.density
        canvas.scale(dp, dp)
        canvas.translate(width / dp / 2 - 210, height / dp / 2)
        TURNS.forEachIndexed { piece, turn ->
            canvas.withTranslation(piece * 71f + 32, DROPS[piece]) {
                rotate(turn)
                val round = if (piece == 0 || piece == TURNS.lastIndex) 8f else 3f
                drawRoundRect(-32f, -8f, 32f, 8f, round, round, paint.apply { color = track })
                withClip(-32f, -8f, -32 + 64 * (share * TURNS.size - piece).coerceIn(0f, 1f), 8f) {
                    drawRoundRect(-32f, -8f, 32f, 8f, round, round, paint.apply { color = fills[piece] })
                }
            }
        }
    }

    private companion object {
        val DROPS = floatArrayOf(-2f, 4f, -3f, 3f, -4f, 2f)
        val TURNS = floatArrayOf(-3f, 6f, -5f, 3.5f, -6f, 3f)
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
