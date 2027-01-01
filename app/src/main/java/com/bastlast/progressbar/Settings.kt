package com.bastlast.progressbar

import android.content.Intent
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.view.animation.CycleInterpolator
import android.widget.CompoundButton
import android.widget.EditText
import android.widget.TextView
import androidx.annotation.StringRes
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.widget.doAfterTextChanged
import com.bastlast.progressbar.workshop.Post
import com.bastlast.progressbar.workshop.Workshop

/** Where the player chooses how the game looks: each look is shown as a small level painted with it. */
class Settings : Screen(R.layout.activity_settings) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val looks = findViewById<ViewGroup>(R.id.looks)
        Look.entries.forEachIndexed { index, choice ->
            layoutInflater.inflate(R.layout.look_choice, looks)
            looks.getChildAt(index).apply {
                choice.inflater(this@Settings, PREVIEWED).inflate(R.layout.look_preview, findViewById(R.id.preview))
                findViewById<TextView>(R.id.name).setText(choice.label)
                isSelected = choice == look
                setOnClickListener { choose(choice) }
            }
        }
        findViewById<CompoundButton>(R.id.sound).isChecked = Sounds.isOn(this)
    }

    override fun onResume() {
        super.onResume()
        countTokens()
        // A new try is no longer wrong
        findViewById<EditText>(R.id.code).doAfterTextChanged { countTokens() }
        findViewById<EditText>(R.id.code).setOnEditorActionListener { field, _, _ ->
            val surprise = Surprise.of(field.text.toString())
            if (surprise != null) {
                answer(field, R.string.code)
                surprise(surprise)
                return@setOnEditorActionListener true
            }
            val code = Post.read(field.text.toString())
            if (code != null && TheMail.isHere(this)) {
                answer(field, R.string.code)
                startActivity(Intent(this, Workshop::class.java).putExtra(Workshop.CODE, code))
                return@setOnEditorActionListener true
            }
            when (Tokens.enter(this, field.text.toString())) {
                Tokens.Answer.GOOD -> {
                    countTokens()
                    TheShop.show(this)
                    answer(field, R.string.code_good)
                    play(Sound.TOKEN)
                }
                Tokens.Answer.ALREADY_USED -> answer(field, R.string.code_used)
                Tokens.Answer.WRONG -> {
                    play(Sound.FAIL)
                    findViewById<TextView>(R.id.tokens).setText(R.string.code_wrong)
                    field.animate().translationX(SHAKE_PX).setInterpolator(CycleInterpolator(3f)).setDuration(SHAKE_MS)
                        .withEndAction { field.translationX = 0f }
                }
            }
            true
        }
    }

    private fun surprise(surprise: Surprise) {
        play(Sound.TOKEN)
        when (surprise) {
            Surprise.BANANAS -> addContentView(BananaRain(this), ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            Surprise.CROWNICLES -> veil().let { box ->
                ask(box, R.string.code_crownicles) { openCrownicles(box) }
                box.findViewById<TextView>(R.id.yes).setText(R.string.crownicles_site)
                box.findViewById<TextView>(R.id.no).setText(R.string.back)
            }
        }
    }

    private fun countTokens() {
        findViewById<TextView>(R.id.tokens).text = getString(R.string.tokens, Tokens.left(this))
    }

    private fun answer(field: TextView, @StringRes text: Int) {
        field.text = ""
        field.setHint(text)
        field.clearFocus()
        WindowCompat.getInsetsController(window, field).hide(WindowInsetsCompat.Type.ime())
    }

    private fun choose(choice: Look) {
        if (choice != look) {
            Look.choose(this, choice)
            recreate()
        }
    }

    fun switchSound(view: View) {
        Sounds.turn(this, (view as CompoundButton).isChecked)
        play(Sound.MENU)
    }

    fun leave(view: View) {
        finish()
    }

    private companion object {
        /** The level whose colour the previews wear, which is not that of this screen. */
        const val PREVIEWED = 36
        const val SHAKE_PX = 24f
        const val SHAKE_MS = 280L
    }
}
