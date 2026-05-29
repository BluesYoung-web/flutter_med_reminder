package com.flutter_med_reminder.android

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.*

class MainActivity: FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        maybeWakeForAlarm()
    }

    override fun onResume() {
        super.onResume()
        maybeWakeForAlarm()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        maybeWakeForAlarm()
    }

    private fun maybeWakeForAlarm() {
        if (AlarmScreenWakeHelper.isAlarmRinging()) {
            AlarmScreenWakeHelper.wakeAndShowOnLockScreen(this)
            return
        }
        // 全屏 Intent 拉起时，原生 AlarmService 可能尚未写入 ringing 状态，短延迟再试一次。
        mainHandler.postDelayed({
            if (AlarmScreenWakeHelper.isAlarmRinging()) {
                AlarmScreenWakeHelper.wakeAndShowOnLockScreen(this)
            }
        }, 400)
    }

    private fun wakeScreenForAlarm() {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
        }
        startActivity(intent)
        AlarmScreenWakeHelper.wakeAndShowOnLockScreen(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nylo.dev/android").setMethodCallHandler { call, result ->
            when (call.method) {
                "drawableToUri" -> {
                    val resourceId = this@MainActivity.resources.getIdentifier(call.arguments as String, "drawable", this@MainActivity.packageName)
                    result.success(resourceToUriString(this@MainActivity.applicationContext, resourceId))
                }
                "getAlarmUri" -> {
                    result.success(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM).toString())
                }
                "canUseFullScreenIntent" -> {
                    result.success(canUseFullScreenIntent())
                }
                "openFullScreenIntentSettings" -> {
                    openFullScreenIntentSettings()
                    result.success(null)
                }
                "canScheduleExactAlarms" -> {
                    result.success(canScheduleExactAlarms())
                }
                "openExactAlarmSettings" -> {
                    openExactAlarmSettings()
                    result.success(null)
                }
                "openNotificationSettings" -> {
                    openNotificationSettings()
                    result.success(null)
                }
                "openAppDetailsSettings" -> {
                    openAppDetailsSettings()
                    result.success(null)
                }
                "startAlarmGuardService" -> {
                    MedicineAlarmGuardService.start(this@MainActivity)
                    result.success(null)
                }
                "stopAlarmGuardService" -> {
                    MedicineAlarmGuardService.stop(this@MainActivity)
                    result.success(null)
                }
                "rescheduleNativeAlarms" -> {
                    MedicineAlarmGuardService.rescheduleStoredAlarms(this@MainActivity)
                    MedicineNativeAlarmScheduler.rescheduleAll(this@MainActivity)
                    result.success(null)
                }
                "wakeScreenForAlarm" -> {
                    wakeScreenForAlarm()
                    result.success(null)
                }
                "syncNativeMedicineAlarms" -> {
                    @Suppress("UNCHECKED_CAST")
                    val raw = call.arguments as? List<Map<String, Any?>> ?: emptyList()
                    val alarms = raw.mapNotNull { map ->
                        val id = (map["id"] as? Number)?.toInt() ?: return@mapNotNull null
                        val triggerAtMs = (map["triggerAtMs"] as? Number)?.toLong() ?: return@mapNotNull null
                        NativeMedicineAlarm(
                            id = id,
                            triggerAtMs = triggerAtMs,
                            title = map["title"] as? String ?: "服药提醒",
                            body = map["body"] as? String ?: "",
                        )
                    }
                    MedicineNativeAlarmStore.replaceAll(this@MainActivity, alarms)
                    MedicineNativeAlarmScheduler.rescheduleAll(this@MainActivity)
                    result.success(null)
                }
                "consumePendingTakenScheduleId" -> {
                    result.success(MedicineNativeAlarmStore.consumePendingTakenScheduleId(this@MainActivity))
                }
                "consumeNativeRingingScheduleId" -> {
                    val scheduleId = call.arguments as? Int ?: 0
                    result.success(
                        MedicineNativeAlarmStore.wasRingingSchedule(
                            this@MainActivity,
                            scheduleId,
                        ),
                    )
                }
                "clearNativeRingingScheduleId" -> {
                    MedicineNativeAlarmStore.clearRingingScheduleId(this@MainActivity)
                    result.success(null)
                }
                "openBatteryOptimizationSettings" -> {
                    openBatteryOptimizationSettings()
                    result.success(null)
                }
                "isIgnoringBatteryOptimizations" -> {
                    result.success(isIgnoringBatteryOptimizations())
                }
                "stopNativeRingingService" -> {
                    val scheduleId = call.arguments as? Int
                    stopNativeRingingService(scheduleId)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            return true
        }
        val notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return notificationManager.canUseFullScreenIntent()
    }

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return true
        }
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return alarmManager.canScheduleExactAlarms()
    }

    private fun safeStart(intent: Intent, fallbackToDetails: Boolean = true) {
        try {
            if (intent.resolveActivity(packageManager) != null) {
                startActivity(intent)
            } else if (fallbackToDetails) {
                openAppDetailsSettingsDirect()
            }
        } catch (_: ActivityNotFoundException) {
            if (fallbackToDetails) {
                openAppDetailsSettingsDirect()
            }
        }
    }

    private fun openAppDetailsSettingsDirect() {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            // ignore
        }
    }

    private fun openAppDetailsSettings() {
        openAppDetailsSettingsDirect()
    }

    private fun openNotificationSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            safeStart(intent)
            return
        }
        openAppDetailsSettings()
    }

    private fun openFullScreenIntentSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            openNotificationSettings()
            return
        }
        val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        safeStart(intent)
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (intent.resolveActivity(packageManager) != null) {
                safeStart(intent)
                return
            }
        }
        openAppDetailsSettings()
    }

    private fun openBatteryOptimizationSettings() {
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        safeStart(intent, fallbackToDetails = true)
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        return powerManager.isIgnoringBatteryOptimizations(packageName)
    }

    private fun stopNativeRingingService(scheduleId: Int?) {
        val intent = Intent(this, MedicineRingingService::class.java)
        stopService(intent)
    }

    private fun resourceToUriString(context: Context, resId: Int): String? {
        return (ContentResolver.SCHEME_ANDROID_RESOURCE + "://"
                + context.resources.getResourcePackageName(resId)
                + "/"
                + context.resources.getResourceTypeName(resId)
                + "/"
                + context.resources.getResourceEntryName(resId))
    }
}
