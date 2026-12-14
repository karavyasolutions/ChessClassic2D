import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: android/key.properties (never committed) points at the
// upload keystore. AdMob: android/admob.properties (never committed) holds
// admob.appId. Both are read relative to the android/ folder.
fun loadProperties(name: String): Properties? {
    val file = rootProject.file(name)
    if (!file.exists()) return null
    return Properties().apply { file.inputStream().use { load(it) } }
}

val keystoreProperties = loadProperties("key.properties")
val admobProperties = loadProperties("admob.properties")
val requestedTasks = gradle.startParameter.taskNames
val releaseBuildRequested = requestedTasks.any { it.contains("release", ignoreCase = true) }
val bundleRequested = requestedTasks.any { it.contains("bundle", ignoreCase = true) }

android {
    namespace = "com.karavyasolutions.chessclassic2d"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.karavyasolutions.chessclassic2d"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystoreProperties != null) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        debug {
            // Google's sample AdMob app ID: never serve real ads in debug.
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
        }
        release {
            val admobAppId = admobProperties?.getProperty("admob.appId")
                ?: providers.gradleProperty("ADMOB_ANDROID_APP_ID").orNull
            if (releaseBuildRequested) {
                require(!admobAppId.isNullOrBlank()) {
                    "Missing android/admob.properties with admob.appId=ca-app-pub-...~... for release builds."
                }
            }
            manifestPlaceholders["admobAppId"] = admobAppId ?: "ADMOB_ANDROID_APP_ID_REQUIRED"

            if (keystoreProperties != null) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // A Play Store bundle must never be signed with the debug key.
                if (releaseBuildRequested && bundleRequested) {
                    throw GradleException(
                        "Missing android/key.properties: create the upload keystore before building the .aab.",
                    )
                }
                // Lets `flutter run --release` / local APKs work before the keystore exists.
                signingConfig = signingConfigs.getByName("debug")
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
