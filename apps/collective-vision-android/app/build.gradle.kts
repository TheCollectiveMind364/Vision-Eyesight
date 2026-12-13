import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

val localProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use(::load)
}

val ciDebugKeystorePath = System.getenv("ANDROID_DEBUG_KEYSTORE_PATH")
val ciDebugKeystorePassword = System.getenv("ANDROID_DEBUG_KEYSTORE_PASSWORD")
val ciDebugKeyAlias = System.getenv("ANDROID_DEBUG_KEY_ALIAS")
val ciDebugKeyPassword = System.getenv("ANDROID_DEBUG_KEY_PASSWORD")
val hasStableCiDebugSigning = listOf(
    ciDebugKeystorePath,
    ciDebugKeystorePassword,
    ciDebugKeyAlias,
    ciDebugKeyPassword,
).all { !it.isNullOrBlank() }

android {
    namespace = "com.collective.vision"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.collective.vision"
        minSdk = 31
        targetSdk = 36
        versionCode = 1
        versionName = "0.1.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        buildConfigField("String", "SUPABASE_URL", "\"https://jrdsvofrfvivlimaruru.supabase.co\"")
        val supabaseAnonKey = localProperties.getProperty("SUPABASE_ANON_KEY")
            ?: System.getenv("SUPABASE_ANON_KEY")
            ?: ""
        buildConfigField("String", "SUPABASE_ANON_KEY", "\"${supabaseAnonKey}\"")
        // Meta Developer Mode requires both DAT manifest placeholders to be "0".
        // Registered-app credentials override these defaults through local.properties.
        manifestPlaceholders["mwdat_application_id"] =
            localProperties.getProperty("mwdat_application_id")?.takeIf { it.isNotBlank() } ?: "0"
        manifestPlaceholders["mwdat_client_token"] =
            localProperties.getProperty("mwdat_client_token")?.takeIf { it.isNotBlank() } ?: "0"
    }

    buildFeatures { buildConfig = true }

    signingConfigs {
        if (hasStableCiDebugSigning) {
            create("stableCiDebug") {
                storeFile = file(requireNotNull(ciDebugKeystorePath))
                storePassword = requireNotNull(ciDebugKeystorePassword)
                keyAlias = requireNotNull(ciDebugKeyAlias)
                keyPassword = requireNotNull(ciDebugKeyPassword)
                storeType = "JKS"
            }
        }
    }

    buildTypes {
        debug {
            versionNameSuffix = "-debug"
            // Without repository secrets, use the runner debug key and label APK clean-install-only.
            if (hasStableCiDebugSigning) {
                signingConfig = signingConfigs.getByName("stableCiDebug")
            }
        }
        release { isMinifyEnabled = false }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlin {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
    }
    testOptions { unitTests.isReturnDefaultValues = true }
}

dependencies {
    // CameraX phone-camera source; independent of Meta Wearables registration.
    implementation("androidx.camera:camera-core:1.4.2")
    implementation("androidx.camera:camera-camera2:1.4.2")
    implementation("androidx.camera:camera-lifecycle:1.4.2")
    implementation("androidx.camera:camera-view:1.4.2")
    implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
    implementation("com.google.mlkit:text-recognition:16.0.1")
    // Bundled on-device face detector. Frames are not uploaded and the model is not downloaded.
    implementation("com.google.mlkit:face-detection:16.1.7")
    // Human pin: current stable bundled barcode model. ML Kit release notes dated
    // 2026-12-08 still list 17.3.0 and do not mark it updated. Do not float this.
    implementation("com.google.mlkit:barcode-scanning:17.3.0")
    // Pinned MediaPipe Tasks Vision runtime for the Issue #85 object detector.
    implementation("com.google.mediapipe:tasks-vision:1.2.3")
    implementation(platform("androidx.compose:compose-bom:2026.05.01"))
    implementation("androidx.activity:activity-compose:1.13.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.10.0")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("com.meta.wearable:mwdat-core:1.1.1")
    implementation("com.meta.wearable:mwdat-camera:1.1.1")
    debugImplementation("androidx.compose.ui:ui-tooling")
    testImplementation("junit:junit:4.13.2")
    testImplementation(kotlin("test"))
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test:core-ktx:1.6.1")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
    androidTestImplementation("com.meta.wearable:mwdat-mockdevice:1.1.1")
}
