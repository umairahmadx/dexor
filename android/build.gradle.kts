import org.gradle.api.tasks.compile.JavaCompile
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Some third-party plugins set their Java target to 1.8 while Kotlin defaults to
// the Gradle JDK (for example 21), which fails release builds with an
// "Inconsistent JVM-target compatibility" error. Match each module's Kotlin
// bytecode target to the Java target Android Gradle Plugin configured for it.
gradle.projectsEvaluated {
    allprojects {
        val javaTarget = tasks.withType<JavaCompile>().firstOrNull()?.targetCompatibility
        val jvmTarget = javaTarget?.let { JvmTarget.fromTarget(it) }
        if (jvmTarget != null) {
            tasks.withType<KotlinCompile>().configureEach {
                compilerOptions.jvmTarget.set(jvmTarget)
            }
        }
    }
}

subprojects {
    plugins.withId("com.android.library") {
        val androidExtension = extensions.findByName("android") ?: return@withId
        val getNamespace = androidExtension.javaClass.methods.firstOrNull {
            it.name == "getNamespace" && it.parameterCount == 0
        } ?: return@withId

        val namespace = getNamespace.invoke(androidExtension) as? String
        if (!namespace.isNullOrBlank()) {
            return@withId
        }

        val manifestFile = file("src/main/AndroidManifest.xml")
        if (!manifestFile.exists()) {
            return@withId
        }

        val packageName = Regex("package\\s*=\\s*\"([^\"]+)\"")
            .find(manifestFile.readText())
            ?.groupValues
            ?.getOrNull(1)
        if (packageName.isNullOrBlank()) {
            return@withId
        }

        androidExtension.javaClass.methods
            .firstOrNull { it.name == "setNamespace" && it.parameterCount == 1 }
            ?.invoke(androidExtension, packageName)
    }
}

subprojects {
    if (project.path != ":app") {
        evaluationDependsOn(":app")
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
