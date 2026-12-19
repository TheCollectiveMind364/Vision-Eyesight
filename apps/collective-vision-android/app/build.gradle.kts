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
        // Open Food Facts User-Agent contact. Read from uncommitted local.properties
        // (OFF_CONTACT=...) or the OFF_CONTACT environment variable. When missing, the
        // placeholder is used. Added 2026-12-16 for the unknown-barcode lookup.
        val offContact = (localProperties.getProperty("OFF_CONTACT")
            ?: System.getenv("OFF_CONTACT"))?.trim()?.takeIf { it.isNotBlank() }
            ?: "set-contact-in-local-config"
        buildConfigField("String", "OFF_CONTACT", "\"" + offContact.replace("\\", "").replace("\"", "") + "\"")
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
    testOptions {
        unitTests.isReturnDefaultValues = true
        unitTests.isIncludeAndroidResources = true
    }
}

dependencies {
    implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
    implementation("com.google.mlkit:text-recognition:16.0.1")
    // Bundled face model, packaged in the APK. Not the unbundled Play services detector.
    implementation("com.google.mlkit:face-detection:16.1.7")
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
    // Robolectric drives the real InventoryActivity in JVM unit tests (Privacy Guardian R7, 2026-12-16).
    testImplementation("org.robolectric:robolectric:4.16.1")
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test:core-ktx:1.6.1")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
    androidTestImplementation("com.meta.wearable:mwdat-mockdevice:1.1.1")
}

// Release builds must carry a real Open Food Facts User-Agent contact (Privacy Guardian R2,
// 2026-12-16). Debug builds keep the placeholder fallback so local debug work still builds.
// OFF_CONTACT comes from uncommitted local.properties or the OFF_CONTACT environment variable.
val offContactForReleaseCheck: String =
    (localProperties.getProperty("OFF_CONTACT") ?: System.getenv("OFF_CONTACT"))?.trim().orEmpty()
val offContactPlaceholders = listOf("set-contact-in-local-config", "placeholder", "changeme", "your-email", "example")
val checkReleaseOffContact = tasks.register("checkReleaseOffContact") {
    group = "verification"
    description = "Fails release builds when OFF_CONTACT is missing or a placeholder."
    val contact = offContactForReleaseCheck
    val placeholders = offContactPlaceholders
    doLast {
        val lower = contact.lowercase()
        val bad = contact.isEmpty() ||
            placeholders.any { lower.contains(it) } ||
            !contact.contains("@") && !contact.startsWith("https://")
        if (bad) {
            throw GradleException(
                "Release build refused: OFF_CONTACT is missing or a placeholder. " +
                    "Set a real contact email or https URL in local.properties (uncommitted) " +
                    "or the OFF_CONTACT environment variable."
            )
        }
    }
}
tasks.configureEach {
    val n = name
    val isReleaseArtifact = n.startsWith("assemble") && n.endsWith("Release") ||
        n.startsWith("bundle") && n.endsWith("Release") ||
        n == "assembleRelease" || n == "bundleRelease"
    if (isReleaseArtifact || n == "preReleaseBuild") {
        dependsOn(checkReleaseOffContact)
    }
}
