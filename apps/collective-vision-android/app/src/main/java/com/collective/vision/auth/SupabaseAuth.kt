package com.collective.vision.auth

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import com.collective.vision.BuildConfig
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

data class SupabaseUser(val id: String, val email: String?)
data class SupabaseSession(
    val accessToken: String,
    val refreshToken: String,
    val expiresAt: Long,
    val user: SupabaseUser,
) {
    fun isExpired(nowSeconds: Long = System.currentTimeMillis() / 1000): Boolean =
        expiresAt <= nowSeconds + 30
}
data class TenantMembership(
    val tenantId: String,
    val role: String,
    val active: Boolean,
    /** Business name from the RLS-visible tenants row; null if not readable. */
    val tenantName: String? = null,
) {
    val displayName: String get() = tenantName ?: "Business ${tenantId.lowercase().take(8)}"
    val roleLabel: String get() = role.replaceFirstChar { it.uppercase() }
}

class SupabaseConfigurationException(message: String) : IllegalStateException(message)
class SupabaseApiException(val status: Int, message: String) : IllegalStateException(message)

/** Native Supabase Auth/PostgREST adapter. Never accepts a tenant role from the caller. */
class SupabaseAuthClient(
    private val baseUrl: String = BuildConfig.SUPABASE_URL,
    private val anonKey: String = BuildConfig.SUPABASE_ANON_KEY,
) {
    init {
        if (!baseUrl.startsWith("https://") || anonKey.isBlank()) {
            throw SupabaseConfigurationException(
                "Online inventory is unavailable: Supabase URL or public client key is not configured."
            )
        }
    }

    suspend fun signIn(email: String, password: CharArray): SupabaseSession = withContext(Dispatchers.IO) {
        require(email.isNotBlank() && password.isNotEmpty()) { "Enter your email and password." }
        val body = JSONObject().put("email", email.trim()).put("password", String(password))
        parseSession(request("POST", "/auth/v1/token?grant_type=password", body))
    }

    suspend fun refresh(session: SupabaseSession): SupabaseSession = withContext(Dispatchers.IO) {
        parseSession(request("POST", "/auth/v1/token?grant_type=refresh_token",
            JSONObject().put("refresh_token", session.refreshToken)))
    }

    suspend fun signOut(session: SupabaseSession) = withContext(Dispatchers.IO) {
        request("POST", "/auth/v1/logout", null, session.accessToken)
        Unit
    }

    companion object {
        /**
         * Only the signed-in user's own rows. RLS also lets members see co-members of their
         * businesses, which must not be mistaken for extra businesses (issue #70).
         */
        fun membershipsPath(userId: String): String =
            "/rest/v1/memberships?select=tenant_id,role,active,tenants(name)&active=eq.true&user_id=eq.${userId.lowercase()}"
    }

    /** Membership rows are returned by RLS for auth.uid(); the app cannot supply a user or role. */
    suspend fun memberships(session: SupabaseSession): List<TenantMembership> = withContext(Dispatchers.IO) {
        val response = request("GET", membershipsPath(session.user.id),
            null, session.accessToken, schema = "inventory")
        val rows = JSONArray(response)
        buildList {
            for (i in 0 until rows.length()) {
                val row = rows.getJSONObject(i)
                val role = row.getString("role")
                require(role in setOf("staff", "manager", "owner")) { "Server returned an unknown membership role." }
                val name = row.optJSONObject("tenants")?.optString("name")?.takeIf { it.isNotBlank() }
                add(TenantMembership(row.getString("tenant_id"), role, row.getBoolean("active"), name))
            }
        }
    }

    private fun parseSession(json: String): SupabaseSession {
        val obj = JSONObject(json)
        val user = obj.getJSONObject("user")
        val expiresAt = obj.optLong("expires_at", 0L).takeIf { it > 0 }
            ?: (System.currentTimeMillis() / 1000 + obj.getLong("expires_in"))
        return SupabaseSession(
            obj.getString("access_token"), obj.getString("refresh_token"), expiresAt,
            SupabaseUser(user.getString("id"), user.optString("email").takeIf { it.isNotBlank() }),
        )
    }

    private fun request(
        method: String, path: String, body: JSONObject?, bearer: String? = null, schema: String? = null
    ): String {
        val connection = (URL(baseUrl.trimEnd('/') + path).openConnection() as HttpURLConnection).apply {
            requestMethod = method
            connectTimeout = 15_000
            readTimeout = 20_000
            setRequestProperty("apikey", anonKey)
            setRequestProperty("Accept", "application/json")
            bearer?.let { setRequestProperty("Authorization", "Bearer $it") }
            schema?.let { setRequestProperty("Accept-Profile", it) }
            if (body != null) {
                doOutput = true
                setRequestProperty("Content-Type", "application/json")
            }
        }
        try {
            if (body != null) connection.outputStream.use {
                it.write(body.toString().toByteArray(StandardCharsets.UTF_8))
            }
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            if (status !in 200..299) {
                val message = runCatching { JSONObject(text).optString("message").ifBlank { text } }.getOrDefault(text)
                throw SupabaseApiException(status, message.ifBlank { "Supabase request failed ($status)." })
            }
            return text
        } finally {
            connection.disconnect()
        }
    }
}

/** AES-GCM encrypted session persistence backed by a non-exportable Android Keystore key. */
class SupabaseSessionVault(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("supabase_session_v1", Context.MODE_PRIVATE)
    private val keyAlias = "collective_supabase_session_v1"

    fun save(session: SupabaseSession) {
        val plain = JSONObject()
            .put("access", session.accessToken).put("refresh", session.refreshToken)
            .put("expires", session.expiresAt).put("userId", session.user.id)
            .put("email", session.user.email).toString().toByteArray(StandardCharsets.UTF_8)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val encrypted = cipher.doFinal(plain)
        val encoded = Base64.encodeToString(cipher.iv, Base64.NO_WRAP) + ":" +
            Base64.encodeToString(encrypted, Base64.NO_WRAP)
        check(prefs.edit().putString("session", encoded).commit()) { "Secure session could not be saved." }
    }

    fun load(): SupabaseSession? {
        val encoded = prefs.getString("session", null) ?: return null
        return try {
            val parts = encoded.split(":", limit = 2)
            require(parts.size == 2)
            val iv = Base64.decode(parts[0], Base64.NO_WRAP)
            val encrypted = Base64.decode(parts[1], Base64.NO_WRAP)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
            val obj = JSONObject(String(cipher.doFinal(encrypted), StandardCharsets.UTF_8))
            SupabaseSession(obj.getString("access"), obj.getString("refresh"), obj.getLong("expires"),
                SupabaseUser(obj.getString("userId"), obj.optString("email").takeIf { it.isNotBlank() }))
        } catch (_: Exception) {
            clear()
            null
        }
    }

    fun clear() { check(prefs.edit().remove("session").commit()) { "Secure session could not be cleared." } }

    private fun getOrCreateKey(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(keyAlias, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(KeyGenParameterSpec.Builder(keyAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setRandomizedEncryptionRequired(true).build())
        return generator.generateKey()
    }
}
