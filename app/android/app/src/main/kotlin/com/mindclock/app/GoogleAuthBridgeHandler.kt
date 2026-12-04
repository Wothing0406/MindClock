package com.mindclock.app

import android.app.Activity
import android.os.CancellationSignal
import android.util.Log
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.ClearCredentialException
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import com.google.firebase.Firebase
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.GoogleAuthProvider
import com.google.firebase.auth.auth
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Xử lý đăng nhập Google native trên Android qua Credential Manager + Firebase Authentication
 * (`com.mindclock.app/google_auth`):
 * 1) Lấy `GoogleIdTokenCredential` từ `CredentialManager` (hỗ trợ cả One Tap lẫn bottom-sheet chọn tài khoản).
 * 2) Quy đổi `GoogleAuthProvider.getCredential(idToken, null)` sang phiên `Firebase.auth.signInWithCredential(...)`
 *    trên Android SDK, rồi trả Google ID Token cho tầng Flutter đồng bộ cùng `/v1/auth/google` & IdentityToolkit.
 * 3) Khi đăng xuất, xóa đồng thời `Firebase.auth.signOut()` và `ClearCredentialStateRequest` để đổi tài khoản mượt.
 */
class GoogleAuthBridgeHandler(private val activity: Activity) {
    private val credentialManager: CredentialManager by lazy {
        CredentialManager.create(activity)
    }
    private val firebaseAuth: FirebaseAuth? by lazy {
        try {
            Firebase.auth
        } catch (t: Throwable) {
            Log.w(TAG, "FirebaseAuth not initialized in current environment: ${t.javaClass.simpleName}")
            null
        }
    }
    private val executor = Executors.newSingleThreadExecutor()

    fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            METHOD_SIGN_IN -> {
                val args = call.arguments as? Map<*, *>
                val requestedId = (args?.get("serverClientId") as? String)?.trim().orEmpty()
                val serverClientId = requestedId.ifEmpty {
                    FirebaseRemoteConfigBridgeHandler.DEFAULT_GOOGLE_WEB_CLIENT_ID
                }
                if (serverClientId.isEmpty()) {
                    result.error(
                        "MISSING_SERVER_CLIENT_ID",
                        "Chưa có Google Web Client ID từ máy chủ MindClock để xác thực trên Android.",
                        null,
                    )
                    return
                }
                requestGoogleCredential(
                    serverClientId = serverClientId,
                    allowInteractiveFallback = true,
                    channelResult = result,
                )
            }

            METHOD_GET_CURRENT_USER -> {
                val user = firebaseAuth?.currentUser
                if (user == null) {
                    result.success(null)
                } else {
                    result.success(
                        hashMapOf(
                            "uid" to user.uid,
                            "email" to user.email,
                            "displayName" to user.displayName,
                            "photoUrl" to user.photoUrl?.toString(),
                            "emailVerified" to user.isEmailVerified,
                        ),
                    )
                }
            }

            METHOD_SIGN_OUT -> {
                try {
                    firebaseAuth?.signOut()
                } catch (_: Throwable) {
                }
                credentialManager.clearCredentialStateAsync(
                    request = ClearCredentialStateRequest(),
                    cancellationSignal = CancellationSignal(),
                    executor = executor,
                    callback = object : CredentialManagerCallback<Void?, ClearCredentialException> {
                        override fun onResult(clearRes: Void?) {
                            activity.runOnUiThread { result.success(true) }
                        }

                        override fun onError(e: ClearCredentialException) {
                            activity.runOnUiThread { result.success(false) }
                        }
                    },
                )
            }

            else -> result.notImplemented()
        }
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
                            signInFirebaseWithGoogleIdToken(googleCred.idToken, channelResult)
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
                    val messageVi = mapCredentialErrorMessageVi(e)
                    activity.runOnUiThread {
                        channelResult.error("GOOGLE_AUTH_FAILED", messageVi, e.message)
                    }
                }
            },
        )
    }

    private fun signInFirebaseWithGoogleIdToken(
        googleIdToken: String,
        channelResult: MethodChannel.Result,
    ) {
        val auth = firebaseAuth
        if (auth == null) {
            activity.runOnUiThread { channelResult.success(googleIdToken) }
            return
        }
        val firebaseCredential = GoogleAuthProvider.getCredential(googleIdToken, null)
        auth.signInWithCredential(firebaseCredential)
            .addOnCompleteListener(activity) { task ->
                if (!task.isSuccessful) {
                    Log.w(
                        TAG,
                        "FirebaseAuth.signInWithCredential warning (${task.exception?.javaClass?.simpleName}); forwarding Google ID token to Flutter gateway.",
                    )
                }
                channelResult.success(googleIdToken)
            }
    }

    fun dispose() {
        executor.shutdownNow()
    }

    companion object {
        private const val TAG = "MindClockGoogleAuth"
        const val CHANNEL_NAME = "com.mindclock.app/google_auth"
        const val METHOD_SIGN_IN = "signInWithGoogle"
        const val METHOD_GET_CURRENT_USER = "getCurrentFirebaseUser"
        const val METHOD_SIGN_OUT = "signOut"

        internal fun mapCredentialErrorMessageVi(e: GetCredentialException): String {
            return when (e) {
                is NoCredentialException ->
                    "Máy chưa đăng nhập tài khoản Google hoặc chưa mở Google Play Services."
                is GetCredentialProviderConfigurationException ->
                    "Thiếu dịch vụ Google Credential Manager trên thiết bị Android này."
                else -> {
                    val raw = e.message.orEmpty()
                    if (raw.contains("10:") ||
                        raw.contains("DEVELOPER_ERROR") ||
                        raw.contains("Caller not configured")
                    ) {
                        "Cần gắn SHA-1 của ứng dụng Android (com.mindclock.app) vào Google Cloud / Firebase Console trước khi đăng nhập Google."
                    } else {
                        "Không hoàn tất được xác thực Google trên Android (${e.type})."
                    }
                }
            }
        }
    }
}
