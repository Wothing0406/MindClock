package com.mindclock.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import java.io.File

/**
 * ForegroundService (`mediaPlayback`) phát âm thanh kênh báo thức và rung cục bộ.
 * Hỗ trợ `ACTION_EMERGENCY_STOP` để dừng ngay âm/rung và đóng notification
 * mà không cần FlutterEngine hay mạng.
 */
class AlarmRingService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var currentAlarmId: String? = null
    private var previousAlarmVolume: Int? = null
    private var alarmAudioFocusRequest: AudioFocusRequest? = null
    private var legacyAudioFocusGranted: Boolean = false
    private val autoTimeoutHandler = Handler(Looper.getMainLooper())
    private var autoTimeoutRunnable: Runnable? = null
    private var crescendoRunnable: Runnable? = null
    private var ringStartedAtMs: Long = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_EMERGENCY_STOP -> {
                val alarmId = intent.getStringExtra(EXTRA_ALARM_ID) ?: currentAlarmId
                handleEmergencyStop(alarmId)
                return START_NOT_STICKY
            }
            ACTION_AUTO_TIMEOUT -> {
                val alarmId = intent.getStringExtra(EXTRA_ALARM_ID) ?: currentAlarmId
                handleAutoTimeout(alarmId)
                return START_NOT_STICKY
            }
            ACTION_STOP_SOUND_FOR_QUESTION,
            ACTION_LOWER_VOLUME -> {
                val alarmId = intent.getStringExtra(EXTRA_ALARM_ID) ?: currentAlarmId
                handleStopSoundForQuestion(alarmId)
                return START_STICKY
            }
            ACTION_RERING_IF_UNSOLVED -> {
                val alarmId = intent.getStringExtra(EXTRA_ALARM_ID)
                handleReringIfUnsolved(alarmId)
                return START_STICKY
            }
            ACTION_START_RING -> {
                startAlarmRinging(intent)
                return START_STICKY
            }
            else -> {
                stopPlaybackAndForeground()
                stopSelf()
                return START_NOT_STICKY
            }
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        val active = NativeAlarmStore(this).getActiveRingPayload()
        if (active != null && active.mode == NativeAlarmRecord.MODE_CHALLENGE) {
            scheduleReringWatchdogStatic(this, active.alarmId, SWIPE_KILL_RERING_DELAY_MS)
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        cancelAutoTimeout()
        stopPlaybackAndForeground()
        super.onDestroy()
    }

    private fun startAlarmRinging(intent: Intent) {
        val alarmId = intent.getStringExtra(EXTRA_ALARM_ID) ?: "primary_morning"
        val formattedTime = intent.getStringExtra(EXTRA_FORMATTED_TIME) ?: "06:00"
        val mode = intent.getStringExtra(EXTRA_MODE) ?: NativeAlarmRecord.MODE_NORMAL
        val label = intent.getStringExtra(EXTRA_LABEL) ?: "Báo thức buổi sáng"
        val subjectCode = intent.getStringExtra(EXTRA_SUBJECT_CODE)
        val soundEnabled = intent.getBooleanExtra(EXTRA_SOUND_ENABLED, true)
        val vibrateEnabled = intent.getBooleanExtra(EXTRA_VIBRATE_ENABLED, true)
        val soundOption = intent.getStringExtra(EXTRA_SOUND_OPTION) ?: "gentle_dawn"
        val customSoundPath = intent.getStringExtra(EXTRA_CUSTOM_SOUND_PATH)

        currentAlarmId = alarmId
        val payload = RingPayloadRecord(
            alarmId = alarmId,
            formattedTime = formattedTime,
            mode = mode,
            label = label,
            subjectCode = subjectCode,
            triggeredAtEpochMillis = System.currentTimeMillis(),
        )
        NativeAlarmStore(this).setActiveRingPayload(payload)

        ensureNotificationChannel(this)
        val notification = buildAlarmNotification(
            context = this,
            payload = payload,
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        val customExists = !customSoundPath.isNullOrBlank() && File(customSoundPath).isFile
        if (resolveSoundTarget(soundEnabled, soundOption, customSoundPath, customExists) != AlarmSoundTarget.SILENT) {
            startAlarmSound(soundOption, customSoundPath)
        }
        if (vibrateEnabled) {
            startAlarmVibration()
        }
        scheduleAutoTimeout(alarmId)

        // Thử đưa màn hình chuông báo thức lên (trên Android khóa màn hình/bị hạn chế
        // background launch thì fullScreenIntent trong notification sẽ đảm nhiệm).
        val ringUiIntent = buildRingActivityIntent(this, payload)
        try {
            startActivity(ringUiIntent)
        } catch (_: Exception) {
            // Đã có fullScreenIntent trên foreground notification làm dự phòng.
        }
    }

    private fun handleEmergencyStop(alarmId: String?) {
        cancelAutoTimeout()
        cancelReringWatchdogStatic(this)
        val store = NativeAlarmStore(this)
        store.setActiveRingPayload(null)
        store.setPendingRingLaunch(null)
        store.recordLocalAlarmEvent(
            alarmId = alarmId ?: "unknown",
            eventType = "emergency_stop",
            timestampMillis = System.currentTimeMillis(),
        )
        stopPlaybackAndForeground()
        sendBroadcast(Intent(ACTION_RING_STATE_CHANGED).setPackage(packageName))
        stopSelf()
    }

    /**
     * T148: Nếu chuông reo/rung liên tục quá 15 phút (`MAX_CONTINUOUS_RING_MS`) mà người học
     * không mở hoặc không hoàn thành câu hỏi, tự động tắt chuông (0 Chuỗi · 0 EXP).
     */
    private fun handleAutoTimeout(alarmId: String?) {
        cancelAutoTimeout()
        cancelReringWatchdogStatic(this)
        val store = NativeAlarmStore(this)
        store.setActiveRingPayload(null)
        store.setPendingRingLaunch(null)
        store.recordLocalAlarmEvent(
            alarmId = alarmId ?: "unknown",
            eventType = "auto_timeout_15m",
            timestampMillis = System.currentTimeMillis(),
        )
        stopPlaybackAndForeground()
        sendBroadcast(Intent(ACTION_RING_STATE_CHANGED).setPackage(packageName))
        stopSelf()
    }

    private fun scheduleAutoTimeout(alarmId: String) {
        cancelAutoTimeout()
        ringStartedAtMs = System.currentTimeMillis()
        val runnable = Runnable {
            handleAutoTimeout(alarmId)
        }
        autoTimeoutRunnable = runnable
        autoTimeoutHandler.postDelayed(runnable, MAX_CONTINUOUS_RING_MS)
        scheduleCrescendoStep()
    }

    private fun scheduleCrescendoStep() {
        crescendoRunnable?.let { autoTimeoutHandler.removeCallbacks(it) }
        val step = object : Runnable {
            override fun run() {
                val player = mediaPlayer ?: return
                val elapsed = (System.currentTimeMillis() - ringStartedAtMs).coerceAtLeast(0L)
                val gain = computeCrescendoGain(elapsed)
                try {
                    player.setVolume(gain, gain)
                } catch (_: Exception) {
                    return
                }
                if (elapsed < CRESCENDO_DURATION_MS) {
                    autoTimeoutHandler.postDelayed(this, CRESCENDO_STEP_MS)
                }
            }
        }
        crescendoRunnable = step
        autoTimeoutHandler.postDelayed(step, CRESCENDO_STEP_MS)
    }

    private fun cancelAutoTimeout() {
        autoTimeoutRunnable?.let { autoTimeoutHandler.removeCallbacks(it) }
        autoTimeoutRunnable = null
        crescendoRunnable?.let { autoTimeoutHandler.removeCallbacks(it) }
        crescendoRunnable = null
    }

    /**
     * Chế độ Kỷ luật thép (`T130`): khi bấm `Mở câu hỏi`, dừng nhạc & rung cục bộ trong `02:00` (`125s`)
     * nhưng giữ Foreground Service canh gác (`START_STICKY`) + đặt `AlarmManager.setAlarmClock` qua
     * `AlarmFireReceiver`. Nếu vuốt tắt app (`onTaskRemoved`), chuông nổ lại sau `10s`; nếu hết `02:00`
     * chưa giải xong, chuông nổ lại ngay lập tức.
     */
    private fun handleStopSoundForQuestion(alarmId: String?) {
        cancelAutoTimeout()
        val store = NativeAlarmStore(this)
        val active = store.getActiveRingPayload()
        val resolvedId = alarmId ?: active?.alarmId ?: "primary_morning"
        stopSoundOnly()
        stopVibrationOnly()
        if (active != null) {
            val updated = active.markSoundStoppedForReview()
            store.setActiveRingPayload(updated)
            if (active.mode == NativeAlarmRecord.MODE_CHALLENGE) {
                scheduleReringWatchdogStatic(this, resolvedId, QUESTION_SOLVE_WINDOW_MS)
                val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                manager?.notify(NOTIFICATION_ID, buildAlarmNotification(this, updated))
                store.recordLocalAlarmEvent(
                    alarmId = resolvedId,
                    eventType = "sound_stopped_review_active",
                    timestampMillis = System.currentTimeMillis(),
                )
                return
            }
        }
        store.recordLocalAlarmEvent(
            alarmId = resolvedId,
            eventType = "sound_stopped_review_active",
            timestampMillis = System.currentTimeMillis(),
        )
        stopPlaybackAndForeground()
        stopSelf()
    }

    private fun handleReringIfUnsolved(alarmId: String?) {
        val store = NativeAlarmStore(this)
        val active = store.getActiveRingPayload()
        if (active == null) {
            stopSelf()
            return
        }
        if (!alarmId.isNullOrBlank() && active.alarmId != alarmId) {
            stopSelf()
            return
        }
        val record = store.getAlarm(active.alarmId)
        val restartIntent = Intent(this, AlarmRingService::class.java).apply {
            action = ACTION_START_RING
            putExtra(EXTRA_ALARM_ID, active.alarmId)
            putExtra(EXTRA_FORMATTED_TIME, active.formattedTime)
            putExtra(EXTRA_MODE, active.mode)
            putExtra(EXTRA_LABEL, active.label)
            putExtra(EXTRA_SUBJECT_CODE, active.subjectCode)
            putExtra(EXTRA_SOUND_ENABLED, record?.soundEnabled ?: true)
            putExtra(EXTRA_VIBRATE_ENABLED, record?.vibrateEnabled ?: true)
            putExtra(EXTRA_SOUND_OPTION, record?.soundOption ?: "gentle_dawn")
            putExtra(EXTRA_CUSTOM_SOUND_PATH, record?.customSoundPath)
        }
        startAlarmRinging(restartIntent)
    }

    private fun startAlarmSound(soundOption: String, customSoundPath: String? = null) {
        stopSoundOnly()
        val customExists = !customSoundPath.isNullOrBlank() && File(customSoundPath).isFile
        val target = resolveSoundTarget(
            soundEnabled = true,
            soundOption = soundOption,
            customSoundPath = customSoundPath,
            customSoundExists = customExists,
        )
        val primaryUri = resolveSoundUri(target, customSoundPath)
        val bundledFallbackUri = resolveSoundUri(AlarmSoundTarget.BUNDLED_BERMUDA, null)
        val systemFallbackUri = resolveSoundUri(AlarmSoundTarget.SYSTEM_DEFAULT, null)

        ensureSafeAlarmAudioLevelAndFocus()

        if (primaryUri != null && startMediaPlayerLoop(primaryUri)) {
            return
        }
        if (target == AlarmSoundTarget.CUSTOM_LOCAL_FILE &&
            bundledFallbackUri != null &&
            startMediaPlayerLoop(bundledFallbackUri)
        ) {
            return
        }
        if (systemFallbackUri != null && systemFallbackUri != primaryUri) {
            startMediaPlayerLoop(systemFallbackUri)
        }
    }

    private fun resolveSoundUri(target: AlarmSoundTarget, customSoundPath: String?): Uri? {
        return when (target) {
            AlarmSoundTarget.SILENT -> null
            AlarmSoundTarget.CUSTOM_LOCAL_FILE -> {
                if (customSoundPath.isNullOrBlank()) null else Uri.fromFile(File(customSoundPath))
            }
            AlarmSoundTarget.BUNDLED_BERMUDA ->
                Uri.parse("android.resource://$packageName/${R.raw.alarm_bermuda}")
            AlarmSoundTarget.SYSTEM_DEFAULT ->
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }
    }

    private fun startMediaPlayerLoop(alarmUri: Uri): Boolean {
        return try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(this@AlarmRingService, alarmUri)
                val initialGain = computeCrescendoGain(0L)
                setVolume(initialGain, initialGain)
                isLooping = true
                prepare()
                start()
            }
            mediaPlayer = player
            true
        } catch (_: Exception) {
            stopSoundOnly()
            false
        }
    }

    @Suppress("DEPRECATION")
    private fun startAlarmVibration() {
        stopVibrationOnly()
        val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        } ?: return

        vibrator = vib
        val pattern = longArrayOf(0L, 650L, 450L)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            vib.vibrate(pattern, 0)
        }
    }

    private fun stopPlaybackAndForeground() {
        stopSoundOnly()
        stopVibrationOnly()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        manager?.cancel(NOTIFICATION_ID)
    }

    private fun stopSoundOnly() {
        try {
            mediaPlayer?.let { player ->
                if (player.isPlaying) {
                    player.stop()
                }
                player.release()
            }
        } catch (_: Exception) {
            // Bỏ qua lỗi giải phóng player
        } finally {
            mediaPlayer = null
            restoreAlarmAudioLevelAndFocus()
        }
    }

    private fun ensureSafeAlarmAudioLevelAndFocus() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        try {
            val maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            val currentVol = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
            val targetVol = computeMinimumSafeAlarmVolume(currentVol, maxVol)
            if (targetVol > currentVol) {
                if (previousAlarmVolume == null) {
                    previousAlarmVolume = currentVol
                }
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, targetVol, 0)
            }
        } catch (_: Exception) {
            // Tôn trọng thiết bị có policy chặn chỉnh âm lượng
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(attrs)
                    .build()
                alarmAudioFocusRequest = req
                audioManager.requestAudioFocus(req)
            } else {
                @Suppress("DEPRECATION")
                val granted = audioManager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                )
                legacyAudioFocusGranted = granted == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            }
        } catch (_: Exception) {
            // Bỏ qua nếu không xin được audio focus
        }
    }

    private fun restoreAlarmAudioLevelAndFocus() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val savedVol = previousAlarmVolume
        previousAlarmVolume = null
        if (savedVol != null) {
            try {
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, savedVol, 0)
            } catch (_: Exception) {
                // Bỏ qua lỗi khôi phục âm lượng
            }
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                alarmAudioFocusRequest?.let { req ->
                    audioManager.abandonAudioFocusRequest(req)
                }
                alarmAudioFocusRequest = null
            } else if (legacyAudioFocusGranted) {
                @Suppress("DEPRECATION")
                audioManager.abandonAudioFocus(null)
                legacyAudioFocusGranted = false
            }
        } catch (_: Exception) {
            // Bỏ qua lỗi nhả audio focus
        }
    }

    @Suppress("DEPRECATION")
    private fun stopVibrationOnly() {
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
            // Bỏ qua lỗi hủy rung
        } finally {
            vibrator = null
        }
    }

    enum class AlarmSoundTarget {
        SILENT,
        BUNDLED_BERMUDA,
        CUSTOM_LOCAL_FILE,
        SYSTEM_DEFAULT,
    }

    companion object {
        const val SOUND_OPTION_BERMUDA = "bermuda_alarm"
        const val SOUND_OPTION_CUSTOM_LOCAL = "custom_local"
        const val SOUND_OPTION_VIBRATE_ONLY = "vibrate_only"

        const val CHANNEL_ID = "mindclock_alarm_ring_channel"

        /**
         * Đảm bảo mức âm lượng báo thức đạt ít nhất 70% công suất tối đa khi chuông bắt đầu kêu
         * (khôi phục lại mức cũ khi dừng) để tránh vấn nạn âm lượng báo thức bị để quá nhỏ hoặc 0.
         */
        fun computeMinimumSafeAlarmVolume(currentVolume: Int, maxVolume: Int): Int {
            if (maxVolume <= 0) return 0
            val minTarget = ((maxVolume * 70 + 99) / 100).coerceIn(1, maxVolume)
            return if (currentVolume >= minTarget) currentVolume else minTarget
        }

        fun resolveSoundTarget(
            soundEnabled: Boolean,
            soundOption: String,
            customSoundPath: String? = null,
            customSoundExists: Boolean = false,
        ): AlarmSoundTarget {
            if (!soundEnabled || soundOption == SOUND_OPTION_VIBRATE_ONLY) {
                return AlarmSoundTarget.SILENT
            }
            if (soundOption == SOUND_OPTION_CUSTOM_LOCAL &&
                !customSoundPath.isNullOrBlank() &&
                customSoundExists
            ) {
                return AlarmSoundTarget.CUSTOM_LOCAL_FILE
            }
            if (soundOption == SOUND_OPTION_BERMUDA) {
                return AlarmSoundTarget.BUNDLED_BERMUDA
            }
            return AlarmSoundTarget.SYSTEM_DEFAULT
        }
        const val NOTIFICATION_ID = 4109
        const val QUESTION_SOLVE_WINDOW_MS = 125_000L
        const val SWIPE_KILL_RERING_DELAY_MS = 10_000L
        const val MAX_CONTINUOUS_RING_MS = 900_000L
        const val CRESCENDO_DURATION_MS = 60_000L
        const val CRESCENDO_STEP_MS = 2_000L
        const val CRESCENDO_MIN_GAIN = 0.20f

        fun shouldAutoStopAfter(elapsedMs: Long): Boolean = elapsedMs >= MAX_CONTINUOUS_RING_MS

        fun computeCrescendoGain(elapsedMs: Long): Float {
            if (elapsedMs <= 0L) return CRESCENDO_MIN_GAIN
            if (elapsedMs >= CRESCENDO_DURATION_MS) return 1.0f
            val progress = elapsedMs.toFloat() / CRESCENDO_DURATION_MS.toFloat()
            return CRESCENDO_MIN_GAIN + (1.0f - CRESCENDO_MIN_GAIN) * progress
        }

        fun scheduleReringWatchdogStatic(
            context: Context,
            alarmId: String,
            delayMs: Long,
        ) {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val fireIntent = Intent(appCtx, AlarmFireReceiver::class.java).apply {
                action = ACTION_RERING_IF_UNSOLVED
                putExtra(EXTRA_ALARM_ID, alarmId)
                putExtra(AlarmFireReceiver.EXTRA_IS_SNOOZE, true)
            }
            val firePi = PendingIntent.getBroadcast(
                appCtx,
                NOTIFICATION_ID + 7,
                fireIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val showIntent = Intent(appCtx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val showPi = PendingIntent.getActivity(
                appCtx,
                NOTIFICATION_ID + 8,
                showIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val triggerAt = System.currentTimeMillis() + delayMs.coerceAtLeast(3_000L)
            try {
                alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAt, showPi), firePi)
            } catch (_: Exception) {
                try {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, firePi)
                } catch (_: Exception) {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, firePi)
                }
            }
        }

        fun cancelReringWatchdogStatic(context: Context) {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val fireIntent = Intent(appCtx, AlarmFireReceiver::class.java).apply {
                action = ACTION_RERING_IF_UNSOLVED
            }
            val pi = PendingIntent.getBroadcast(
                appCtx,
                NOTIFICATION_ID + 7,
                fireIntent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pi != null) {
                alarmManager.cancel(pi)
                pi.cancel()
            }
        }

        const val ACTION_START_RING = "com.mindclock.app.action.START_RING"
        const val ACTION_STOP_SOUND_FOR_QUESTION = "com.mindclock.app.action.STOP_SOUND_FOR_QUESTION"
        const val ACTION_LOWER_VOLUME = "com.mindclock.app.action.LOWER_VOLUME"
        const val ACTION_RERING_IF_UNSOLVED = "com.mindclock.app.action.RERING_IF_UNSOLVED"
        const val ACTION_EMERGENCY_STOP = "com.mindclock.app.action.EMERGENCY_STOP"
        const val ACTION_AUTO_TIMEOUT = "com.mindclock.app.action.AUTO_TIMEOUT"
        const val ACTION_RING_STATE_CHANGED = "com.mindclock.app.action.RING_STATE_CHANGED"

        const val EXTRA_ALARM_ID = "extra_alarm_id"
        const val EXTRA_FORMATTED_TIME = "extra_formatted_time"
        const val EXTRA_MODE = "extra_mode"
        const val EXTRA_LABEL = "extra_label"
        const val EXTRA_SUBJECT_CODE = "extra_subject_code"
        const val EXTRA_SOUND_ENABLED = "extra_sound_enabled"
        const val EXTRA_VIBRATE_ENABLED = "extra_vibrate_enabled"
        const val EXTRA_SOUND_OPTION = "extra_sound_option"
        const val EXTRA_CUSTOM_SOUND_PATH = "extra_custom_sound_path"

        fun ensureNotificationChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing != null) return

            val channel = NotificationChannel(
                CHANNEL_ID,
                context.getString(R.string.alarm_channel_name),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = context.getString(R.string.alarm_channel_desc)
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_PRIVATE
            }
            manager.createNotificationChannel(channel)
        }

        fun buildRingActivityIntent(context: Context, payload: RingPayloadRecord): Intent {
            return Intent(context, AlarmRingActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_ALARM_ID, payload.alarmId)
                putExtra(EXTRA_FORMATTED_TIME, payload.formattedTime)
                putExtra(EXTRA_MODE, payload.mode)
                putExtra(EXTRA_LABEL, payload.label)
                putExtra(EXTRA_SUBJECT_CODE, payload.subjectCode)
            }
        }

        fun buildAlarmNotification(context: Context, payload: RingPayloadRecord): Notification {
            ensureNotificationChannel(context)
            val fullScreenIntent = buildRingActivityIntent(context, payload)
            val fullScreenPendingIntent = PendingIntent.getActivity(
                context,
                NOTIFICATION_ID,
                fullScreenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val stopIntent = Intent(context, AlarmRingService::class.java).apply {
                action = ACTION_EMERGENCY_STOP
                putExtra(EXTRA_ALARM_ID, payload.alarmId)
            }
            val stopPendingIntent = PendingIntent.getService(
                context,
                NOTIFICATION_ID + 1,
                stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val isChallenge = payload.mode == NativeAlarmRecord.MODE_CHALLENGE
            val isReviewing = payload.ringState == RingPayloadRecord.STATE_SOUND_STOPPED_REVIEW_ACTIVE
            val modeLabel = if (isChallenge && isReviewing) {
                "Đang giải câu sáng (hạn 02:00) • Tắt app chuông nổ lại sau 10s"
            } else if (isChallenge) {
                "Báo thức Sáng Chính · Giải 1 câu giữ Chuỗi (+30 Xu)"
            } else {
                "Báo thức phụ"
            }
            val actionLabel = if (isChallenge) "Mở câu hỏi (+1 Chuỗi)" else "Tắt chuông"
            val actionIntent = if (isChallenge) fullScreenPendingIntent else stopPendingIntent

            fun newBuilder(): Notification.Builder {
                return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    Notification.Builder(context, CHANNEL_ID)
                } else {
                    @Suppress("DEPRECATION")
                    Notification.Builder(context)
                }
            }

            // Bản hiển thị trung tính trên màn hình khóa (SLEEP-03: không lộ môn học/TKB)
            val publicNotification = newBuilder()
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle(LockScreenPrivacyFormatter.formatPublicNotificationTitle(payload.formattedTime))
                .setContentText(LockScreenPrivacyFormatter.formatPublicNotificationText())
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .addAction(
                    Notification.Action.Builder(
                        null,
                        actionLabel,
                        actionIntent,
                    ).build()
                )
                .build()

            return newBuilder()
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle("${payload.formattedTime} • ${payload.label}")
                .setContentText(modeLabel)
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PRIVATE)
                .setPublicVersion(publicNotification)
                .setOngoing(true)
                .setAutoCancel(false)
                .setFullScreenIntent(fullScreenPendingIntent, true)
                .setContentIntent(fullScreenPendingIntent)
                .addAction(
                    Notification.Action.Builder(
                        null,
                        actionLabel,
                        actionIntent,
                    ).build()
                )
                .build()
        }
    }
}
