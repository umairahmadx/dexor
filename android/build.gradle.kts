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
