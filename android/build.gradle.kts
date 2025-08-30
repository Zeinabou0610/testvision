allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Définir un nouveau répertoire build
val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

// Ajouter le plugin Google Services pour Firebase
plugins {
    id("com.google.gms.google-services") version "4.4.3" apply false
}

// Tâche clean
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
