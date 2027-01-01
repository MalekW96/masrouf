plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// Release signing comes from environment variables (set by CI from repository secrets).
// Without them the release APK is signed with the debug key so it still installs.
val keystorePath: String? = System.getenv("MASROUF_KEYSTORE")

android {
    namespace = "com.masrouf.app"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.masrouf.app"
        minSdk = 24
        targetSdk = 35
        versionCode = 38
        versionName = "5.10.0.0"
    }

    signingConfigs {
        create("release") {
            if (keystorePath != null) {
                storeFile = file(keystorePath)
                storePassword = System.getenv("MASROUF_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("MASROUF_KEY_ALIAS")
                keyPassword = System.getenv("MASROUF_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = if (keystorePath != null) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
    buildFeatures {
        buildConfig = true
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.webkit:webkit:1.12.1")
}
