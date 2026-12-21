import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

// Upload klíč pro Google Play – SAMOSTATNÝ keystore (odlišný od githubRelease).
// Lokálně se plní z android/key-upload.properties (gitignored), v CI z
// ANDROID_UPLOAD_KEYSTORE_* proměnných.
val uploadKeystoreProperties = Properties()
val uploadKeystorePropertiesFile = rootProject.file("key-upload.properties")
if (uploadKeystorePropertiesFile.exists()) {
    uploadKeystorePropertiesFile.inputStream().use { uploadKeystoreProperties.load(it) }
}

// Plní se při konfiguraci; hlídá je taskGraph strážce níže (fail-closed).
// Oba seznamy se kontrolují až před spuštěním úkolu, aby chybějící klíč
// jedné varianty neshazoval konfiguraci při stavění varianty druhé
// (v CI jsou env proměnné nastavené jen pro svůj krok buildu).
var playUploadReady = false
var githubReleaseReady = false

android {
    namespace = "com.example.mluvici_kalkulacka"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Stejné applicationId pro obě distribuční varianty (GitHub i Play).
        // Namespace (Kotlin package, R třída, BuildConfig) zůstává
        // "com.example.mluvici_kalkulacka" – MethodChannel názvy se nemění.
        // MEZIKROK MIGRACE: dočasně původní applicationId, aby existující
        // GitHub instalace (com.example…) přijaly aktualizaci se ZIP zálohou.
        // Po vytvoření zálohy se vrátí cz.johny45.mluvici_kalkulacka
        // (stejný název jako v Google Play Console).
        applicationId = "com.example.mluvici_kalkulacka"
        // You can update the following values to match your application needs.
        // For more information, see https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildFeatures {
        // Zdroj pro BuildConfig.DIST_CHANNEL (pojistka proti rozporu
        // Gradle flavor ↔ Dart --dart-define).
        buildConfig = true
    }

    signingConfigs {
        // GitHub varianta – produkční keystore, jak byl doposud. Chybějící
        // údaje tady NEZHAZUJÍ konfiguraci (rozbily by playstore build, který
        // tenhle klíč nepotřebuje), ale hlídá je taskGraph strážce níže –
        // stavění GitHub varianty bez kompletních údajů vždy selže
        // (žádný debug fallback).
        create("githubRelease") {
            val storeFilePath = System.getenv("ANDROID_KEYSTORE_PATH")
                ?: keystoreProperties.getProperty("storeFile")
            val storePasswordValue = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                ?: keystoreProperties.getProperty("storePassword")
            val keyAliasValue = System.getenv("ANDROID_KEY_ALIAS")
                ?: keystoreProperties.getProperty("keyAlias")
            val keyPasswordValue = System.getenv("ANDROID_KEY_PASSWORD")
                ?: keystoreProperties.getProperty("keyPassword")

            if (!storeFilePath.isNullOrBlank() &&
                !storePasswordValue.isNullOrBlank() &&
                !keyAliasValue.isNullOrBlank() &&
                !keyPasswordValue.isNullOrBlank()
            ) {
                val storeFileObj = file(storeFilePath)
                if (!storeFileObj.exists()) {
                    throw GradleException("Keystore soubor nenalezen: $storeFilePath")
                }
                storeFile = storeFileObj
                storePassword = storePasswordValue
                keyAlias = keyAliasValue
                keyPassword = keyPasswordValue
                githubReleaseReady = true
            }
        }
        // Play varianta – samostatný upload klíč. Chybějící údaje tady
        // NEZHAZUJÍ konfiguraci (rozbily by github i lokální buildy), ale
        // hlídá je taskGraph strážce níže – stavění Play varianty bez
        // kompletních údajů vždy selže.
        create("playUpload") {
            val storeFilePath = System.getenv("ANDROID_UPLOAD_KEYSTORE_PATH")
                ?: uploadKeystoreProperties.getProperty("storeFile")
            val storePasswordValue = System.getenv("ANDROID_UPLOAD_KEYSTORE_PASSWORD")
                ?: uploadKeystoreProperties.getProperty("storePassword")
            val keyAliasValue = System.getenv("ANDROID_UPLOAD_KEY_ALIAS")
                ?: uploadKeystoreProperties.getProperty("keyAlias")
            val keyPasswordValue = System.getenv("ANDROID_UPLOAD_KEY_PASSWORD")
                ?: uploadKeystoreProperties.getProperty("keyPassword")

            if (!storeFilePath.isNullOrBlank() &&
                !storePasswordValue.isNullOrBlank() &&
                !keyAliasValue.isNullOrBlank() &&
                !keyPasswordValue.isNullOrBlank()
            ) {
                val storeFileObj = file(storeFilePath)
                if (!storeFileObj.exists()) {
                    throw GradleException("Upload keystore soubor nenalezen: $storeFilePath")
                }
                storeFile = storeFileObj
                storePassword = storePasswordValue
                keyAlias = keyAliasValue
                keyPassword = keyPasswordValue
                playUploadReady = true
            }
        }
    }

    flavorDimensions += "distribution"

    productFlavors {
        // Podepisování je výhradně per-flavor: githubRelease pro APK
        // z GitHubu, playUpload pro AAB nahrávané do Play.
        create("github") {
            dimension = "distribution"
            signingConfig = signingConfigs.getByName("githubRelease")
            buildConfigField("String", "DIST_CHANNEL", "\"github\"")
        }
        create("playstore") {
            dimension = "distribution"
            signingConfig = signingConfigs.getByName("playUpload")
            buildConfigField("String", "DIST_CHANNEL", "\"playstore\"")
        }
    }

    packagingOptions {
        jniLibs.useLegacyPackaging = true
    }
}

// Fail-closed: ani jednu variantu nelze sestavit bez jejího podpisového
// klíče. Kontrola probíhá po konfiguraci, před spuštěním jakéhokoli úkolu –
// chybějící klíč jedné varianty tak neblokuje stavění varianty druhé.
gradle.taskGraph.whenReady {
    val playBuildRequested =
        hasTask(":app:assemblePlaystoreRelease") ||
        hasTask(":app:bundlePlaystoreRelease")
    if (playBuildRequested && !playUploadReady) {
        throw GradleException(
            "Play build vyžaduje samostatný upload klíč. Nastav " +
            "ANDROID_UPLOAD_KEYSTORE_PATH / ANDROID_UPLOAD_KEYSTORE_PASSWORD / " +
            "ANDROID_UPLOAD_KEY_ALIAS / ANDROID_UPLOAD_KEY_PASSWORD " +
            "(nebo android/key-upload.properties)."
        )
    }
    val githubBuildRequested =
        hasTask(":app:assembleGithubRelease") ||
        hasTask(":app:bundleGithubRelease")
    if (githubBuildRequested && !githubReleaseReady) {
        throw GradleException(
            "Release podepisování GitHub varianty vyžaduje všechny údaje: " +
            "ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD, " +
            "ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD " +
            "(nebo android/key.properties). Debug fallback pro release je zakázán."
        )
    }
}

flutter {
    source = "../.."
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
