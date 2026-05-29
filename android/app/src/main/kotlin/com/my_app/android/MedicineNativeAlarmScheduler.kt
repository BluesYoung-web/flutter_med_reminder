package com.flutter_med_reminder.android

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

object MedicineNativeAlarmScheduler {
    fun rescheduleAll(context: Context) {
        val appContext = context.applicationContext
        val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()

        for (alarm in MedicineNativeAlarmStore.getAll(appContext)) {
            val intent = Intent(appContext, MedicineNativeAlarmReceiver::class.java).apply {
                putExtra("schedule_id", alarm.id)
                putExtra("title", alarm.title)
                putExtra("body", alarm.body)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                appContext,
                alarm.id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            if (alarm.triggerAtMs <= now) {
                alarmManager.cancel(pendingIntent)
                continue
            }

            val showIntent = PendingIntent.getActivity(
                appContext,
                alarm.id + 100_000,
                appContext.packageManager.getLaunchIntentForPackage(appContext.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val info = AlarmManager.AlarmClockInfo(alarm.triggerAtMs, showIntent)
            alarmManager.setAlarmClock(info, pendingIntent)
        }
    }
}
