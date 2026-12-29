import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services") apply false
    id("dev.flutter.flutter-gradle-plugin")
}

val prodRequested = gradle.startParameter.taskNames.any { it.contains("Prod", ignoreCase = true) }
if (prodRequested) {
    require(System.getenv("WALLET_CI") != "true") { "CI solo admite DEV" }
    val configFile = file("google-services.json")
    require(configFile.isFile) { "PROD necesita la configuración Android autorizada" }
    val config = groovy.json.JsonSlurper().parse(configFile) as Map<*, *>
    val projectInfo = config["project_info"] as Map<*, *>
    require(projectInfo["project_id"] == "wallet-unsaac-fc514") { "Proyecto Firebase no autorizado" }
    apply(plugin = "com.google.gms.google-services")
}

// Cargar las credenciales privadas de firma.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use {
        keystoreProperties.load(it)
    }
}

android {
    buildFeatures { resValues = true }
    namespace = "pe.edu.unsaac.wallet_unsaac"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "pe.edu.unsaac.wallet_unsaac"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "entorno"
    productFlavors {
        create("dev") {
            dimension = "entorno"
            applicationIdSuffix = ".dev"
            resValue("string", "wallet_name", "Wallet UNSAAC DEV")
        }
        create("prod") {
            dimension = "entorno"
            resValue("string", "wallet_name", "Wallet UNSAAC")
        }
    }

    // Configuracion de firma para distribucion.
    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storePassword = keystoreProperties.getProperty("storePassword")
                storeFile = keystoreProperties.getProperty("storeFile")
                    ?.let { rootProject.file(it) }
                storeType = "JKS"
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
