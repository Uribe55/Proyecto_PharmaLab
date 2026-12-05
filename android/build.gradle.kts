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
    // AGP calcula rutas relativas para GenerateTestConfig. En Windows, los
    // plugins de Pub Cache pueden estar en otra unidad que el proyecto.
    // Conservar sus outputs junto al plugin evita relativizar C: contra D:.
    val newSubprojectBuildDir: Directory =
        if (project.projectDir.toPath().root != newBuildDir.asFile.toPath().root) {
            project.layout.projectDirectory.dir("build")
        } else {
            newBuildDir.dir(project.name)
        }
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
