pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
    // Kotlin 2.x 内置的 Compose 编译器插件（版本与 Kotlin 一致）
    id("org.jetbrains.kotlin.plugin.compose") version "2.3.20" apply false
}

// [Luolin] 仓库统一在 settings 声明（Gradle 推荐做法，且与 Flutter 3.50 的
// flutter_tools/gradle 的 FAIL_ON_PROJECT_REPOS 兼容）。build.gradle.kts 中的
// allprojects.repositories 已同步移除。原始文件备份：settings.gradle.kts.orig
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_PROJECT)
    repositories {
        google()
        mavenCentral()
    }
}

include(":app")