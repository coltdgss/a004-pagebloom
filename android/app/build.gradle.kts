import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (A004-T-001). The upload key is held by the Owner only (governance):
// android/key.properties and the keystore are git-ignored and never committed.
// AdMob app IDs (IF-ADMOB). dev uses Google's public sample app ID, which serves test ads only.
// prod needs the Owner's real ID: pass -PadmobAppId=ca-app-pub-...~... (gss-app.yaml admob.app_id_android).
val admobSampleAppId = "ca-app-pub-3940256099942544~3347511713"
val admobAppIdProd = project.findProperty("admobAppId") as String?

val keyProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.gsslabs.pagebloom"
    // flutter_local_notifications, permission_handler_android and
    // androidx.core 1.19 need compile SDK 37 (Android check 13/12).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)

    // AGP 9 turns resValue off by default; the flavors use it for app names.
    buildFeatures {
        resValues = true
    }
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications (daily reminder, BAT-03) needs java.time on API 26+.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.gsslabs.pagebloom"
        // NFR-ENV-01: Android 8.0 (API 26) and up; target API follows the current Play requirement.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "Pagebloom Dev")
            manifestPlaceholders["admobAppId"] = admobSampleAppId
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "Pagebloom")
            manifestPlaceholders["admobAppId"] = admobAppIdProd ?: "MISSING_ADMOB_APP_ID"
        }
    }

    signingConfigs {
        if (keyProperties.isNotEmpty()) {
            create("release") {
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the Owner's key.properties a release build stays unsigned and cannot be uploaded.
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

// A prod release must never ship without the Owner's AdMob app ID.
tasks.matching { it.name in setOf("assembleProdRelease", "bundleProdRelease") }.configureEach {
    doFirst {
        if (admobAppIdProd.isNullOrBlank()) {
            throw GradleException("prod release needs -PadmobAppId (Owner's AdMob app ID)")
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

dependencies {
    // Theme.AppCompat for the BiometricPrompt dialog (local_auth: crashes on Android 8 otherwise).
    implementation("androidx.appcompat:appcompat:1.7.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
