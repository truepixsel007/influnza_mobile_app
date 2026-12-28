plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.influnza_app"
    compileSdk = flutter.compileSdkVersion
    // The plugins need this one, which is newer than Flutter's default.
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.influnza_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Keeps the release APK small. Flutter's own code is most of it, stored once
// for each kind of processor.
androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        // Only emulators on Intel computers and a few Chromebooks need this.
        variant.packaging.jniLibs.excludes.add("lib/x86_64/**")

        // Compress the native code, which Android unpacks when installing.
        // Not for a Play Store bundle: Play makes its own small downloads.
        val buildsApk = gradle.startParameter.taskNames.any {
            it.contains("assemble", ignoreCase = true)
        }
        if (buildsApk) variant.packaging.jniLibs.useLegacyPackaging.set(true)
    }
}

flutter {
    source = "../.."
}
