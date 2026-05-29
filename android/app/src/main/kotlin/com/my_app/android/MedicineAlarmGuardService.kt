package com.flutter_med_reminder.android

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import com.gdelataillade.alarm.api.AlarmApiImpl
import com.gdelataillade.alarm.services.AlarmStorage

/**
 * 运行在独立进程 [:alarm_guard]，避免从最近任务划掉主界面时一并被杀。
 * 划掉时重登记 AlarmManager，并尝试自恢复前台服务。
 */
class MedicineAlarmGuardService : Service() {
    companion object {
        private const val CHANNEL_ID = "medicine_alarm_guard"
        private const val NOTIFICATION_ID = 61001

        @Volatile
        var isRunning: Boolean = false

        fun start(context: Context) {
            val appContext = context.applicationContext
            val intent = Intent(appContext, MedicineAlarmGuardService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    appContext.startForegroundService(intent)
                } else {
                    appContext.startService(intent)
                }
            } catch (_: Exception) {
                // 部分机型后台限制启动 FGS，忽略即可。
            }
        }

        fun stop(context: Context) {
            try {
                context.applicationContext.stopService(
                    Intent(context.applicationContext, MedicineAlarmGuardService::class.java),
                )
            } catch (_: Exception) {
                // ignore
            }
        }

        fun rescheduleStoredAlarms(context: Context) {
            try {
                val storage = AlarmStorage(context.applicationContext)
                val api = AlarmApiImpl(context.applicationContext)
                val now = System.currentTimeMillis()
                for (alarm in storage.getSavedAlarms()) {
                    if (alarm.dateTime.time > now) {
                        api.setAlarm(alarm)
                    }
                }
            } catch (_: Exception) {
                // 进程回收过程中尽力重登记。
            }
        }

        private fun hasPendingAlarms(context: Context): Boolean {
            return try {
                val now = System.currentTimeMillis()
                AlarmStorage(context.applicationContext).getSavedAlarms()
                    .any { it.dateTime.time > now }
            } catch (_: Exception) {
                false
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        createChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        rescheduleStoredAlarms(this)
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        rescheduleStoredAlarms(this)
        MedicineNativeAlarmScheduler.rescheduleAll(this)
        if (hasPendingAlarms(this)) {
            start(applicationContext)
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        isRunning = false
        MedicineNativeAlarmScheduler.rescheduleAll(this)
        if (hasPendingAlarms(this)) {
            start(applicationContext)
        }
        super.onDestroy()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "服药提醒保障",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "保持闹钟在应用被划掉后仍能准时响铃"
            setShowBadge(false)
        }
        val manager = getSystemService(NotificationManager::class.java)
        manager?.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val icon = applicationInfo.icon
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("服药提醒已开启")
            .setContentText("请保持通知与闹钟权限，以确保准时响铃")
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(pendingIntent)
            .build()
    }
}
