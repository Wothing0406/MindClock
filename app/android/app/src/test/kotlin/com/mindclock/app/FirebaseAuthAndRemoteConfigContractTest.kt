package com.mindclock.app

import androidx.credentials.exceptions.GetCredentialCustomException
import androidx.credentials.exceptions.NoCredentialException
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class FirebaseAuthAndRemoteConfigContractTest {
    @Test
    fun `google-services json contains com mindclock app SHA-1 and Web Client ID`() {
        val candidates = listOf(
            File("google-services.json"),
            File("app/google-services.json"),
            File("android/app/google-services.json"),
        )
        val gsFile = candidates.firstOrNull { it.exists() }
            ?: throw AssertionError("google-services.json not found from working dir=${File(".").absolutePath}")

        val root = JSONObject(gsFile.readText(Charsets.UTF_8))
        assertEquals("mindclock", root.getJSONObject("project_info").getString("project_id"))

        val clients = root.getJSONArray("client")
        var foundMindClockAndroidApp = false
        var foundSha1 = false
        var foundWebClientId = false

        for (i in 0 until clients.length()) {
            val client = clients.getJSONObject(i)
            val pkg = client.getJSONObject("client_info")
                .getJSONObject("android_client_info")
                .getString("package_name")
            if (pkg == "com.mindclock.app") {
                foundMindClockAndroidApp = true
                val oauthArr = client.getJSONArray("oauth_client")
                for (j in 0 until oauthArr.length()) {
                    val oauth = oauthArr.getJSONObject(j)
                    when (oauth.getInt("client_type")) {
                        1 -> {
                            val hash = oauth.getJSONObject("android_info").getString("certificate_hash")
                            if (hash.equals("fd7ca464739fae2821092524453ed8b4fe203c94", ignoreCase = true)) {
                                foundSha1 = true
                            }
                        }
                        3 -> {
                            if (oauth.getString("client_id") == FirebaseRemoteConfigBridgeHandler.DEFAULT_GOOGLE_WEB_CLIENT_ID) {
                                foundWebClientId = true
                            }
                        }
                    }
                }
            }
        }

        assertTrue("Missing com.mindclock.app entry in google-services.json", foundMindClockAndroidApp)
        assertTrue("Missing registered SHA-1 certificate_hash in google-services.json", foundSha1)
        assertTrue("Missing Web Client ID (client_type 3) in google-services.json", foundWebClientId)
    }

    @Test
    fun `credential error messages guide SHA-1 and missing Google account in Vietnamese`() {
        val noAccountMsg = GoogleAuthBridgeHandler.mapCredentialErrorMessageVi(
            NoCredentialException("No credentials available"),
        )
        assertTrue(noAccountMsg.contains("Google Play Services"))

        val shaErrorMsg = GoogleAuthBridgeHandler.mapCredentialErrorMessageVi(
            GetCredentialCustomException("com.google.Custom", "10: DEVELOPER_ERROR Caller not configured"),
        )
        assertTrue(shaErrorMsg.contains("SHA-1"))
    }

    @Test
    fun `remote config default constants match production MindClock endpoints`() {
        assertEquals(
            "357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com",
            FirebaseRemoteConfigBridgeHandler.DEFAULT_GOOGLE_WEB_CLIENT_ID,
        )
        assertEquals(
            "https://api.ieltsoasis.site",
            FirebaseRemoteConfigBridgeHandler.DEFAULT_API_BASE_URL,
        )
        assertEquals(120L, FirebaseRemoteConfigBridgeHandler.DEFAULT_ALARM_CHALLENGE_SECONDS)
    }
}
