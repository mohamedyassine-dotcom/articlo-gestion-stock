plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("kotlin-android")
    // Flutter Gradle Plugin
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.gestion_articles_firebase"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.example.gestion_articles_firebase"
        // Firebase كيبغي نسخة 21 لفوق باش يخدم مرتاح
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

dependencies {
    // Firebase BoM
    implementation(platform("com.google.firebase:firebase-bom:34.12.0"))
    implementation("com.google.firebase:firebase-analytics")
    // زدت ليك هادي حيت غتحتاجها في Firestore
    implementation("com.google.firebase:firebase-firestore")
}

// هادي هي الطريقة الصحيحة ديال السطر الأخير في Kotlin
apply(plugin = "com.google.gms.google-services")
