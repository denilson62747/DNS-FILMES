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
        val cacheRoot = context.cacheDir ?: return false
        if (cacheRoot.exists() && !cacheRoot.isDirectory) {
            cacheRoot.delete()
        }
        cacheRoot.mkdirs()

        val subPaths = listOf(
            "WebView/Default/HTTP Cache/Cache_Data",
            "WebView/Default/HTTP Cache/Code Cache/js",
            "WebView/Default/HTTP Cache/Code Cache/wasm",
        )

        var allAccessible = true
        for (relPath in subPaths) {
            var cursor = cacheRoot
            for (segment in relPath.split('/')) {
                cursor = File(cursor, segment)
                if (cursor.exists() && !cursor.isDirectory) {
                    cursor.delete()
                }
                if (!cursor.exists()) {
                    cursor.mkdirs()
                }
                cursor.setReadable(true, true)
                cursor.setWritable(true, true)
                cursor.setExecutable(true, true)
            }
            if (!cursor.isDirectory || !cursor.canRead() || !cursor.canWrite()) {
                allAccessible = false
            }
        }
        allAccessible
    }.getOrDefault(false)
}
