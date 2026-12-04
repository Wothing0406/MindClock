package com.mindclock.app

import android.app.Activity
import android.os.CancellationSignal
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Xử lý đăng nhập Google native trên Android qua Credential Manager (`com.mindclock.app/google_auth`),
 * trả về Google ID Token cho Flutter gửi về backend `/v1/auth/google`.
 */
class GoogleAuthBridgeHandler(private val activity: Activity) {
    private val credentialManager: CredentialManager by lazy {
        CredentialManager.create(activity)
    }
    private val executor = Executors.newSingleThreadExecutor()

    fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != METHOD_SIGN_IN) {
            result.notImplemented()
            return
        }
        val args = call.arguments as? Map<*, *>
        val serverClientId = (args?.get("serverClientId") as? String)?.trim().orEmpty()
        if (serverClientId.isEmpty()) {
            result.error(
                "MISSING_SERVER_CLIENT_ID",
                "Chưa có Google Web Client ID từ máy chủ MindClock để xác thực trên Android.",
                null,
            )
            return
        }
        requestGoogleCredential(serverClientId, allowInteractiveFallback = true, channelResult = result)
    }

    private fun requestGoogleCredential(
        serverClientId: String,
        allowInteractiveFallback: Boolean,
        channelResult: MethodChannel.Result,
    ) {
        val option = if (allowInteractiveFallback) {
            GetGoogleIdOption.Builder()
                .setFilterByAuthorizedAccounts(false)
                .setServerClientId(serverClientId)
                .setAutoSelectEnabled(false)
                .build()
        } else {
            GetSignInWithGoogleOption.Builder(serverClientId).build()
        }

        val request = GetCredentialRequest.Builder()
            .addCredentialOption(option)
            .build()

        credentialManager.getCredentialAsync(
            context = activity,
            request = request,
            cancellationSignal = CancellationSignal(),
            executor = executor,
            callback = object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                override fun onResult(result: GetCredentialResponse) {
                    val cred = result.credential
                    if (cred is CustomCredential &&
                        cred.type == GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
                    ) {
                        try {
                            val googleCred = GoogleIdTokenCredential.createFrom(cred.data)
                            activity.runOnUiThread { channelResult.success(googleCred.idToken) }
                        } catch (e: GoogleIdTokenParsingException) {
                            activity.runOnUiThread {
                                channelResult.error(
                                    "INVALID_GOOGLE_CREDENTIAL",
                                    "Không đọc được mã xác thực Google từ thiết bị.",
                                    e.message,
                                )
                            }
                        }
                    } else {
                        activity.runOnUiThread {
                            channelResult.error(
                                "UNSUPPORTED_CREDENTIAL",
                                "Thiết bị không trả về Google ID Token hợp lệ.",
                                cred.type,
                            )
                        }
                    }
                }

                override fun onError(e: GetCredentialException) {
                    if (e is GetCredentialCancellationException) {
                        activity.runOnUiThread { channelResult.success(null) }
                        return
                    }
                    if (allowInteractiveFallback && e is NoCredentialException) {
                        activity.runOnUiThread {
                            requestGoogleCredential(
                                serverClientId = serverClientId,
                                allowInteractiveFallback = false,
                                channelResult = channelResult,
                            )
                        }
                        return
                    }
                    val messageVi = when (e) {
                        is NoCredentialException ->
                            "Máy chưa đăng nhập tài khoản Google hoặc chưa mở Google Play Services."
                        is GetCredentialProviderConfigurationException ->
                            "Thiếu dịch vụ Google Credential Manager trên thiết bị Android này."
                        else -> {
                            val raw = e.message.orEmpty()
                            if (raw.contains("10:") || raw.contains("DEVELOPER_ERROR") || raw.contains("Caller not configured")) {
                                "Cần gắn SHA-1 của ứng dụng Android (com.mindclock.app) vào Google Cloud / Firebase Console trước khi đăng nhập Google."
                            } else {
                                "Không hoàn tất được xác thực Google trên Android (${e.type})."
                            }
                        }
                    }
                    activity.runOnUiThread {
                        channelResult.error("GOOGLE_AUTH_FAILED", messageVi, e.message)
                    }
                }
            },
        )
    }

    fun dispose() {
        executor.shutdownNow()
    }

    companion object {
        const val CHANNEL_NAME = "com.mindclock.app/google_auth"
        const val METHOD_SIGN_IN = "signInWithGoogle"
    }
}
