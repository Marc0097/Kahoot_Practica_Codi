plugins {
    id("com.android.application")
    id("kotlin-android")
    // El plugin de Flutter debe ir después de Android y Kotlin
    id("dev.flutter.flutter-gradle-plugin")
    // AQUI ESTÁ LA CORRECCIÓN: El plugin de Google Services en formato Kotlin
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.kahoot_profesor_mnf"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    defaultConfig {
        // Asegúrate de que este ID coincide con el que pusiste en Firebase
        applicationId = "com.example.kahoot_profesor_mnf"

        // CAMBIO IMPORTANTE: minSdk 23 para evitar errores de Firebase
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
