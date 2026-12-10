allprojects {
    repositories {
        google()
        mavenCentral()
    }
    // Deshace el espejo local si redirige las dependencias de Google a HTTP.
    afterEvaluate {
        repositories.withType<org.gradle.api.artifacts.repositories.MavenArtifactRepository>().configureEach {
            if (url.host == "redirector.gvt1.com") {
                url = uri("https://dl.google.com/dl/android/maven2/")
            }
        }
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
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
plugins {
  // ...

  // Add the dependency for the Google services Gradle plugin
  id("com.google.gms.google-services") apply false

}
