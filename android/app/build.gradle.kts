plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.doandidong_nhom4"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    // ✅ CRITICAL: Ensure native libraries are packaged
    packagingOptions {
        pickFirst("**/libtensorflowlite_jni.so")
        pickFirst("**/libtensorflowlite_flex_jni.so") 
        pickFirst("**/libtensorflowlite_gpu_jni.so")
    }

    defaultConfig {
        applicationId = "com.example.doandidong_nhom4"
        minSdk = flutter.minSdkVersion  // Increased for better TF Lite support  
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // ✅ CRITICAL: Ensure all ABIs are supported
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86", "x86_64")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib-jdk8:2.1.0")
    // ✅ REMOVED: tensorflow-lite-select-tf-ops (not needed for standard TFLite model)
}

