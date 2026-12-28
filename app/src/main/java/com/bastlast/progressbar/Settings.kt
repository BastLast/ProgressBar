package com.bastlast.progressbar

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.view.animation.CycleInterpolator
import android.widget.CompoundButton
import android.widget.EditText
import android.widget.TextView
import androidx.annotation.StringRes
import androidx.appcompat.widget.SwitchCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isInvisible
import androidx.core.view.isVisible

/** Where the player chooses how the game looks: each look is shown as a small level painted with it. */
class Settings : Screen(R.layout.activity_settings) {
    /** Google is being asked: the switch waits where the player put it. */
    private var connecting = false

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
        showAchievements()
        findViewById<EditText>(R.id.code).setOnEditorActionListener { field, _, _ ->
            val surprise = Surprise.of(field.text.toString())
            if (surprise != null) {
                answer(field, R.string.code)
                surprise(surprise)
                return@setOnEditorActionListener true
            }
            when (Tokens.enter(this, field.text.toString())) {
                Tokens.Answer.GOOD -> {
                    countTokens()
                    Achievements.send(this)
                    answer(field, R.string.code_good)
                    play(Sound.TOKEN)
                }
                Tokens.Answer.ALREADY_USED -> answer(field, R.string.code_used)
                Tokens.Answer.WRONG -> {
                    play(Sound.FAIL)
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

    private fun showAchievements() {
        val isOn = Achievements.isOn(this)
        findViewById<SwitchCompat>(R.id.play_games).apply {
            isInvisible = !Achievements.canBeOn(this@Settings)
            isChecked = isOn || connecting
        }
        findViewById<View>(R.id.achievements).isVisible = isOn
    }

    fun switchAchievements(view: View) {
        if (!(view as SwitchCompat).isChecked) {
            connecting = false
            Achievements.turnOff(this)
            showAchievements()
            return
        }
        connecting = true
        Achievements.turnOn(this) { connected -> connected(connected) }
    }

    private fun connected(isConnected: Boolean) {
        connecting = false
        if (isDestroyed) {
            return
        }
        showAchievements()
        if (!isConnected) {
            sayGoogleIsSilent()
        }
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
