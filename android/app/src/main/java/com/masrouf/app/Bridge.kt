package com.masrouf.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Base64
import android.webkit.JavascriptInterface
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/** window.MasroufAndroid.call(cmd, argsJson) -> {"ok":true,"value":...} or {"ok":false,"error":"..."} */
class Bridge(private val a: MainActivity) {
    private val prefs = a.getSharedPreferences("masrouf_secure", Context.MODE_PRIVATE)

    @JavascriptInterface
    fun call(cmd: String, argsJson: String?): String {
        return try {
            val args = JSONObject(if (argsJson.isNullOrBlank()) "{}" else argsJson)
            JSONObject().put("ok", true).put("value", handle(cmd, args) ?: JSONObject.NULL).toString()
        } catch (e: Throwable) {
            JSONObject().put("ok", false).put("error", e.message ?: e.toString()).toString()
        }
    }

    private fun handle(cmd: String, args: JSONObject): Any? = when (cmd) {
        "info" -> JSONObject()
            .put("platform", "android")
            .put("shellVersion", BuildConfig.VERSION_NAME)
            .put("bundledVersion", WebUpdates.bundledVersion(a))
            .put("activeVersion", WebUpdates.activeVersion(a))
        "loadData" -> Files.dataFile(a).takeIf { it.exists() }?.readText(Charsets.UTF_8)
        "saveData" -> { Files.atomicWrite(Files.dataFile(a), args.getString("json")); true }
        "savePhoto" -> {
            val name = Files.safeName(args.getString("name"))
            File(Files.photosDir(a), name).writeBytes(Base64.decode(args.getString("base64"), Base64.DEFAULT))
            "photos/$name"
        }
        "deletePhoto" -> File(Files.photosDir(a), Files.safeName(args.getString("name"))).delete()
        "getKey" -> prefs.getString("apiKey", null)
        "setKey" -> { prefs.edit().putString("apiKey", args.optString("value", "")).apply(); true }
        "installUpdate" -> WebUpdates.install(a, args.getString("html"), args.getString("version"), args.optString("sha256", ""))
        "resetUpdate" -> { WebUpdates.reset(a); true }
        "appReady" -> { WebUpdates.confirm(a); true }
        "reload" -> { a.runOnUiThread { a.web.loadUrl(MainActivity.START_URL) }; true }
        "openUrl" -> {
            val u = args.getString("url")
            require(u.startsWith("https://")) { "Only https links can be opened" }
            a.runOnUiThread { try { a.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(u))) } catch (_: Exception) {} }
            true
        }
        "openApp" -> {
            val pkg = args.getString("pkg")
            require(pkg == "money.whish.android") { "That app can't be opened from here" }
            a.runOnUiThread {
                try {
                    val i = a.packageManager.getLaunchIntentForPackage(pkg)
                    if (i != null) a.startActivity(i)
                    else a.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$pkg")))
                } catch (_: Exception) {}
            }
            true
        }
        "notifPermission" -> a.ensureNotifPermission()
        "scheduleReminders" -> { Reminders.schedule(a, args.getJSONArray("items")); true }
        "shareText" -> { val n = args.getString("name"); val t = args.getString("text"); a.runOnUiThread { a.shareText(n, t) }; true }
        "shareFile" -> { val n = args.getString("name"); val m = args.optString("mime", "application/pdf"); val b = Base64.decode(args.getString("b64"), Base64.DEFAULT); a.runOnUiThread { a.shareFile(n, m, b) }; true }
        "http" -> http(args)
        else -> throw IllegalArgumentException("Unknown command: $cmd")
    }

    /** Network requests go through the app so they aren't blocked by browser CORS rules. https only. */
    private fun http(args: JSONObject): JSONObject {
        val url = args.getString("url")
        require(url.startsWith("https://")) { "Only https requests are allowed" }
        val conn = URL(url).openConnection() as HttpURLConnection
        conn.requestMethod = args.optString("method", "GET")
        conn.connectTimeout = 20_000
        conn.readTimeout = 90_000
        conn.useCaches = false
        args.optJSONObject("headers")?.let { h -> h.keys().forEach { k -> conn.setRequestProperty(k, h.getString(k)) } }
        val body = if (args.isNull("body")) null else args.optString("body", "")
        if (body != null && body.isNotEmpty()) {
            conn.doOutput = true
            conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
        }
        val status = conn.responseCode
        val stream = if (status >= 400) conn.errorStream else conn.inputStream
        val text = stream?.use { it.readBytes().toString(Charsets.UTF_8) } ?: ""
        conn.disconnect()
        return JSONObject().put("status", status).put("text", text)
    }
}
