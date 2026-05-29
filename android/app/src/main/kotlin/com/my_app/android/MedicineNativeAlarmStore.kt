package com.flutter_med_reminder.android

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class NativeMedicineAlarm(
    val id: Int,
    val triggerAtMs: Long,
    val title: String,
    val body: String,
)

object MedicineNativeAlarmStore {
    private const val PREFS = "medicine_native_alarms"
    private const val KEY_ALARMS = "alarms"
    private const val KEY_PENDING_TAKEN_ID = "pending_taken_schedule_id"
    private const val KEY_RINGING_ID = "ringing_schedule_id"
    private const val KEY_RINGING_AT = "ringing_schedule_at"

    fun replaceAll(context: Context, alarms: List<NativeMedicineAlarm>) {
        val array = JSONArray()
        for (alarm in alarms) {
            array.put(
                JSONObject()
                    .put("id", alarm.id)
                    .put("triggerAtMs", alarm.triggerAtMs)
                    .put("title", alarm.title)
                    .put("body", alarm.body),
            )
        }
        context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_ALARMS, array.toString())
            .apply()
    }

    fun getAll(context: Context): List<NativeMedicineAlarm> {
        val raw = context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_ALARMS, null) ?: return emptyList()
        val array = JSONArray(raw)
        val result = mutableListOf<NativeMedicineAlarm>()
        for (i in 0 until array.length()) {
            val item = array.getJSONObject(i)
            result.add(
                NativeMedicineAlarm(
                    id = item.getInt("id"),
                    triggerAtMs = item.getLong("triggerAtMs"),
                    title = item.optString("title", "服药提醒"),
                    body = item.optString("body", ""),
                ),
            )
        }
        return result
    }

    fun setPendingTakenScheduleId(context: Context, scheduleId: Int) {
        context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putInt(KEY_PENDING_TAKEN_ID, scheduleId)
            .apply()
    }

    fun setRingingScheduleId(context: Context, scheduleId: Int) {
        context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putInt(KEY_RINGING_ID, scheduleId)
            .putLong(KEY_RINGING_AT, System.currentTimeMillis())
            .apply()
    }

    fun clearRingingScheduleId(context: Context) {
        context.applicationContext
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_RINGING_ID)
            .remove(KEY_RINGING_AT)
            .apply()
    }

    fun wasRingingSchedule(context: Context, scheduleId: Int): Boolean {
        if (scheduleId <= 0) return false
        val prefs = context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val id = prefs.getInt(KEY_RINGING_ID, -1)
        if (id != scheduleId) return false
        val at = prefs.getLong(KEY_RINGING_AT, 0L)
        if (System.currentTimeMillis() - at > 30 * 60 * 1000L) {
            clearRingingScheduleId(context)
            return false
        }
        clearRingingScheduleId(context)
        return true
    }

    fun consumePendingTakenScheduleId(context: Context): Int? {
        val prefs = context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val id = prefs.getInt(KEY_PENDING_TAKEN_ID, -1)
        if (id <= 0) return null
        prefs.edit().remove(KEY_PENDING_TAKEN_ID).apply()
        return id
    }
}
