package com.yevmiye.yevmiye_takip

import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val channel = "com.yevmiye/ringtone"
    private var pendingResult: MethodChannel.Result? = null
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    private val pickMusicLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { activityResult ->
        val callback = pendingResult
        pendingResult = null
        if (callback == null) return@registerForActivityResult

        if (activityResult.resultCode != Activity.RESULT_OK) {
            callback.success(null)
            return@registerForActivityResult
        }

        val uri: Uri? = activityResult.data?.data
        if (uri == null) {
            callback.success(null)
            return@registerForActivityResult
        }

        ioExecutor.execute {
            try {
                var name = "Özel Müzik"
                contentResolver.query(
                    uri,
                    arrayOf(MediaStore.Audio.Media.DISPLAY_NAME),
                    null,
                    null,
                    null
                )?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val nameIndex = cursor.getColumnIndex(MediaStore.Audio.Media.DISPLAY_NAME)
                        if (nameIndex != -1) {
                            name = cursor.getString(nameIndex) ?: name
                        }
                    }
                }

                val extension = name.substringAfterLast('.', "audio")
                    .replace(Regex("[^A-Za-z0-9]"), "")
                    .ifBlank { "audio" }
                val directory = File(filesDir, "alarm_sounds").apply { mkdirs() }
                val file = File(directory, "${UUID.randomUUID()}.$extension")
                val inputStream = contentResolver.openInputStream(uri)
                    ?: throw IllegalStateException("Ses dosyası okunamadı")
                inputStream.use { input ->
                    file.outputStream().use { output -> input.copyTo(output) }
                }

                val resultMap = mapOf("path" to file.absolutePath, "name" to name)
                runOnUiThread { callback.success(resultMap) }
            } catch (e: Exception) {
                runOnUiThread { callback.error("ERROR", e.message, null) }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.yevmiye/weekly_alarms").setMethodCallHandler { call, result ->
            val preferences = getSharedPreferences("yevmiye_recurring_alarms", MODE_PRIVATE)
            val parentId = call.argument<Int>("parentId")
            when (call.method) {
                "setWeeklyAlarm" -> {
                    val systemId = call.argument<Int>("systemId")
                    val days = call.argument<List<Int>>("days")
                    if (parentId == null || systemId == null || days.isNullOrEmpty()) {
                        result.error("INVALID_ARGUMENT", "Weekly alarm details are incomplete", null)
                    } else {
                        preferences.edit()
                            .putString("days_$parentId", days.distinct().sorted().joinToString(","))
                            .putInt("current_$parentId", systemId)
                            .putInt("parent_for_$systemId", parentId)
                            .commit()
                        result.success(true)
                    }
                }
                "getWeeklyAlarmSystemId" -> {
                    result.success(if (parentId == null) null else preferences.getInt("current_$parentId", -1).takeIf { it >= 0 })
                }
                "clearWeeklyAlarm" -> {
                    if (parentId == null) {
                        result.success(null)
                    } else {
                        val systemId = preferences.getInt("current_$parentId", -1)
                        val ringingId = preferences.getInt("last_ringing_$parentId", -1)
                        preferences.edit()
                            .remove("days_$parentId")
                            .remove("current_$parentId")
                            .remove("last_ringing_$parentId")
                            .remove("parent_for_$systemId")
                            .commit()
                        result.success(listOf(systemId, ringingId).filter { it >= 0 })
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.yevmiye/alarm_permissions").setMethodCallHandler { call, result ->
            when (call.method) {
                "hasFullScreenIntentPermission" -> {
                    val allowed = Build.VERSION.SDK_INT < 34 ||
                        getSystemService(NotificationManager::class.java).canUseFullScreenIntent()
                    result.success(allowed)
                }
                "openFullScreenIntentSettings" -> {
                    if (Build.VERSION.SDK_INT >= 34) {
                        val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            if (call.method == "pickMusic") {
                if (pendingResult != null) {
                    result.error("BUSY", "Another ringtone selection is already in progress", null)
                    return@setMethodCallHandler
                }
                pendingResult = result
                val intent = Intent(Intent.ACTION_PICK, MediaStore.Audio.Media.EXTERNAL_CONTENT_URI)
                try {
                    pickMusicLauncher.launch(intent)
                } catch (e: Exception) {
                    pendingResult = null
                    result.error("ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        pendingResult = null
        ioExecutor.shutdownNow()
        super.onDestroy()
    }
}
