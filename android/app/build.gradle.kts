plugins {
    id("com.android.application")
    id("kotlin-android")
    // Flutter Gradle Plugin must be applied after Android and Kotlin plugins
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.taalamo.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        // Java 17 is the Flutter 3.29+ recommended minimum (up from 11)
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        // JVM 17 aligns with Kotlin 2.1.0 + AGP 8.7.0 best practices
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.taalamo.app"
        // minSdk 21: required for Supabase, Firebase, youtube_player_flutter, and google_mobile_ads
        minSdk = 21
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true

        // Supabase OAuth callback deep link scheme
        manifestPlaceholders["appAuthRedirectScheme"] = "io.supabase.taalamo"
    }

    buildTypes {
        release {
            // Replace with your own signing config before publishing to Play Store
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    
}

flutter {
    source = "../.."
}

dependencies {
    // Core library desugaring — enables Java 8+ APIs on Android API < 26
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.3")

    // Firebase BOM 33.7.0: latest stable for 2026, manages all Firebase versions
    implementation(platform("com.google.firebase:firebase-bom:33.7.0"))
    implementation("com.google.firebase:firebase-analytics")
    implementation("com.google.firebase:firebase-messaging")

    // Google Sign-In (used by Supabase Google OAuth)
    implementation("com.google.android.gms:play-services-auth:21.2.0")

    // AdMob — test App ID is set in AndroidManifest.xml
    implementation("com.google.android.gms:play-services-ads:23.3.0")

    // MultiDex support for apps with many methods
    implementation("androidx.multidex:multidex:2.0.1")
}
