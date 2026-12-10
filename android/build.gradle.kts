import com.android.build.api.variant.LibraryAndroidComponentsExtension

allprojects {
    repositories {
        google()
        mavenCentral()
        // 1.6.60-test1 (round 2): kinetic_player's DanmakuFlameMaster
        // (com.github.bilibili:DanmakuFlameMaster:0.9.25) is only on
        // JitPack. This is the shared repository set — every project here
        // declares its own repos, so dependencyResolutionManagement in
        // settings.gradle.kts is ignored and JitPack must live here.
        maven { url = uri("https://jitpack.io") }
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    // 1.2.19 (L-1): release builds run lint's vital analysis, which crashes
    // on Java 17 with NoSuchMethodError: List.removeLast() (a Java 21 API)
    // inside the CommentDetector while reading a third-party plugin's
    // JavaDoc (in_app_purchase_android, CI run 43752725401). Debug builds
    // never ran it, so this only restores the previous behaviour. Lint is a
    // static check, not part of the APK. Revisit when the toolchain moves
    // to Java 21. Uses only core Gradle APIs (no AGP DSL) so it cannot
    // fail to compile on an AGP change.
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}

subprojects {
    plugins.withId("com.android.library") {
        // This project still runs Flutter's legacy KGP mode. AGP 9-aware
        // plugins such as file_picker may otherwise assume built-in Kotlin
        // and leave their src/main/kotlin entry points uncompiled.
        if (name == "file_picker" && !pluginManager.hasPlugin("org.jetbrains.kotlin.android")) {
            pluginManager.apply("org.jetbrains.kotlin.android")
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinJvmCompile>().configureEach {
                compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
        extensions.configure<LibraryAndroidComponentsExtension> {
            finalizeDsl { extension ->
                // Plugin modules can lag the app's Android tools even when
                // their dependencies already require current APIs.
                extension.compileSdk = 36
                extension.buildToolsVersion = "36.1.0"
                // The Flutter plugin copies the app's build types into every plugin
                // module, so `minified` arrives here carrying the app's shrinker flags.
                // Library-level shrinking then deletes the plugin entry points that only
                // GeneratedPluginRegistrant references, and the app's R8 fails on the
                // missing classes. Only the app should shrink.
                extension.buildTypes.findByName("minified")?.isMinifyEnabled = false
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
