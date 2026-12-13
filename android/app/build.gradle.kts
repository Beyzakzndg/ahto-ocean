import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release (upload key) imzalama bilgileri iki yerden okunur ve hiçbiri depoya
// eklenmez:
// 1) Yerel makinede android/key.properties (.gitignore içinde).
// 2) GitHub Actions'ta şifreli secret'lardan gelen ortam değişkenleri.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun signingValue(propertyName: String, environmentName: String): String? =
    keystoreProperties.getProperty(propertyName)?.takeIf { it.isNotBlank() }
        ?: System.getenv(environmentName)?.takeIf { it.isNotBlank() }

val uploadStoreFile = signingValue("storeFile", "AHTO_UPLOAD_STORE_FILE")
val uploadStorePassword = signingValue("storePassword", "AHTO_UPLOAD_STORE_PASSWORD")
val uploadKeyAlias = signingValue("keyAlias", "AHTO_UPLOAD_KEY_ALIAS")
val uploadKeyPassword = signingValue("keyPassword", "AHTO_UPLOAD_KEY_PASSWORD")
val hasUploadSigning = listOf(
    uploadStoreFile,
    uploadStorePassword,
    uploadKeyAlias,
    uploadKeyPassword,
).all { it != null }
// Release iş akışı bunu "true" yapar: imza bilgisi eksikse derleme debug
// anahtarıyla imzalanmak yerine hata verir.
val requireUploadSigning = System.getenv("AHTO_REQUIRE_RELEASE_SIGNING") == "true"

// Kalıcı debug/test anahtarı: her derleme aynı imzayla çıkar, böylece yeni
// APK eskisinin üzerine kayıtlar silinmeden kurulur. Anahtar depoda değildir:
// yerelde key.properties (debugStoreFile, debugStorePassword) veya GitHub
// Actions'ta şifreli secret'lardan gelen ortam değişkenleri kullanılır.
// Tanımlı değilse Android'in varsayılan debug anahtarına düşülür.
val debugStoreFile = signingValue("debugStoreFile", "AHTO_DEBUG_STORE_FILE")
val debugStorePassword = signingValue("debugStorePassword", "AHTO_DEBUG_STORE_PASSWORD")
val debugKeyAlias =
    signingValue("debugKeyAlias", "AHTO_DEBUG_KEY_ALIAS") ?: "androiddebugkey"
val hasStableDebugSigning = debugStoreFile != null && debugStorePassword != null

android {
    // Google Play paket adı kalıcıdır; yayımlandıktan sonra değiştirilemez.
    namespace = "io.github.beyzakzndg.ahtoocean"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.beyzakzndg.ahtoocean"
        minSdk = flutter.minSdkVersion
        // Google Play: 31 Ağustos 2026'dan itibaren yeni uygulamalar ve
        // güncellemeler Android 16 (API 36) hedeflemelidir.
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasStableDebugSigning) {
            getByName("debug") {
                storeFile = file(debugStoreFile!!)
                storePassword = debugStorePassword
                keyAlias = debugKeyAlias
                keyPassword = debugStorePassword
            }
        }
        if (hasUploadSigning) {
            create("upload") {
                storeFile = file(uploadStoreFile!!)
                storePassword = uploadStorePassword
                keyAlias = uploadKeyAlias
                keyPassword = uploadKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = when {
                hasUploadSigning -> signingConfigs.getByName("upload")
                requireUploadSigning -> throw GradleException(
                    "Release imzalama bilgileri eksik. AHTO_UPLOAD_STORE_FILE, " +
                        "AHTO_UPLOAD_STORE_PASSWORD, AHTO_UPLOAD_KEY_ALIAS ve " +
                        "AHTO_UPLOAD_KEY_PASSWORD tanımlı olmalı.",
                )
                // Yalnızca yerel deneme için: Google Play bu paketi kabul etmez.
                else -> signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
