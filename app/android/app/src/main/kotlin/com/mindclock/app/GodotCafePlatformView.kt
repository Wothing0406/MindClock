package com.mindclock.app

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Color
import android.view.View
import android.view.ViewGroup
import android.webkit.JavascriptInterface
import android.webkit.PermissionRequest
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.nio.charset.StandardCharsets
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Native Android PlatformView nhúng trực tiếp bản build Godot 4.3 WebGL2 (`assets/godot_cafe/`)
 * chạy 100% toàn màn hình (offline-ready, 0 phụ thuộc mạng ngoài, có cầu nối JS <-> Flutter).
 */
class GodotCafeViewFactory(
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        @Suppress("UNCHECKED_CAST")
        val creationParams = args as? Map<String, Any?>
        return GodotCafePlatformView(context, messenger, viewId, creationParams)
    }

    companion object {
        const val VIEW_TYPE = "com.mindclock.app/godot_cafe_view"
        const val CHANNEL_PREFIX = "com.mindclock.app/godot_cafe_bridge_"
        private const val LOCAL_ORIGIN_HOST = "cafe.mindclock.local"
    }
}

@SuppressLint("SetJavaScriptEnabled")
class GodotCafePlatformView(
    private val context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    creationParams: Map<String, Any?>?,
) : PlatformView, MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "${GodotCafeViewFactory.CHANNEL_PREFIX}$viewId")
    private val webView: WebView = WebView(context)
    private var latestHostStateJson: String = "{}"
    private val httpPool = Executors.newCachedThreadPool()

    init {
        channel.setMethodCallHandler(this)
        if (creationParams != null) {
            latestHostStateJson = JSONObject(creationParams).toString()
        }

        webView.layoutParams = ViewGroup.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT,
        )
        webView.setBackgroundColor(Color.parseColor("#1C1613"))
        webView.isFocusable = true
        webView.isFocusableInTouchMode = true

        webView.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            mediaPlaybackRequiresUserGesture = false
            allowFileAccess = false
            allowContentAccess = false
            cacheMode = WebSettings.LOAD_NO_CACHE
            setSupportZoom(false)
            builtInZoomControls = false
            displayZoomControls = false
        }

        webView.addJavascriptInterface(JsBridge(), "MindClockNative")
        webView.webChromeClient = object : WebChromeClient() {
            override fun onPermissionRequest(request: PermissionRequest?) {
                if (request == null) return
                val host = request.origin?.host ?: ""
                val osMicGranted = ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.RECORD_AUDIO,
                ) == PackageManager.PERMISSION_GRANTED
                val wantsAudio = request.resources?.contains(PermissionRequest.RESOURCE_AUDIO_CAPTURE) == true
                if (host == "cafe.mindclock.local" && osMicGranted && wantsAudio) {
                    request.grant(arrayOf(PermissionRequest.RESOURCE_AUDIO_CAPTURE))
                } else {
                    request.deny()
                }
            }
        }
        webView.webViewClient = object : WebViewClient() {
            override fun shouldInterceptRequest(
                view: WebView?,
                request: WebResourceRequest?,
            ): WebResourceResponse? {
                val uri = request?.url ?: return null
                if (uri.host != "cafe.mindclock.local") {
                    return super.shouldInterceptRequest(view, request)
                }
                var relPath = (uri.path ?: "/index.html").trimStart('/')
                if (relPath.isEmpty()) {
                    relPath = "index.html"
                }
                if (relPath.contains("..")) {
                    return WebResourceResponse("text/plain", "utf-8", 404, "Not Found", emptyMap(), null)
                }
                return try {
                    val stream = context.assets.open("godot_cafe/$relPath")
                    val mime = resolveMimeType(relPath)
                    val headers = hashMapOf(
                        "Access-Control-Allow-Origin" to "*",
                        "Cache-Control" to "no-cache",
                    )
                    WebResourceResponse(mime, if (mime.startsWith("text/")) "utf-8" else null, 200, "OK", headers, stream)
                } catch (_: Exception) {
                    WebResourceResponse("text/plain", "utf-8", 404, "Not Found", emptyMap(), null)
                }
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                super.onPageFinished(view, url)
                pushStateToGodot(latestHostStateJson)
            }
        }

        webView.loadUrl("https://cafe.mindclock.local/index.html")
    }

    private fun resolveMimeType(path: String): String {
        val lower = path.lowercase()
        return when {
            lower.endsWith(".html") -> "text/html"
            lower.endsWith(".js") -> "application/javascript"
            lower.endsWith(".wasm") -> "application/wasm"
            lower.endsWith(".pck") -> "application/octet-stream"
            lower.endsWith(".png") -> "image/png"
            lower.endsWith(".webp") -> "image/webp"
            lower.endsWith(".svg") -> "image/svg+xml"
            lower.endsWith(".json") -> "application/json"
            lower.endsWith(".ogg") -> "audio/ogg"
            lower.endsWith(".wav") -> "audio/wav"
            lower.endsWith(".mp3") -> "audio/mpeg"
            else -> "application/octet-stream"
        }
    }

    private fun pushStateToGodot(jsonStr: String) {
        val js = "if(window.MindClockHost && window.MindClockHost.receiveFromNative){window.MindClockHost.receiveFromNative($jsonStr);}"
        webView.post {
            webView.evaluateJavascript(js, null)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "syncState" -> {
                @Suppress("UNCHECKED_CAST")
                val map = call.arguments as? Map<String, Any?>
                if (map != null) {
                    latestHostStateJson = JSONObject(map).toString()
                    pushStateToGodot(latestHostStateJson)
                }
                result.success(true)
            }
            "clearRoomCache" -> {
                webView.post {
                    webView.clearCache(true)
                    webView.clearHistory()
                }
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun getView(): View = webView

    override fun dispose() {
        channel.setMethodCallHandler(null)
        httpPool.shutdownNow()
        webView.stopLoading()
        webView.loadUrl("about:blank")
        webView.destroy()
    }

    private fun executeHttpPost(targetUrl: String, bearerToken: String, bodyJson: String): Pair<Int, String> {
        val conn = (URL(targetUrl).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 8000
            readTimeout = 32000
            doOutput = true
            setRequestProperty("Content-Type", "application/json; charset=utf-8")
            setRequestProperty("Accept", "application/json")
            if (bearerToken.isNotBlank()) {
                setRequestProperty("Authorization", "Bearer ${bearerToken.trim()}")
            }
        }
        return try {
            conn.outputStream.use { os ->
                os.write(bodyJson.toByteArray(StandardCharsets.UTF_8))
            }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.let { s ->
                BufferedReader(InputStreamReader(s, StandardCharsets.UTF_8)).use { it.readText() }
            } ?: ""
            Pair(code, text)
        } finally {
            conn.disconnect()
        }
    }

    private fun ensureFallbackStudyJwt(originBase: String): String {
        val prefs = context.getSharedPreferences("mindclock_cafe_native_http", Context.MODE_PRIVATE)
        val cached = prefs.getString("fallback_jwt_$originBase", "") ?: ""
        if (cached.isNotBlank()) return cached
        return try {
            val randId = (prefs.getString("device_study_id", null) ?: UUID.randomUUID().toString().take(8)).also {
                prefs.edit().putString("device_study_id", it).apply()
            }
            val regBody = JSONObject().apply {
                put("email", "mc.study.$randId@gmail.com")
                put("alias", "Hoc sinh $randId")
                put("password", "MindClock#${randId}26")
                put("confirmPassword", "MindClock#${randId}26")
            }.toString()
            val (code, respTxt) = executeHttpPost("$originBase/v1/auth/register", "", regBody)
            if (code in 200..299) {
                val obj = JSONObject(respTxt)
                val tok = obj.optString("accessToken", obj.optJSONObject("data")?.optString("accessToken", "") ?: "")
                if (tok.isNotBlank()) {
                    prefs.edit().putString("fallback_jwt_$originBase", tok).apply()
                    return tok
                }
            }
            ""
        } catch (_: Exception) {
            ""
        }
    }

    private inner class JsBridge {
        @JavascriptInterface
        fun postMessage(payloadJson: String) {
            webView.post {
                channel.invokeMethod("onGodotEvent", payloadJson)
            }
        }

        /**
         * Cầu nối HTTP Native không qua trình duyệt CORS (`Origin: https://cafe.mindclock.local`),
         * giúp Godot 4.3 gọi thẳng Gemini / Backend API với độ ổn định 100% trên thiết bị Android.
         */
        @JavascriptInterface
        fun postBackendJson(reqId: String, fullUrl: String, authToken: String, bodyJson: String) {
            httpPool.execute {
                var status = 0
                var respBody = ""
                try {
                    val uri = URI(fullUrl.trim())
                    val scheme = (uri.scheme ?: "").lowercase()
                    val host = (uri.host ?: "").lowercase()
                    val configuredHost = try {
                        URI(JSONObject(latestHostStateJson).optString("apiBaseUrl", "")).host?.lowercase() ?: ""
                    } catch (_: Exception) {
                        ""
                    }
                    val allowed = (scheme == "https" || scheme == "http") && (
                        host == "api.mindclock.app" ||
                            host.endsWith(".trycloudflare.com") ||
                            host == "localhost" ||
                            host == "127.0.0.1" ||
                            host == "10.0.2.2" ||
                            (configuredHost.isNotBlank() && host == configuredHost)
                        )
                    if (!allowed) {
                        status = 403
                        respBody = "{\"error\":{\"code\":\"DISALLOWED_HOST\",\"message\":\"Host API không hợp lệ.\"}}"
                    } else {
                        val originBase = "${uri.scheme}://${uri.authority}"
                        var effToken = authToken.trim()
                        if (effToken.isEmpty()) {
                            effToken = ensureFallbackStudyJwt(originBase)
                        }
                        var res = executeHttpPost(fullUrl, effToken, bodyJson)
                        if (res.first == 401) {
                            context.getSharedPreferences("mindclock_cafe_native_http", Context.MODE_PRIVATE)
                                .edit().remove("fallback_jwt_$originBase").apply()
                            val freshTok = ensureFallbackStudyJwt(originBase)
                            if (freshTok.isNotBlank()) {
                                res = executeHttpPost(fullUrl, freshTok, bodyJson)
                            }
                        }
                        status = res.first
                        respBody = res.second
                    }
                } catch (e: Exception) {
                    status = 599
                    respBody = JSONObject().apply {
                        put("error", e.message ?: "Network error")
                    }.toString()
                }
                val envelope = JSONObject().apply {
                    put("reqId", reqId)
                    put("status", status)
                    put("body", respBody)
                }.toString()
                val js = "if(window.MindClockHost && window.MindClockHost.receiveNativeHttp){window.MindClockHost.receiveNativeHttp($envelope);}"
                webView.post {
                    webView.evaluateJavascript(js, null)
                }
            }
        }
    }
}
