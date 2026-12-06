package com.collective.vision.inventory

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec

/**
 * Device-local fallback credential vault. A PIN verifier is encrypted with an
 * Android Keystore AES-GCM key; the PIN itself is never persisted.
 *
 * This proves possession of the enrolled local PIN only. It is not an online
 * account identity and must not be represented as server-authenticated login.
 */
class ManagerPinVault(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("manager_pin_vault", Context.MODE_PRIVATE)

    fun isEnrolled(): Boolean = prefs.contains(KEY_CIPHERTEXT) && prefs.contains(KEY_IV) && prefs.contains(KEY_MANAGER)

    @Synchronized
    fun enroll(managerId: String, pin: CharArray) {
        check(!isEnrolled()) { "A manager PIN is already enrolled. Recovery requires administrator verification." }
        val identity = managerId.trim()
        require(identity.isNotEmpty()) { "Manager identifier is required." }
        require(pin.size >= 6 && pin.all(Char::isDigit)) { "Use a PIN with at least six digits." }
        val salt = ByteArray(16).also(SecureRandom()::nextBytes)
        val verifier = derive(pin, salt)
        val payload = salt + verifier
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val encrypted = cipher.doFinal(payload)
        check(prefs.edit()
            .putString(KEY_MANAGER, identity)
            .putString(KEY_IV, Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            .putString(KEY_CIPHERTEXT, Base64.encodeToString(encrypted, Base64.NO_WRAP))
            .putInt(KEY_FAILURES, 0)
            .putLong(KEY_LOCK_UNTIL, 0L)
            .commit()) { "Manager PIN could not be saved." }
        pin.fill('\u0000')
        verifier.fill(0)
        payload.fill(0)
    }

    @Synchronized
    fun verify(pin: CharArray, nowMillis: Long = System.currentTimeMillis()): String? {
        try {
            if (!isEnrolled()) return null
            if (nowMillis < prefs.getLong(KEY_LOCK_UNTIL, 0L)) return null
            if (pin.size < 6 || !pin.all(Char::isDigit)) return failedAttempt(nowMillis)
            val iv = Base64.decode(prefs.getString(KEY_IV, null), Base64.NO_WRAP)
            val encrypted = Base64.decode(prefs.getString(KEY_CIPHERTEXT, null), Base64.NO_WRAP)
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
            val payload = cipher.doFinal(encrypted)
            if (payload.size != 48) return failedAttempt(nowMillis)
            val salt = payload.copyOfRange(0, 16)
            val expected = payload.copyOfRange(16, 48)
            val actual = derive(pin, salt)
            val valid = java.security.MessageDigest.isEqual(expected, actual)
            expected.fill(0)
            actual.fill(0)
            payload.fill(0)
            if (!valid) return failedAttempt(nowMillis)
            prefs.edit().putInt(KEY_FAILURES, 0).putLong(KEY_LOCK_UNTIL, 0L).apply()
            return prefs.getString(KEY_MANAGER, null)
        } catch (_: Exception) {
            return null
        } finally {
            pin.fill('\u0000')
        }
    }

    private fun failedAttempt(nowMillis: Long): String? {
        val failures = prefs.getInt(KEY_FAILURES, 0) + 1
        val lockedUntil = if (failures >= MAX_FAILURES) nowMillis + LOCKOUT_MILLIS else 0L
        prefs.edit().putInt(KEY_FAILURES, if (failures >= MAX_FAILURES) 0 else failures)
            .putLong(KEY_LOCK_UNTIL, lockedUntil).apply()
        return null
    }

    private fun derive(pin: CharArray, salt: ByteArray): ByteArray {
        val spec = PBEKeySpec(pin, salt, PBKDF2_ITERATIONS, 256)
        return try {
            SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        } finally {
            spec.clearPassword()
        }
    }

    private fun getOrCreateKey(): SecretKey {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (keyStore.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(KeyGenParameterSpec.Builder(
            KEY_ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setRandomizedEncryptionRequired(true)
            .build())
        return generator.generateKey()
    }

    private companion object {
        const val KEY_ALIAS = "collective_manager_pin_v1"
        const val TRANSFORMATION = "AES/GCM/NoPadding"
        const val PBKDF2_ITERATIONS = 210_000
        const val MAX_FAILURES = 5
        const val LOCKOUT_MILLIS = 30_000L
        const val KEY_MANAGER = "manager"
        const val KEY_IV = "iv"
        const val KEY_CIPHERTEXT = "ciphertext"
        const val KEY_FAILURES = "failures"
        const val KEY_LOCK_UNTIL = "lock_until"
    }
}
