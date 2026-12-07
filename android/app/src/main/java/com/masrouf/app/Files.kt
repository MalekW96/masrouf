package com.masrouf.app

import android.content.Context
import java.io.File

object Files {
    fun photosDir(c: Context): File = File(c.filesDir, "photos").apply { mkdirs() }
    fun dataFile(c: Context): File = File(c.filesDir, "data.json")

    /** Keep only safe filename characters so paths can't escape their folder. */
    fun safeName(name: String): String {
        val n = name.substringAfterLast('/').replace(Regex("[^A-Za-z0-9._-]"), "_")
        require(n.isNotEmpty() && n != "." && n != "..") { "Bad file name" }
        return n
    }

    /** Write via a temp file then rename, so a crash never leaves half a file. */
    fun atomicWrite(target: File, text: String) {
        target.parentFile?.mkdirs()
        val tmp = File(target.parentFile, target.name + ".tmp")
        tmp.writeText(text, Charsets.UTF_8)
        if (!tmp.renameTo(target)) {
            target.delete()
            if (!tmp.renameTo(target)) throw IllegalStateException("Could not save ${target.name}")
        }
    }
}
