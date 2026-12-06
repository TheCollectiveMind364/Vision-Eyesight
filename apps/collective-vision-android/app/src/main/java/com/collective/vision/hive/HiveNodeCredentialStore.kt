package com.collective.vision.hive

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import org.json.JSONObject
import org.bouncycastle.crypto.params.Ed25519PrivateKeyParameters
import org.bouncycastle.crypto.params.Ed25519PublicKeyParameters
import org.bouncycastle.crypto.signers.Ed25519Signer
import java.security.SecureRandom
import java.security.MessageDigest
import java.time.Instant
import java.time.temporal.ChronoUnit
import java.util.UUID
import java.util.Base64 as JavaBase64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

data class HiveNodeCredentials(
    val nodeId: String,
    val bearerToken: String,
)

data class HiveSigningIdentity internal constructor(
    val publicKeyBase64: String,
    internal val privateKeySeed: ByteArray,
)

internal fun canonicalHiveAcknowledgement(acknowledgement: Map<String, String>): ByteArray {
    require("signature" !in acknowledgement) { "Canonical acknowledgement input must be unsigned." }
    val json = acknowledgement.toSortedMap().entries.joinToString(
        separator = ",",
        prefix = "{",
        postfix = "}",
    ) { (key, value) -> "${quoteHiveJsonString(key)}:${quoteHiveJsonString(value)}" }
    return json.toByteArray(Charsets.UTF_8)
}

internal fun signHiveAcknowledgement(
    privateKeySeed: ByteArray,
    acknowledgement: Map<String, String>,
): Map<String, String> {
    require(privateKeySeed.size == 32) { "Ed25519 private key seed must be 32 bytes." }
    val canonical = canonicalHiveAcknowledgement(acknowledgement)
    val signer = Ed25519Signer()
    signer.init(true, Ed25519PrivateKeyParameters(privateKeySeed, 0))
    signer.update(canonical, 0, canonical.size)
    return acknowledgement + ("signature" to JavaBase64.getEncoder().encodeToString(signer.generateSignature()))
}

internal fun verifyHiveAcknowledgement(
    publicKeyBase64: String,
    signedAcknowledgement: Map<String, String>,
): Boolean {
    val signatureText = signedAcknowledgement["signature"] ?: return false
    return try {
        val publicKey = JavaBase64.getDecoder().decode(publicKeyBase64)
        val signature = JavaBase64.getDecoder().decode(signatureText)
        val unsigned = signedAcknowledgement - "signature"
        val canonical = canonicalHiveAcknowledgement(unsigned)
        val verifier = Ed25519Signer()
        verifier.init(false, Ed25519PublicKeyParameters(publicKey, 0))
        verifier.update(canonical, 0, canonical.size)
        verifier.verifySignature(signature)
    } catch (_: Exception) {
        false
    }
}

internal fun canonicalHiveJson(value: Any?): String = when (value) {
    null, JSONObject.NULL -> "null"
    is String -> quoteHiveJsonString(value)
    is Boolean -> value.toString()
    is Number -> value.toString()
    is JSONObject -> {
        val keys = value.keys().asSequence().toList().sorted()
        keys.joinToString(separator = ",", prefix = "{", postfix = "}") { key ->
            "${quoteHiveJsonString(key)}:${canonicalHiveJson(value.get(key))}"
        }
    }
    is org.json.JSONArray -> (0 until value.length()).joinToString(
        separator = ",", prefix = "[", postfix = "]"
    ) { index -> canonicalHiveJson(value.get(index)) }
    else -> throw IllegalArgumentException("Unsupported Hive JSON value.")
}

internal fun hivePayloadSha256(payload: JSONObject): String =
    MessageDigest.getInstance("SHA-256")
        .digest(canonicalHiveJson(payload).toByteArray(Charsets.UTF_8))
        .joinToString("") { "%02x".format(it) }

private fun quoteHiveJsonString(value: String): String = buildString {
    append('"')
    value.forEach { character ->
        when (character) {
            '"' -> append("\\\"")
            '\\' -> append("\\\\")
            '\b' -> append("\\b")
            '\u000C' -> append("\\f")
            '\n' -> append("\\n")
            '\r' -> append("\\r")
            '\t' -> append("\\t")
            else -> if (character.code < 0x20) {
                append("\\u%04x".format(character.code))
            } else {
                append(character)
            }
        }
    }
    append('"')
}

/** Encrypts the node token with an Android Keystore AES-GCM key. */
class HiveNodeCredentialStore(context: Context) {
    private val preferences = context.applicationContext.getSharedPreferences(
        "collective_vision_hive_credentials",
        Context.MODE_PRIVATE,
    )

    fun save(credentials: HiveNodeCredentials) {
        require(credentials.nodeId.isNotBlank()) { "Node ID is required." }
        require(credentials.bearerToken.length >= 32) { "Hive bearer token must be at least 32 characters." }
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val payload = JSONObject()
            .put("node_id", credentials.nodeId)
            .put("bearer_token", credentials.bearerToken)
            .toString()
            .toByteArray(Charsets.UTF_8)
        val encrypted = cipher.doFinal(payload)
        val saved = preferences.edit()
            .putString(KEY_IV, Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            .putString(KEY_DATA, Base64.encodeToString(encrypted, Base64.NO_WRAP))
            .commit()
        check(saved) { "Hive credentials could not be saved durably to device storage." }
    }

    fun load(): HiveNodeCredentials? {
        val ivText = preferences.getString(KEY_IV, null)
        val dataText = preferences.getString(KEY_DATA, null)
        if (ivText == null && dataText == null) return null
        if (ivText == null || dataText == null) {
            throw IllegalStateException("Encrypted Hive credentials are incomplete; refusing to treat them as absent.")
        }
        return try {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(
                Cipher.DECRYPT_MODE,
                getOrCreateKey(),
                GCMParameterSpec(128, Base64.decode(ivText, Base64.NO_WRAP)),
            )
            val clear = cipher.doFinal(Base64.decode(dataText, Base64.NO_WRAP))
            val json = JSONObject(String(clear, Charsets.UTF_8))
            HiveNodeCredentials(
                nodeId = json.getString("node_id"),
                bearerToken = json.getString("bearer_token"),
            )
        } catch (error: Exception) {
            throw IllegalStateException("Saved Hive credentials could not be decrypted safely.", error)
        }
    }

    fun loadOrCreateSigningIdentity(): HiveSigningIdentity {
        val publicText = preferences.getString(KEY_SIGNING_PUBLIC, null)
        val ivText = preferences.getString(KEY_SIGNING_IV, null)
        val dataText = preferences.getString(KEY_SIGNING_DATA, null)
        if (publicText != null && ivText != null && dataText != null) {
            return try {
                val cipher = Cipher.getInstance(TRANSFORMATION)
                cipher.init(
                    Cipher.DECRYPT_MODE,
                    getOrCreateKey(),
                    GCMParameterSpec(128, Base64.decode(ivText, Base64.NO_WRAP)),
                )
                val seed = cipher.doFinal(Base64.decode(dataText, Base64.NO_WRAP))
                require(seed.size == 32) { "Stored Ed25519 key seed is invalid." }
                HiveSigningIdentity(publicText, seed)
            } catch (error: Exception) {
                throw IllegalStateException("Saved Hive signing identity could not be decrypted safely.", error)
            }
        }
        if (publicText != null || ivText != null || dataText != null) {
            throw IllegalStateException("Saved Hive signing identity is incomplete; refusing to replace it.")
        }

        val privateKey = Ed25519PrivateKeyParameters(SecureRandom())
        val seed = privateKey.encoded
        val publicTextNew = Base64.encodeToString(privateKey.generatePublicKey().encoded, Base64.NO_WRAP)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val encrypted = cipher.doFinal(seed)
        val saved = preferences.edit()
            .putString(KEY_SIGNING_PUBLIC, publicTextNew)
            .putString(KEY_SIGNING_IV, Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            .putString(KEY_SIGNING_DATA, Base64.encodeToString(encrypted, Base64.NO_WRAP))
            .commit()
        check(saved) { "Hive signing identity could not be saved durably to device storage." }
        return HiveSigningIdentity(publicTextNew, seed)
    }

    fun createSignedMessageEnvelope(
        senderNodeId: String,
        recipientNodeId: String,
        scope: String,
        payloadSchema: String,
        data: JSONObject,
    ): JSONObject {
        require(senderNodeId.isNotBlank() && recipientNodeId.isNotBlank()) { "Sender and recipient node IDs are required." }
        require(scope.matches(Regex("^[a-z][a-z0-9._:-]{1,63}$"))) { "Hive message scope is invalid." }
        require(payloadSchema.isNotBlank() && payloadSchema.length <= 160) { "Hive payload schema is invalid." }
        val now = Instant.now()
        val payload = JSONObject()
            .put("schema", payloadSchema)
            .put("data", data)
        val envelope = JSONObject()
            .put("protocol_version", "1.0")
            .put("message_id", UUID.randomUUID().toString())
            .put("message_type", "event")
            .put("sender_node_id", senderNodeId)
            .put("recipient_node_id", recipientNodeId)
            .put("created_at", now.toString())
            .put("expires_at", now.plus(5, ChronoUnit.MINUTES).toString())
            .put("correlation_id", UUID.randomUUID().toString())
            .put("policy_revision", 1)
            .put("scope", scope)
            .put("priority", "normal")
            .put("payload_sha256", hivePayloadSha256(payload))
            .put("payload", payload)
        return signMessageEnvelope(envelope)
    }

    fun signMessageEnvelope(envelope: JSONObject): JSONObject {
        require(!envelope.has("signature")) { "Message envelope must be unsigned before signing." }
        val identity = loadOrCreateSigningIdentity()
        val signer = Ed25519Signer()
        signer.init(true, Ed25519PrivateKeyParameters(identity.privateKeySeed, 0))
        val canonical = canonicalHiveJson(envelope).toByteArray(Charsets.UTF_8)
        signer.update(canonical, 0, canonical.size)
        return JSONObject(envelope.toString()).put(
            "signature",
            JavaBase64.getEncoder().encodeToString(signer.generateSignature()),
        )
    }

    @Synchronized
    fun queuedSignedMessages(): List<JSONObject> {
        val ivText = preferences.getString(KEY_OUTBOX_IV, null)
        val dataText = preferences.getString(KEY_OUTBOX_DATA, null)
        if (ivText == null && dataText == null) return emptyList()
        if (ivText == null || dataText == null) {
            throw IllegalStateException("Encrypted Hive outbox is incomplete; refusing to discard pending messages.")
        }
        return try {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(
                Cipher.DECRYPT_MODE,
                getOrCreateKey(),
                GCMParameterSpec(128, Base64.decode(ivText, Base64.NO_WRAP)),
            )
            cipher.updateAAD(OUTBOX_AAD)
            val clear = cipher.doFinal(Base64.decode(dataText, Base64.NO_WRAP))
            val array = org.json.JSONArray(String(clear, Charsets.UTF_8))
            (0 until array.length()).map { array.getJSONObject(it) }
        } catch (error: Exception) {
            throw IllegalStateException("Encrypted Hive outbox could not be opened safely.", error)
        }
    }

    @Synchronized
    fun enqueueSignedMessage(envelope: JSONObject) {
        val messageId = envelope.optString("message_id")
        require(messageId.isNotBlank() && envelope.optString("signature").isNotBlank()) {
            "Only complete signed Hive messages can enter the outbox."
        }
        val queued = queuedSignedMessages()
        val existing = queued.firstOrNull { it.optString("message_id") == messageId }
        if (existing != null) {
            require(canonicalHiveJson(existing) == canonicalHiveJson(envelope)) {
                "Outbox message ID already exists with different content."
            }
            return
        }
        saveOutboxQueue(queued + envelope)
    }

    @Synchronized
    fun removeQueuedMessage(messageId: String) {
        val remaining = queuedSignedMessages().filterNot { it.optString("message_id") == messageId }
        saveOutboxQueue(remaining)
    }

    private fun saveOutboxQueue(messages: List<JSONObject>) {
        if (messages.isEmpty()) {
            val removed = preferences.edit().remove(KEY_OUTBOX_IV).remove(KEY_OUTBOX_DATA).commit()
            check(removed) { "Encrypted Hive outbox could not be cleared from device storage." }
            return
        }
        val payload = org.json.JSONArray().apply {
            messages.forEach { put(it) }
        }.toString().toByteArray(Charsets.UTF_8)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        cipher.updateAAD(OUTBOX_AAD)
        val encrypted = cipher.doFinal(payload)
        val saved = preferences.edit()
            .putString(KEY_OUTBOX_IV, Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            .putString(KEY_OUTBOX_DATA, Base64.encodeToString(encrypted, Base64.NO_WRAP))
            .commit()
        check(saved) { "Encrypted Hive outbox could not be saved to device storage." }
    }

    fun signAcknowledgement(acknowledgement: Map<String, String>): JSONObject {
        val identity = loadOrCreateSigningIdentity()
        val signed = signHiveAcknowledgement(identity.privateKeySeed, acknowledgement)
        return JSONObject().apply {
            signed.forEach { (key, value) -> put(key, value) }
        }
    }

    fun clear() {
        // Remove bearer credentials and queued messages without destroying the
        // device signing identity already registered with the Hive trust store.
        val cleared = preferences.edit()
            .remove(KEY_IV)
            .remove(KEY_DATA)
            .remove(KEY_OUTBOX_IV)
            .remove(KEY_OUTBOX_DATA)
            .commit()
        check(cleared) { "Hive credentials and unsent messages could not be cleared durably." }
    }

    private fun getOrCreateKey(): SecretKey {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        (keyStore.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setRandomizedEncryptionRequired(true)
                .build(),
        )
        return generator.generateKey()
    }

    private companion object {
        const val ANDROID_KEYSTORE = "AndroidKeyStore"
        const val KEY_ALIAS = "collective_vision_hive_credentials"
        const val TRANSFORMATION = "AES/GCM/NoPadding"
        const val KEY_IV = "iv"
        const val KEY_DATA = "ciphertext"
        const val KEY_SIGNING_PUBLIC = "signing_public"
        const val KEY_SIGNING_IV = "signing_iv"
        const val KEY_SIGNING_DATA = "signing_ciphertext"
        const val KEY_OUTBOX_IV = "outbox_iv"
        const val KEY_OUTBOX_DATA = "outbox_ciphertext"
        val OUTBOX_AAD = "collective-vision-hive-outbox-v1".toByteArray(Charsets.UTF_8)
    }
}
