// 1. Add this block at the very top of the file
plugins {
  id("com.android.application") version "8.9.1" apply false// You likely already have this or similar
    id("com.google.gms.google-services") version "4.4.4" apply false // <--- PASTE IT HERE
}

// 2. The rest of your existing code follows below...
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory
    .dir("../../build")
    .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}