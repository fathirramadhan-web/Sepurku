import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Kredensial signing release dari android/key.properties (tidak di-commit).
// Tanpa file itu, build release jatuh ke debug key supaya tetap bisa jalan lokal.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "id.sepurku.sepurku"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications butuh core library desugaring.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.sepurku.sepurku"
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
        resourceConfigurations += listOf("id", "en")

        val splitPerAbi = project.findProperty("split-per-abi")?.toString() == "true"
        val targetPlatforms = project.findProperty("target-platform")?.toString()
        if (!splitPerAbi && !targetPlatforms.isNullOrBlank()) {
            val abiMap = mapOf(
                "android-arm" to "armeabi-v7a",
                "android-arm64" to "arm64-v8a",
                "android-x86" to "x86",
                "android-x64" to "x86_64",
            )
            val abis = targetPlatforms.split(",").mapNotNull { abiMap[it.trim()] }.toSet()
            if (abis.isNotEmpty()) {
                ndk {
                    abiFilters.clear()
                    abiFilters.addAll(abis)
                }
            }
        }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            ndk {
                // Flutter memverifikasi AAB release punya simbol .sym/.dbg.
                // "NONE" membuat bundleRelease gagal di tahap cek pasca-build.
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }

    packaging {
        jniLibs {
            // Kompres native .so di dalam APK (sangat memangkas ukuran APK distribusi langsung).
            useLegacyPackaging = true
        }
        resources {
            excludes += listOf(
                "DebugProbesKt.bin",
                "META-INF/*.version",
                "META-INF/proguard/*",
                "**/*.proto",
            )
        }
    }

    // Core Rust (libsepurku_core.so) dimuat lewat Dart FFI. Letakkan
    // hasil cross-compile NDK di android/app/src/main/jniLibs/<abi>/ agar
    // ikut terpaket. Lihat native/core/README.md.
    sourceSets {
        getByName("main") {
            jniLibs.srcDirs("src/main/jniLibs")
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

dependencies {
    // FusedLocationProviderClient dipakai ActiveTripLocationService.
    // Versi geolocator plugin juga membawa ini, tapi deklarasi eksplisit
    // menjaga kompilasi Kotlin menselaraskan API.
    implementation("com.google.android.gms:play-services-location:21.3.0")
    // Core library desugaring untuk API DateTime modern (flutter_local_notifications).
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
