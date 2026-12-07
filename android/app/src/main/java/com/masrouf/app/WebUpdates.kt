package com.masrouf.app

import android.content.Context
import java.io.File
import java.security.MessageDigest

/**
 * In-app updates of the page. A downloaded masrouf.html is used only while its
 * version is newer than the one built into the APK. If an update fails to start
 * twice in a row, it is removed and the built-in page comes back.
 */
object WebUpdates {
    private fun dir(c: Context) = File(c.filesDir, "web")
    private fun prefs(c: Context) = c.getSharedPreferences("masrouf_updates", Context.MODE_PRIVATE)

    fun bundledVersion(c: Context): String =
        c.assets.open("web/version.txt").bufferedReader().use { it.readText().trim() }

    private fun downloadedVersion(c: Context): String? {
        val v = File(dir(c), "version.txt")
        return if (v.exists()) v.readText().trim() else null
    }

    fun activeFile(c: Context): File? {
        val f = File(dir(c), "index.html")
        val v = downloadedVersion(c) ?: return null
        return if (f.exists() && compare(v, bundledVersion(c)) > 0) f else null
    }

    fun activeVersion(c: Context): String =
        if (activeFile(c) != null) downloadedVersion(c)!! else bundledVersion(c)

    fun install(c: Context, html: String, version: String, sha256: String): Boolean {
        val digest = MessageDigest.getInstance("SHA-256")
            .digest(html.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
        require(sha256.isNotBlank() && digest.equals(sha256, ignoreCase = true)) { "the download was damaged (checksum mismatch)" }
        require(html.contains("const APP_VERSION=\"$version\"")) { "the downloaded file is not version $version" }
        require(compare(version, bundledVersion(c)) > 0) { "it is not newer than the built-in version" }
        val d = dir(c).apply { mkdirs() }
        Files.atomicWrite(File(d, "index.html"), html)
        Files.atomicWrite(File(d, "version.txt"), version)
        prefs(c).edit().putBoolean("confirmed", false).putInt("launches", 0).apply()
        return true
    }

    fun reset(c: Context) {
        dir(c).deleteRecursively()
        prefs(c).edit().putBoolean("confirmed", true).putInt("launches", 0).apply()
    }

    fun confirm(c: Context) {
        prefs(c).edit().putBoolean("confirmed", true).putInt("launches", 0).apply()
    }

    fun checkRollback(c: Context) {
        if (activeFile(c) == null) return
        val p = prefs(c)
        if (p.getBoolean("confirmed", true)) return
        val n = p.getInt("launches", 0) + 1
        if (n > 2) reset(c) else p.edit().putInt("launches", n).apply()
    }

    fun compare(a: String, b: String): Int {
        val x = a.split("."); val y = b.split(".")
        for (i in 0 until maxOf(x.size, y.size)) {
            val d = (x.getOrNull(i)?.toIntOrNull() ?: 0) - (y.getOrNull(i)?.toIntOrNull() ?: 0)
            if (d != 0) return d
        }
        return 0
    }
}
