package com.yevmiye.yevmiye_takip

import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextClock
import android.widget.TextView
import androidx.activity.ComponentActivity
import com.gdelataillade.alarm.alarm.AlarmReceiver
import com.gdelataillade.alarm.alarm.AlarmService
import com.gdelataillade.alarm.services.AlarmRingingLiveData

/**
 * Isolated lock-screen alarm presentation activity.
 * Keeps MainActivity off the lock screen so worker/wage PII is never exposed
 * without unlocking the device.
 */
class AlarmActivity : ComponentActivity() {
    private var alarmId: Int = 0
    private var hasSeenRinging: Boolean = false

    private lateinit var titleView: TextView
    private lateinit var bodyView: TextView
    private lateinit var stopButton: Button
    private lateinit var snoozeButton: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        setContentView(buildLayout())
        applyIntent(intent)

        hasSeenRinging = AlarmRingingLiveData.instance.value == true
        AlarmRingingLiveData.instance.observe(this) { isRinging ->
            if (isRinging == true) {
                hasSeenRinging = true
            } else if (hasSeenRinging) {
                finish()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        applyIntent(intent)
    }

    private fun applyIntent(intent: Intent?) {
        if (intent == null) {
            finish()
            return
        }
        alarmId = intent.getIntExtra(AlarmService.EXTRA_ALARM_ID, 0)
        if (alarmId == 0) {
            finish()
            return
        }

        val title = intent.getStringExtra(AlarmService.EXTRA_ALARM_TITLE)?.takeIf { it.isNotBlank() }
            ?: "Yevmiye Takip"
        val body = intent.getStringExtra(AlarmService.EXTRA_ALARM_BODY)?.takeIf { it.isNotBlank() }
            ?: "Yevmiye hatırlatıcısı"
        val stopLabel = intent.getStringExtra(AlarmService.EXTRA_ALARM_STOP_LABEL)?.takeIf { it.isNotBlank() }
            ?: "Durdur"
        val snoozeLabel = intent.getStringExtra(AlarmService.EXTRA_ALARM_SNOOZE_LABEL)?.takeIf { it.isNotBlank() }

        titleView.text = title
        bodyView.text = body
        stopButton.text = stopLabel

        if (snoozeLabel != null) {
            snoozeButton.text = snoozeLabel
            snoozeButton.visibility = android.view.View.VISIBLE
        } else {
            snoozeButton.visibility = android.view.View.GONE
        }
    }

    private fun buildLayout(): LinearLayout {
        val dp = { value: Int ->
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP,
                value.toFloat(),
                resources.displayMetrics
            ).toInt()
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#090A0A"))
            setPadding(dp(28), dp(48), dp(28), dp(48))
        }

        titleView = TextView(this).apply {
            setTextColor(Color.parseColor("#AEB9B0"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        root.addView(titleView)

        val clock = TextClock(this).apply {
            format12Hour = "hh:mm a"
            format24Hour = "HH:mm"
            setTextColor(Color.parseColor("#F5F2EA"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 68f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, dp(24), 0, dp(12))
        }
        root.addView(clock)

        bodyView = TextView(this).apply {
            setTextColor(Color.parseColor("#D5DDD6"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(48))
        }
        root.addView(bodyView)

        val buttonRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        stopButton = Button(this).apply {
            isAllCaps = false
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#B74A3D"))
                cornerRadius = dp(18).toFloat()
            }
            setPadding(dp(24), dp(16), dp(24), dp(16))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(8)
            }
            setOnClickListener {
                sendAlarmAction(AlarmReceiver.ACTION_ALARM_STOP)
            }
        }
        buttonRow.addView(stopButton)

        snoozeButton = Button(this).apply {
            isAllCaps = false
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#D18B28"))
                cornerRadius = dp(18).toFloat()
            }
            setPadding(dp(24), dp(16), dp(24), dp(16))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(8)
            }
            setOnClickListener {
                sendAlarmAction(AlarmReceiver.ACTION_ALARM_SNOOZE)
            }
        }
        buttonRow.addView(snoozeButton)

        root.addView(buttonRow)
        return root
    }

    private fun sendAlarmAction(action: String) {
        if (alarmId != 0) {
            val actionIntent = Intent(this, AlarmReceiver::class.java).apply {
                this.action = action
                putExtra("id", alarmId)
            }
            sendBroadcast(actionIntent)
        }
        finish()
    }
}
