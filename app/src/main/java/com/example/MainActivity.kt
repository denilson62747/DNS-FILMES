package com.example

import android.content.Context
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.example.ui.BrowserScreen
import com.example.ui.theme.PobreFlixTheme
import java.io.File

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureWebViewCacheDirs(applicationContext)
        enableEdgeToEdge()
        setContent {
            PobreFlixTheme {
                BrowserScreen()
            }
        }
    }
}

internal fun ensureWebViewCacheDirs(context: Context): Boolean {
    return runCatching {
        // Clean up empty or corrupted variations seed files that trigger Chromium variations_seed_loader: Seed missing signature
        val dataDir = context.applicationInfo.dataDir
        val webviewDir = File(dataDir, "app_webview")
        if (webviewDir.exists() && webviewDir.isDirectory) {
            listOf("variations_seed", "variations_seed_new", "variations_stamp").forEach { fileName ->
                val seedFile = File(webviewDir, fileName)
                if (seedFile.exists() && seedFile.length() < 32L) {
                    seedFile.delete()
                }
            }
        }

        val cacheRoot = context.cacheDir ?: return false
        if (cacheRoot.exists() && !cacheRoot.isDirectory) {
            cacheRoot.delete()
        }
        cacheRoot.mkdirs()
        cacheRoot.setReadable(true, false)
        cacheRoot.setWritable(true, false)
        cacheRoot.setExecutable(true, false)

        // Clear any corrupted or improperly permissioned Code Cache directory so Chromium recreates it cleanly
        val webViewDir = File(cacheRoot, "WebView")
        val codeCacheDir = File(webViewDir, "Default/HTTP Cache/Code Cache")
        if (codeCacheDir.exists()) {
            codeCacheDir.deleteRecursively()
        }

        val httpCacheDir = File(webViewDir, "Default/HTTP Cache")
        if (!httpCacheDir.exists()) {
            httpCacheDir.mkdirs()
        }

        // Ensure all parent directories have read/write/execute permissions for isolated WebView processes (ownerOnly = false)
        fixPermissionsRecursive(webViewDir)
        true
    }.getOrDefault(false)
}

private fun fixPermissionsRecursive(file: File) {
    file.setReadable(true, false)
    file.setWritable(true, false)
    file.setExecutable(true, false)
    if (file.isDirectory) {
        file.listFiles()?.forEach { child ->
            fixPermissionsRecursive(child)
        }
    }
}
