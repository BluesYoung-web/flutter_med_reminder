package com.flutter_med_reminder.android

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class MedicineTakeActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != MedicineRingingService.ACTION_TAKEN) return
        val scheduleId = intent.getIntExtra("schedule_id", -1)
        if (scheduleId <= 0) return

        MedicineNativeAlarmStore.setPendingTakenScheduleId(context, scheduleId)
        MedicineNativeAlarmStore.clearRingingScheduleId(context)
        context.stopService(Intent(context, MedicineRingingService::class.java))

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra("schedule_id", scheduleId)
            putExtra("alarm_action", "taken")
        }
        if (launchIntent != null) {
            context.startActivity(launchIntent)
        }
    }
}
