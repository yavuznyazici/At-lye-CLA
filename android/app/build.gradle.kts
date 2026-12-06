plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.atolye.gunluk"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.atolye.gunluk"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Kişisel kullanım için debug anahtarıyla imzalanır; APK doğrudan telefona
            // kurulabilir. Mağaza yayını için kendi anahtarınızı tanımlayın.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    lint {
        // Uygulamanın kendi kodu denetlenir; eklenti (bağımlılık) kütüphanelerinin
        // iç lint sorunları sürümü bozmasın.
        checkDependencies = false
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
