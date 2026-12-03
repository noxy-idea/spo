plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.eevee.android"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.eevee.android"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0.0"
    }

    signingConfigs {
        getByName("debug") {
            val ks = rootProject.file("ci.keystore")
            if (ks.exists()) {
                storeFile = ks
                storePassword = "eevee123"
                keyAlias = "eevee"
                keyPassword = "eevee123"
            }
        }
    }

    buildTypes { release { isMinifyEnabled = false } }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}

dependencies {
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.recyclerview:recyclerview:1.3.2")
    compileOnly("de.robv.android.xposed:api:82")
    compileOnly("androidx.preference:preference:1.2.1")
}
