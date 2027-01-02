package com.mindclock.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Entrypoint FlutterActivity cho MindClock Android (không dùng Hilt/Compose).
 * Nối `MethodChannel("mindclock/alarm_scheduler")` và `MethodChannel("mindclock/camera_capture")`.
 */
class MainActivity : FlutterActivity() {
    private lateinit var schedulerBridge: AlarmSchedulerBridgeContract
    private lateinit var cameraBridge: CameraBridgeHandler
    private lateinit var studyFocusBridge: StudyFocusBridgeHandler
    private lateinit var mediaPickerBridge: MediaPickerBridgeHandler
    private lateinit var scheduleWidgetBridge: ScheduleWidgetBridgeHandler
    private lateinit var speechBridge: StudySpeechBridgeHandler
    private lateinit var petShareBridge: PetShareBridgeHandler
    private lateinit var googleAuthBridge: GoogleAuthBridgeHandler
    private lateinit var remoteConfigBridge: FirebaseRemoteConfigBridgeHandler
    private var pendingMicPermResult: MethodChannel.Result? = null

    companion object {
        private const val REQ_RECORD_AUDIO = 1044
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                1001,
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        schedulerBridge = AlarmSchedulerImpl(this)
        cameraBridge = CameraBridgeHandler(this)
        studyFocusBridge = StudyFocusBridgeHandler(this)
        mediaPickerBridge = MediaPickerBridgeHandler(this)
        scheduleWidgetBridge = ScheduleWidgetBridgeHandler(this)
        scheduleWidgetBridge.captureIntentAction(intent)
        petShareBridge = PetShareBridgeHandler(this)
        googleAuthBridge = GoogleAuthBridgeHandler(this)
        remoteConfigBridge = FirebaseRemoteConfigBridgeHandler(this).also { it.initializeAsync() }
        val speechChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mindclock/study_speech")
        speechBridge = StudySpeechBridgeHandler(this, speechChannel)
        speechChannel.setMethodCallHandler { call, result -> speechBridge.handle(call, result) }
        AlarmRingService.ensureNotificationChannel(this)
        TaskReminderReceiver.ensureChannel(this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AlarmSchedulerBridgeContract.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CameraBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            if (call.method == "captureHandwrittenPhoto") {
                cameraBridge.handleCaptureRequest(result)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            StudyFocusBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            studyFocusBridge.handleMethodCall(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MediaPickerBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            mediaPickerBridge.handleMethodCall(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ScheduleWidgetBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            scheduleWidgetBridge.handleMethodCall(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PetShareBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            petShareBridge.handle(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GoogleAuthBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            googleAuthBridge.handleMethodCall(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FirebaseRemoteConfigBridgeHandler.CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            remoteConfigBridge.handleMethodCall(call, result)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mindclock.app/app_links",
        ).setMethodCallHandler { call, result ->
            if (call.method == "openExternalUrl") {
                val url = (call.argument<String>("url") ?: "").trim()
                if (url.startsWith("https://") || url.startsWith("http://")) {
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                } else {
                    result.success(false)
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mindclock.app/mic_permission",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkRecordAudio" -> {
                    val granted = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.RECORD_AUDIO,
                    ) == PackageManager.PERMISSION_GRANTED
                    result.success(granted)
                }
                "requestRecordAudio" -> {
                    val alreadyGranted = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.RECORD_AUDIO,
                    ) == PackageManager.PERMISSION_GRANTED
                    if (alreadyGranted) {
                        result.success(true)
                    } else if (pendingMicPermResult != null) {
                        result.success(false)
                    } else {
                        pendingMicPermResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.RECORD_AUDIO),
                            REQ_RECORD_AUDIO,
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }

        flutterEngine
            .platformViewsController
            .registry
            .registerViewFactory(
                GodotCafeViewFactory.VIEW_TYPE,
                GodotCafeViewFactory(flutterEngine.dartExecutor.binaryMessenger),
            )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == REQ_RECORD_AUDIO) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingMicPermResult?.success(granted)
            pendingMicPermResult = null
            return
        }
        if (::cameraBridge.isInitialized &&
            cameraBridge.onRequestPermissionsResult(requestCode, grantResults)
        ) {
            return
        }
        if (::studyFocusBridge.isInitialized &&
            studyFocusBridge.onRequestPermissionsResult(requestCode, grantResults)
        ) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (::speechBridge.isInitialized && speechBridge.onActivityResult(requestCode, resultCode, data)) return
        if (::cameraBridge.isInitialized &&
            cameraBridge.onActivityResult(requestCode, resultCode, data)
        ) {
            return
        }
        if (::mediaPickerBridge.isInitialized &&
            mediaPickerBridge.onActivityResult(requestCode, resultCode, data)
        ) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (::scheduleWidgetBridge.isInitialized) {
            scheduleWidgetBridge.captureIntentAction(intent)
        }
    }

    override fun onResume() {
        super.onResume()
        if (::speechBridge.isInitialized) speechBridge.setForeground(true)
    }

    override fun onPause() {
        if (::speechBridge.isInitialized) speechBridge.setForeground(false)
        super.onPause()
    }

    override fun onDestroy() {
        val activeRing = NativeAlarmStore(this).getActiveRingPayload()
        if (activeRing != null && activeRing.mode == NativeAlarmRecord.MODE_CHALLENGE) {
            AlarmRingService.scheduleReringWatchdogStatic(
                this,
                activeRing.alarmId,
                AlarmRingService.SWIPE_KILL_RERING_DELAY_MS,
            )
        }
        if (::speechBridge.isInitialized) speechBridge.dispose()
        if (::mediaPickerBridge.isInitialized) {
            mediaPickerBridge.stopPreviewAudio()
        }
        if (::googleAuthBridge.isInitialized) {
            googleAuthBridge.dispose()
        }
        super.onDestroy()
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val args = call.arguments as? Map<*, *>
        val requestedVersion = (args?.get("bridgeVersion") as? Number)?.toInt()
        if (requestedVersion != AlarmSchedulerBridgeContract.BRIDGE_VERSION) {
            result.success(
                hashMapOf(
                    "bridgeVersion" to AlarmSchedulerBridgeContract.BRIDGE_VERSION,
                    "status" to AlarmSchedulerBridgeContract.STATUS_OS_FAILED,
                    "errorCode" to AlarmSchedulerBridgeContract.ERROR_UNSUPPORTED_VERSION,
                    "messageVi" to "Phiên bản bridge Android không khớp.",
                )
            )
            return
        }

        @Suppress("UNCHECKED_CAST")
        val typedArgs = (args as? Map<String, Any>) ?: emptyMap()

        when (call.method) {
            AlarmSchedulerBridgeContract.METHOD_CHECK_CAPABILITIES ->
                result.success(schedulerBridge.checkCapabilities())

            AlarmSchedulerBridgeContract.METHOD_GET_PERMISSIONS ->
                result.success(schedulerBridge.getPermissionStatus())

            AlarmSchedulerBridgeContract.METHOD_SCHEDULE_ALARM ->
                result.success(schedulerBridge.scheduleAlarm(typedArgs))

            AlarmSchedulerBridgeContract.METHOD_CANCEL_ALARM -> {
                val alarmId = typedArgs["alarmId"] as? String ?: ""
                result.success(schedulerBridge.cancelAlarm(alarmId))
            }

            AlarmSchedulerBridgeContract.METHOD_SNOOZE_ALARM ->
                result.success(schedulerBridge.snoozeAlarm(typedArgs))

            AlarmSchedulerBridgeContract.METHOD_EMERGENCY_STOP -> {
                val alarmId = typedArgs["alarmId"] as? String
                result.success(schedulerBridge.emergencyStop(alarmId))
            }

            AlarmSchedulerBridgeContract.METHOD_ARM_CHALLENGE_WATCHDOG -> {
                val alarmId = typedArgs["alarmId"] as? String
                result.success(schedulerBridge.armChallengeWatchdog(alarmId))
            }

            AlarmSchedulerBridgeContract.METHOD_RETRIGGER_CHALLENGE_ALARM -> {
                val alarmId = typedArgs["alarmId"] as? String
                result.success(schedulerBridge.retriggerChallengeAlarm(alarmId))
            }

            AlarmSchedulerBridgeContract.METHOD_OPEN_PERMISSION_SETTINGS -> {
                val action = typedArgs["action"] as? String ?: ""
                result.success(schedulerBridge.openPermissionSettings(action))
            }

            AlarmSchedulerBridgeContract.METHOD_CONSUME_PENDING_RING_LAUNCH ->
                result.success(schedulerBridge.consumePendingRingLaunch())

            else -> result.notImplemented()
        }
    }
}
