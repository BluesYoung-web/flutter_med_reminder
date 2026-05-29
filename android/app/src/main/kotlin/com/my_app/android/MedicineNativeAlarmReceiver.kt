package com.flutter_med_reminder.android

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class MedicineNativeAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val scheduleId = intent.getIntExtra("schedule_id", -1)
        if (scheduleId <= 0) return

        val serviceIntent = Intent(context, MedicineRingingService::class.java).apply {
            putExtra("schedule_id", scheduleId)
            putExtra("title", intent.getStringExtra("title") ?: "服药提醒")
            putExtra("body", intent.getStringExtra("body") ?: "")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
