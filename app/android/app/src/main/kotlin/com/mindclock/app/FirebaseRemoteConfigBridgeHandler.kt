package com.mindclock.app

import android.content.Context
import android.util.Log
import com.google.firebase.Firebase
import com.google.firebase.remoteconfig.ConfigUpdate
import com.google.firebase.remoteconfig.ConfigUpdateListener
import com.google.firebase.remoteconfig.FirebaseRemoteConfig
import com.google.firebase.remoteconfig.FirebaseRemoteConfigException
import com.google.firebase.remoteconfig.remoteConfig
import com.google.firebase.remoteconfig.remoteConfigSettings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Quản lý Firebase Remote Config cho Android (`com.mindclock.app/remote_config`).
 * Áp dụng chiến lược non-blocking: nạp giá trị mặc định in-app từ `R.xml.remote_config_defaults`,
 * kích hoạt ngay cấu hình đã cache và fetch bất đồng bộ cho lần mở tiếp theo / real-time update.
 * Tuyệt đối không chặn luồng báo thức local hay Dừng khẩn cấp.
 */
class FirebaseRemoteConfigBridgeHandler(private val context: Context) {
    private var remoteConfig: FirebaseRemoteConfig? = null

    fun initializeAsync() {
        try {
            val rc = Firebase.remoteConfig
            remoteConfig = rc
            val configSettings = remoteConfigSettings {
                minimumFetchIntervalInSeconds = DEFAULT_FETCH_INTERVAL_SECONDS
            }
            rc.setConfigSettingsAsync(configSettings)
            rc.setDefaultsAsync(R.xml.remote_config_defaults)
                .addOnCompleteListener {
                    rc.fetchAndActivate().addOnCompleteListener { task ->
                        if (!task.isSuccessful) {
                            Log.w(TAG, "Remote Config fetch skipped/offline; using in-app defaults.")
                        }
                    }
                }
            rc.addOnConfigUpdateListener(object : ConfigUpdateListener {
                override fun onUpdate(configUpdate: ConfigUpdate) {
                    rc.activate()
                }

                override fun onError(error: FirebaseRemoteConfigException) {
                    Log.w(TAG, "Remote Config realtime listener error code=${error.code}")
                }
            })
        } catch (t: Throwable) {
            Log.w(TAG, "Firebase Remote Config unavailable in current environment: ${t.javaClass.simpleName}")
        }
    }

    fun buildSnapshotMap(): HashMap<String, Any> {
        val rc = remoteConfig
        return hashMapOf(
            KEY_GOOGLE_WEB_CLIENT_ID to (rc?.getString(KEY_GOOGLE_WEB_CLIENT_ID)?.takeIf { it.isNotBlank() }
                ?: DEFAULT_GOOGLE_WEB_CLIENT_ID),
            KEY_API_BASE_URL to (rc?.getString(KEY_API_BASE_URL)?.takeIf { it.isNotBlank() }
                ?: DEFAULT_API_BASE_URL),
            KEY_ENABLE_GOOGLE_SIGN_IN to (rc?.getBoolean(KEY_ENABLE_GOOGLE_SIGN_IN) ?: true),
            KEY_CAFE_LIVE_VOICE_ENABLED to (rc?.getBoolean(KEY_CAFE_LIVE_VOICE_ENABLED) ?: true),
            KEY_MORNING_DECK_PROGRESSIVE_ENABLED to (rc?.getBoolean(KEY_MORNING_DECK_PROGRESSIVE_ENABLED) ?: true),
            KEY_ALARM_CHALLENGE_SECONDS to (rc?.getLong(KEY_ALARM_CHALLENGE_SECONDS) ?: DEFAULT_ALARM_CHALLENGE_SECONDS),
        )
    }

    fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            METHOD_GET_SNAPSHOT -> result.success(buildSnapshotMap())
            METHOD_FETCH_AND_ACTIVATE -> {
                val rc = remoteConfig
                if (rc == null) {
                    result.success(buildSnapshotMap())
                    return
                }
                rc.fetchAndActivate().addOnCompleteListener {
                    result.success(buildSnapshotMap())
                }
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        private const val TAG = "MindClockRemoteConfig"
        const val CHANNEL_NAME = "com.mindclock.app/remote_config"
        const val METHOD_GET_SNAPSHOT = "getSnapshot"
        const val METHOD_FETCH_AND_ACTIVATE = "fetchAndActivate"

        const val KEY_GOOGLE_WEB_CLIENT_ID = "google_web_client_id"
        const val KEY_API_BASE_URL = "api_base_url"
        const val KEY_ENABLE_GOOGLE_SIGN_IN = "enable_google_sign_in"
        const val KEY_CAFE_LIVE_VOICE_ENABLED = "cafe_live_voice_enabled"
        const val KEY_MORNING_DECK_PROGRESSIVE_ENABLED = "morning_deck_progressive_enabled"
        const val KEY_ALARM_CHALLENGE_SECONDS = "alarm_challenge_seconds"

        const val DEFAULT_GOOGLE_WEB_CLIENT_ID =
            "357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com"
        const val DEFAULT_API_BASE_URL = "https://api.ieltsoasis.site"
        const val DEFAULT_ALARM_CHALLENGE_SECONDS = 120L
        const val DEFAULT_FETCH_INTERVAL_SECONDS = 3600L
    }
}
