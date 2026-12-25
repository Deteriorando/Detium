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
    val configureSdk = {
        extensions.findByName("android")?.let { androidExtension ->
            val dslClass = androidExtension::class.java.name
            if (dslClass.contains("LibraryExtension") || dslClass.contains("ApplicationExtension") || dslClass.contains("CommonExtension")) {
                try {
                    val setCompileSdk = androidExtension::class.java.getMethod("setCompileSdk", java.lang.Integer::class.java)
                    setCompileSdk.invoke(androidExtension, 37)
                } catch (e: Exception) {
                    // Fallback caso o método tenha assinatura primitiva em alguma variante
                    val setCompileSdkPrimitive = androidExtension::class.java.getMethod("setCompileSdk", Int::class.javaPrimitiveType)
                    setCompileSdkPrimitive.invoke(androidExtension, 37)
                }
            }
        }
    }

    // Se o submódulo já foi avaliado, executa a lógica direto para evitar o erro de ciclo de vida
    if (state.executed) {
        configureSdk()
    } else {
        afterEvaluate {
            configureSdk()
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
