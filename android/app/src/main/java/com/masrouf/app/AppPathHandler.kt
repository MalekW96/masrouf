package com.masrouf.app

import android.content.Context
import android.webkit.WebResourceResponse
import androidx.webkit.WebViewAssetLoader
import java.io.File
import java.io.FileInputStream

/** Serves https://appassets.androidplatform.net/app/... : the page (downloaded update or built-in) and saved photos. */
class AppPathHandler(private val context: Context) : WebViewAssetLoader.PathHandler {
    override fun handle(path: String): WebResourceResponse? {
        val p = path.substringBefore('?')
        return try {
            when {
                p.isEmpty() || p == "index.html" -> {
                    val updated = WebUpdates.activeFile(context)
                    val stream = updated?.let { FileInputStream(it) } ?: context.assets.open("web/index.html")
                    noCache(WebResourceResponse("text/html", "utf-8", stream))
                }
                p.startsWith("photos/") -> {
                    val f = File(Files.photosDir(context), Files.safeName(p.removePrefix("photos/")))
                    if (f.exists()) WebResourceResponse("image/jpeg", null, FileInputStream(f)) else null
                }
                else -> null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun noCache(r: WebResourceResponse): WebResourceResponse {
        r.responseHeaders = mapOf("Cache-Control" to "no-cache")
        return r
    }
}
