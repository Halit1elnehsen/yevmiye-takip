import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun signingValue(propKey: String, envKey: String): String? {
    val prop = keystoreProperties.getProperty(propKey)?.trim()
    if (!prop.isNullOrEmpty()) return prop
    val env = System.getenv(envKey)?.trim()
    return if (env.isNullOrEmpty()) null else env
}

val releaseStorePath = signingValue("storeFile", "YEVMIYE_KEYSTORE_PATH")
val releaseStorePassword = signingValue("storePassword", "YEVMIYE_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "YEVMIYE_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "YEVMIYE_KEY_PASSWORD")
val releaseStoreFile = releaseStorePath?.let { rootProject.file(it) }
val hasReleaseSigning = releaseStoreFile?.exists() == true &&
    !releaseStorePassword.isNullOrEmpty() &&
    !releaseKeyAlias.isNullOrEmpty() &&
    !releaseKeyPassword.isNullOrEmpty()

android {
    namespace = "com.yevmiye.yevmiye_takip"
    compileSdk = maxOf(flutter.compileSdkVersion, 36)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.yevmiye.yevmiye_takip"
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

gradle.taskGraph.whenReady {
    val runningReleaseTask = allTasks.any { task ->
        val name = task.name.lowercase()
        (name.contains("release") && (name.contains("assemble") || name.contains("bundle") || name.contains("package")))
    }
    if (runningReleaseTask && !hasReleaseSigning) {
        throw GradleException(
            "Release imzalama yapılandırması eksik! android/key.properties dosyası oluşturun " +
                "(bkz. android/key.properties.example) veya YEVMIYE_KEYSTORE_PATH, " +
                "YEVMIYE_KEYSTORE_PASSWORD, YEVMIYE_KEY_ALIAS, YEVMIYE_KEY_PASSWORD ortam " +
                "değişkenlerini ayarlayın."
        )
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
    implementation("androidx.activity:activity-ktx:1.9.3")
}
