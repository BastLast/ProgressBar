package com.bastlast.progressbar

import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.TextView
import androidx.core.view.isVisible

/** Where a run starts, goes on after a pause, and shows its time. */
class Speedrun : Screen(R.layout.activity_speedrun) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null && intent.hasExtra(TIME)) {
            celebrate()
        }
    }

    /** A run ends over the screen it was started from. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        celebrate()
    }

    private fun celebrate() = findViewById<View>(R.id.run_title).run {
        play(Sound.ACHIEVEMENT)
        scaleX = 0f
        scaleY = 0f
        animate().scaleX(1f).scaleY(1f).duration = POP_MS
    }

    override fun onResume() {
        super.onResume()
        Run.putAside(this)
        val isUnderWay = Run.isUnderWay(this)
        val isOver = intent.hasExtra(TIME) && !isUnderWay
        val record = Run.record(this)?.let { getString(R.string.run_record, Run.write(it)) }
        findViewById<TextView>(R.id.run_title).text = if (isOver) Run.write(intent.getLongExtra(TIME, 0)) else getString(R.string.speedrun)
        val lines = if (isOver) {
            val passed = intent.getIntExtra(PASSED, 0)
            listOf(
                if (intent.getBooleanExtra(IS_RECORD, false)) getString(R.string.run_new_record) else record,
                if (passed > 0) getString(R.string.run_passed, passed) else null
            )
        } else {
            listOf(getString(R.string.run_rules), record)
        }
        findViewById<TextView>(R.id.run_text).text = lines.filterNotNull().joinToString("\n")
        findViewById<TextView>(R.id.go_on).apply {
            isVisible = isUnderWay
            text = getString(R.string.run_resume, Run.write(Run.elapsed(context)))
        }
        findViewById<View>(R.id.share).isVisible = isOver
        findViewById<TextView>(R.id.start).setText(if (isUnderWay || isOver) R.string.run_restart else R.string.run_go)
    }

    fun share(view: View) =
        ShareCard.ofRun(this, intent.getLongExtra(TIME, 0), Run.levels(this).size, intent.getIntExtra(PASSED, 0), intent.getBooleanExtra(IS_RECORD, false)).send()

    fun start(view: View) = startActivity(Run.start(this))

    fun goOn(view: View) = startActivity(Run.goOn(this))

    fun leave(view: View) {
        startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        finish()
    }

    companion object {
        const val TIME = "time"
        const val PASSED = "passed"
        const val IS_RECORD = "isRecord"
        private const val POP_MS = 320L
    }
}
