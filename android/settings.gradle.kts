pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    // AGP 8.7.0: Flutter-tested stable version (Flutter 3.29–3.41 compatible)
    // WARNING: Do NOT upgrade to AGP 9.x — Flutter does not yet support it (April 2026)
    id("com.android.application") version "8.7.0" apply false
    // Kotlin 2.1.0: Minimum version required by Flutter 3.35+ warning system
    // Compatible with AGP 8.7.0 and Gradle 8.10.2
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
    // Firebase / Google Services
    id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app")
