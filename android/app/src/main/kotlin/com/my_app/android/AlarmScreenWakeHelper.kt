package com.flutter_med_reminder.android

import android.app.KeyguardManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.view.WindowManager
import com.gdelataillade.alarm.alarm.AlarmService

object AlarmScreenWakeHelper {
    fun isAlarmRinging(): Boolean {
        return AlarmService.ringingAlarmIds.isNotEmpty()
    }

    /**
     * 闹钟响铃时点亮屏幕并在锁屏上显示界面（小米等机型需配合全屏 Intent 权限）。
     */
    fun wakeAndShowOnLockScreen(activity: MainActivity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            activity.setShowWhenLocked(true)
            activity.setTurnScreenOn(true)
            val keyguardManager =
                activity.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                keyguardManager.requestDismissKeyguard(activity, null)
            }
        } else {
            @Suppress("DEPRECATION")
            activity.window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            )
        }

        acquireBriefWakeLock(activity.applicationContext)
    }

    private fun acquireBriefWakeLock(context: Context) {
        val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        @Suppress("DEPRECATION")
        val wakeLock = powerManager.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                PowerManager.ACQUIRE_CAUSES_WAKEUP or
                PowerManager.ON_AFTER_RELEASE,
            "med_reminder:alarm_screen_wake",
        )
        try {
            wakeLock.acquire(10_000L)
        } catch (_: Exception) {
            // 部分机型可能拒绝唤醒锁，忽略即可。
        }
    }
}
