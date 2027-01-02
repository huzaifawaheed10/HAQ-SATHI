import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The --dart-define values the app is built with.
val dartDefines = (project.findProperty("dart-defines") as String?).orEmpty()
    .split(",")
    .filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
    .associate { it.substringBefore('=') to it.substringAfter('=') }
val authLinkHost = dartDefines["AUTH_LINK_HOST"].orEmpty()

// The upload key. android/key.properties is ignored by git.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasUploadKey = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !keyProperties.getProperty(it).isNullOrBlank() }

// A release signed with the debug key, to prove that a release opens. It gets
// its own id and can never be uploaded in place of the real one.
val notForUpload = project.findProperty("haqsathi.notForUpload")?.toString() == "true"

// Shows the unreviewed articles, marked as drafts, in such a release.
val showDrafts = dartDefines["SHOW_DRAFTS"] == "true"

android {
    namespace = "com.huzaifawaheed.haqsathi"
    // flutter_local_notifications needs 37. This is what the app is compiled
    // against, not the Android version it runs on.
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Scheduled notifications on older Android need newer Java classes.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.huzaifawaheed.haqsathi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        // Google Play asks for Android 16 (API 36) or higher.
        targetSdk = maxOf(36, flutter.targetSdkVersion)
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (showDrafts) {
        sourceSets.getByName("release").assets.srcDir("src/debug/assets")
    }

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = rootProject.file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            // Installs beside the real app, with its own sign-in link.
            applicationIdSuffix = ".dev"
        }
        release {
            signingConfig = if (notForUpload) {
                signingConfigs.getByName("debug")
            } else {
                signingConfigs.findByName("upload")
            }
            if (notForUpload) {
                applicationIdSuffix = ".notforupload"
                versionNameSuffix = "-NOT-FOR-UPLOAD"
            }
            manifestPlaceholders["authLinkHost"] = authLinkHost.ifEmpty { "link.invalid" }
        }
    }
}

// Profile builds stay off (docs/decisions.md).
androidComponents {
    beforeVariants(selector().withBuildType("profile")) { variant ->
        variant.enable = false
    }
}

// What a release must have. A debug build is not affected.
val releaseProblems = buildList {
    val url = dartDefines["SUPABASE_URL"].orEmpty()
    if (url.isEmpty()) {
        add("SUPABASE_URL is missing: build with --dart-define-from-file=supabase.local.json")
    }
    if (url.isNotEmpty() && url != "https://rsfpmwlugsoyxbapcdil.supabase.co") {
        add("SUPABASE_URL must be the address of the shared project.")
    }
    if (!notForUpload) {
        if (showDrafts) {
            add("SHOW_DRAFTS is only for a build with haqsathi.notForUpload=true: no lawyer has reviewed the drafts.")
        }
        if (!hasUploadKey) {
            add("android/key.properties is missing or incomplete. It needs storeFile, storePassword, keyAlias and keyPassword.")
        }
        if (authLinkHost.isEmpty()) {
            add("AUTH_LINK_HOST is missing: sign-in could not return to the app.")
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        if (releaseProblems.isNotEmpty()) {
            throw GradleException(
                "No release was built.\n" + releaseProblems.joinToString("\n") { "- $it" },
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
