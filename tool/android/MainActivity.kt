package com.swadkajadu.swad_ka_jadu

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.Signature
import java.security.spec.ECGenParameterSpec

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "seva_sangam/admin_biometric"
    private val keyAlias = "seva_sangam_admin_device_key"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getOrCreateKey" -> result.success(getOrCreateKey())
                    "signChallenge" -> {
                        val challenge = call.argument<String>("challenge")
                        if (challenge.isNullOrBlank()) throw IllegalArgumentException("Challenge missing")
                        result.success(signChallenge(challenge))
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("ADMIN_DEVICE_KEY", error.message ?: "Secure device key operation failed", null)
            }
        }
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun getOrCreateKey(): Map<String, Any> {
        val store = keyStore()
        var privateKey = try { store.getKey(keyAlias, null) as? java.security.PrivateKey } catch (_: Exception) { null }
        if (privateKey == null) {
            try { store.deleteEntry(keyAlias) } catch (_: Exception) {}
            val generator = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
            val builder = KeyGenParameterSpec.Builder(
                keyAlias,
                KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY
            )
                .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
                .setDigests(KeyProperties.DIGEST_SHA256)
                .setUserAuthenticationRequired(true)
                .setUserAuthenticationValidityDurationSeconds(30)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                builder.setInvalidatedByBiometricEnrollment(true)
            }
            generator.initialize(builder.build())
            generator.generateKeyPair()
            privateKey = store.getKey(keyAlias, null) as java.security.PrivateKey
        }
        val publicKey = store.getCertificate(keyAlias)?.publicKey
            ?: throw IllegalStateException("Android Keystore public key missing")
        val keyInfo = KeyFactory.getInstance(privateKey.algorithm, "AndroidKeyStore")
            .getKeySpec(privateKey, KeyInfo::class.java)
        val secureHardware = keyInfo.isInsideSecureHardware
        if (!secureHardware) throw IllegalStateException("Hardware-backed Android Keystore is not available on this device")
        return mapOf(
            "publicKeySpki" to Base64.encodeToString(publicKey.encoded, Base64.NO_WRAP),
            "secureHardware" to true
        )
    }

    private fun signChallenge(challenge: String): String {
        val store = keyStore()
        val privateKey = store.getKey(keyAlias, null) as? java.security.PrivateKey
            ?: throw IllegalStateException("Admin device key is not enrolled")
        val signer = Signature.getInstance("SHA256withECDSA")
        signer.initSign(privateKey)
        signer.update(challenge.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(signer.sign(), Base64.NO_WRAP)
    }
}
