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
    project.evaluationDependsOn(":app")
}

subprojects {
    fun configureAndroidExtension(proj: Project) {
        if (proj.extensions.findByName("android") != null) {
            val android = proj.extensions.getByName("android")
            try {
                // Find and invoke setCompileSdk, setCompileSdkVersion, or compileSdkVersion
                for (method in android.javaClass.methods) {
                    if ((method.name == "setCompileSdk" || method.name == "compileSdkVersion" || method.name == "setCompileSdkVersion") && method.parameterCount == 1) {
                        try {
                            method.invoke(android, 34)
                            proj.logger.lifecycle("Dynamically set compileSdk to 34 via ${method.name} for project ${proj.name}")
                        } catch (e: Exception) {
                            // Try next signature
                        }
                    }
                }

                // Force namespace if missing
                val getNamespace = android.javaClass.getMethod("getNamespace")
                val namespace = getNamespace.invoke(android)
                if (namespace == null) {
                    val setNamespace = android.javaClass.getMethod("setNamespace", String::class.java)
                    val safeName = proj.name.replace(Regex("[^a-zA-Z0-9_]"), "_")
                    setNamespace.invoke(android, "com.tensorik.lms.$safeName")
                    proj.logger.lifecycle("Dynamically set namespace to com.tensorik.lms.$safeName for project ${proj.name}")
                }

                // Fix AndroidManifest.xml (remove package attribute since namespace is set in build.gradle)
                val manifestFile = proj.file("src/main/AndroidManifest.xml")
                if (manifestFile.exists()) {
                    try {
                        var content = manifestFile.readText()
                        if (content.contains("package=")) {
                            content = content.replace(Regex("""package="[^"]*""""), "")
                            manifestFile.writeText(content)
                            proj.logger.lifecycle("Successfully removed package attribute from AndroidManifest.xml for project ${proj.name}")
                        }
                    } catch (e: Exception) {
                        // Ignore manifest edit failures
                    }
                }
            } catch (e: Exception) {
                // Ignore
            }
        }
    }

    if (project.state.executed) {
        configureAndroidExtension(project)
    } else {
        project.afterEvaluate {
            configureAndroidExtension(this)
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
