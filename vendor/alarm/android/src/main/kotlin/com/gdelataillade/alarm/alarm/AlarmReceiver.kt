package com.gdelataillade.alarm.alarm

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import com.gdelataillade.alarm.models.AlarmSettings
import com.gdelataillade.alarm.services.AlarmScheduler
import com.gdelataillade.alarm.services.AlarmStorage
import com.gdelataillade.alarm.services.NotificationHandler
import com.gdelataillade.alarm.services.SnoozeCoordinator
import java.security.SecureRandom
import java.util.Calendar
import java.util.Date

import io.flutter.Log

class AlarmReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "AlarmReceiver"

        const val ACTION_ALARM_STOP = "com.gdelataillade.alarm.ACTION_STOP"
        const val ACTION_ALARM_SNOOZE = "com.gdelataillade.alarm.ACTION_SNOOZE"
        const val ACTION_ALARM_RESTORE = "com.gdelataillade.alarm.ACTION_RESTORE"
    }

    override fun onReceive(context: Context, intent: Intent) {
        // Stop alarm from the notification stop button or notification dismissal.
        if (intent.action == ACTION_ALARM_STOP) {
            val id = intent.getIntExtra("id", 0)
            if (id == 0) {
                Log.w(TAG, "Ignoring stop command with invalid alarm id 0.")
                return
            }
            Log.d(TAG, "Received stop alarm command from notification, id: $id")

            val service = AlarmService.instance
            if (service != null) {
                service.handleStopAlarmCommand(id)
            } else {
                val storage = AlarmStorage(context)
                val isKnownAlarm = storage.getSavedAlarms().any { it.id == id } ||
                    AlarmService.ringingAlarmIds.contains(id)
                if (!isKnownAlarm) {
                    Log.w(TAG, "Ignoring stop command for unknown alarm id: $id")
                    return
                }
                // The service is not running anymore (e.g. it was killed while
                // the notification lingered). Clean up directly instead of
                // starting the foreground service, which would crash because
                // a stop command never calls startForeground().
                storage.unsaveAlarm(id)
                // The ongoing notification is not owned by a foreground service
                // here, so it must be cancelled explicitly or it lingers.
                NotificationHandler(context).cancelNotification(id)
                AlarmPlugin.alarmTriggerApi?.alarmStopped(id.toLong()) {
                    Log.d(TAG, "Alarm stopped notification for $id processed by Flutter: ${it.isSuccess}")
                }
            }
            return
        }

        // Put the notification back after the user swiped it away, which is what
        // androidStopAlarmOnDismiss = false means: the swipe must not be able to
        // silence the alarm, and it must not be able to take away the controls
        // either. The service decides whether the alarm is still ringing.
        if (intent.action == ACTION_ALARM_RESTORE) {
            val id = intent.getIntExtra("id", 0)
            Log.d(TAG, "Received restore notification command, id: $id")
            if (id != 0) AlarmService.instance?.restoreNotification(id)
            return
        }

        // Defer the alarm from the notification's snooze action.
        if (intent.action == ACTION_ALARM_SNOOZE) {
            val id = intent.getIntExtra("id", 0)
            if (id == 0) {
                Log.w(TAG, "Ignoring snooze command with invalid alarm id 0.")
                return
            }
            Log.d(TAG, "Received snooze alarm command, id: $id")
            // Handled through the coordinator rather than the service, which may
            // have been killed while its notification lingered. Going through
            // AlarmService.instance? here would make the snooze a silent no-op
            // in exactly that case: notification left up, alarm never
            // rescheduled, nothing reported.
            SnoozeCoordinator.snooze(context, id)
            return
        }

        // Start the alarm service to ring the alarm using trusted local storage.
        val alarmId = intent.getIntExtra("id", 0)
        if (alarmId == 0) {
            Log.w(TAG, "Ignoring ring broadcast with missing alarm id.")
            return
        }
        val storedSettings = AlarmStorage(context).getSavedAlarms().firstOrNull { it.id == alarmId }
        if (storedSettings == null) {
            Log.w(TAG, "Ignoring ring broadcast for unstored alarm id: $alarmId")
            return
        }
        scheduleNextYevmiyeOccurrence(context, alarmId, storedSettings)
        val serviceIntent = Intent(context, AlarmService::class.java).apply {
            putExtra("id", alarmId)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Use the alarm id as request code so alarms firing in the same
            // moment never overwrite each other's pending intent extras.
            val pendingIntent = PendingIntent.getForegroundService(
                context,
                alarmId,
                serviceIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            pendingIntent.send()
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }

    /**
     * Re-arm a configured weekly alarm before starting the ringing service.
     * This runs inside Android's receiver, so it does not depend on the Flutter
     * app being open when the alarm fires.
     */
    private fun scheduleNextYevmiyeOccurrence(
        context: Context,
        alarmId: Int,
        current: AlarmSettings,
    ) {
        val preferences = context.getSharedPreferences(
            "yevmiye_recurring_alarms",
            Context.MODE_PRIVATE,
        )
        val parentId = preferences.getInt("parent_for_$alarmId", -1)
        if (parentId < 0 || preferences.getInt("current_$parentId", -1) != alarmId) return

        val repeatDays = preferences.getString("days_$parentId", "")
            .orEmpty()
            .split(',')
            .mapNotNull { it.toIntOrNull() }
            .toSet()
        if (repeatDays.isEmpty()) return

        preferences.edit().putInt("last_ringing_$parentId", alarmId).commit()

        try {
            val nextDate = nextWeekday(current.dateTime, current.dateTime.hours, current.dateTime.minutes, repeatDays)
            val savedIds = AlarmStorage(context).getSavedAlarms().map { it.id }.toSet()
            val random = SecureRandom()
            var nextId: Int
            do {
                nextId = 100_000 + random.nextInt(1_999_900_000)
            } while (nextId == alarmId || savedIds.contains(nextId))

            val next = current.copy(id = nextId, dateTime = nextDate)
            if (!AlarmScheduler.schedule(context, next, requireDurable = true)) return

            preferences.edit()
                .remove("parent_for_$alarmId")
                .putInt("parent_for_$nextId", parentId)
                .putInt("current_$parentId", nextId)
                .apply()
        } catch (error: Exception) {
            Log.e(TAG, "Could not schedule the next weekly wage reminder", error)
        }
    }

    private fun nextWeekday(
        scheduledDate: Date,
        hour: Int,
        minute: Int,
        repeatDays: Set<Int>,
    ): Date {
        val calendar = Calendar.getInstance().apply { time = scheduledDate }
        for (offset in 1..7) {
            val candidate = Calendar.getInstance().apply {
                time = scheduledDate
                add(Calendar.DAY_OF_YEAR, offset)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            // Flutter weekday: Monday=1 ... Sunday=7. Calendar Sunday=1.
            val flutterWeekday = (candidate.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
            if (repeatDays.contains(flutterWeekday) && candidate.after(calendar)) {
                return candidate.time
            }
        }
        return calendar.apply { add(Calendar.DAY_OF_YEAR, 7) }.time
    }
}
