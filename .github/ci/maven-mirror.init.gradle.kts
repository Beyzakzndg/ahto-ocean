// Yalnızca GitHub Actions'ta kullanılır (~/.gradle/init.d altına kopyalanır).
// Maven Central zaman zaman CI sunucularına "429 Too Many Requests" döndürür.
// Flutter eklentileri kendi mavenCentral() deposunu tanımladığı için bu betik
// her projede (buildscript, eklenti ve bağımlılık depoları) Maven Central
// adresini Google'ın Maven Central aynasıyla değiştirir. İçerik birebir aynıdır.
val central = "https://repo.maven.apache.org/maven2"
val mirror = "https://maven-central.storage-download.googleapis.com/maven2/"

fun RepositoryHandler.useMirror() {
    all {
        if (this is MavenArtifactRepository && url.toString().trimEnd('/') == central) {
            setUrl(mirror)
        }
    }
}

beforeSettings {
    pluginManagement.repositories.useMirror()
    dependencyResolutionManagement.repositories.useMirror()
}

allprojects {
    buildscript.repositories.useMirror()
    repositories.useMirror()
}
