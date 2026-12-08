package com.example.data

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import org.json.JSONArray
import org.json.JSONObject

private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "pobreflix_prefs")

data class BookmarkItem(
    val title: String,
    val url: String,
    val addedAtMillis: Long,
)

data class UserPreferences(
    val adBlockEnabled: Boolean = true,
    val strictRedirectBlock: Boolean = true,
    val mobileOptimizationEnabled: Boolean = true,
    val desktopModeEnabled: Boolean = false,
    val totalBlockedCount: Long = 0L,
    val bookmarks: List<BookmarkItem> = emptyList(),
)

class UserPreferencesRepository(private val context: Context) {

    private object Keys {
        val AD_BLOCK_ENABLED = booleanPreferencesKey("ad_block_enabled")
        val STRICT_REDIRECT_BLOCK = booleanPreferencesKey("strict_redirect_block")
        val MOBILE_OPTIMIZATION_ENABLED = booleanPreferencesKey("mobile_optimization_enabled")
        val DESKTOP_MODE_ENABLED = booleanPreferencesKey("desktop_mode_enabled")
        val TOTAL_BLOCKED_COUNT = longPreferencesKey("total_blocked_count")
        val BOOKMARKS_JSON = stringPreferencesKey("bookmarks_json")
    }

    val preferencesFlow: Flow<UserPreferences> = context.dataStore.data.map { prefs ->
        UserPreferences(
            adBlockEnabled = prefs[Keys.AD_BLOCK_ENABLED] ?: true,
            strictRedirectBlock = prefs[Keys.STRICT_REDIRECT_BLOCK] ?: true,
            mobileOptimizationEnabled = prefs[Keys.MOBILE_OPTIMIZATION_ENABLED] ?: true,
            desktopModeEnabled = prefs[Keys.DESKTOP_MODE_ENABLED] ?: false,
            totalBlockedCount = prefs[Keys.TOTAL_BLOCKED_COUNT] ?: 0L,
            bookmarks = decodeBookmarks(prefs[Keys.BOOKMARKS_JSON]),
        )
    }

    suspend fun setAdBlockEnabled(enabled: Boolean) {
        context.dataStore.edit { it[Keys.AD_BLOCK_ENABLED] = enabled }
    }

    suspend fun setStrictRedirectBlock(enabled: Boolean) {
        context.dataStore.edit { it[Keys.STRICT_REDIRECT_BLOCK] = enabled }
    }

    suspend fun setMobileOptimizationEnabled(enabled: Boolean) {
        context.dataStore.edit { it[Keys.MOBILE_OPTIMIZATION_ENABLED] = enabled }
    }

    suspend fun setDesktopModeEnabled(enabled: Boolean) {
        context.dataStore.edit { it[Keys.DESKTOP_MODE_ENABLED] = enabled }
    }

    suspend fun incrementTotalBlockedCount(delta: Long = 1L) {
        context.dataStore.edit { prefs ->
            val current = prefs[Keys.TOTAL_BLOCKED_COUNT] ?: 0L
            prefs[Keys.TOTAL_BLOCKED_COUNT] = current + delta
        }
    }

    suspend fun toggleBookmark(title: String, url: String): Boolean {
        var added = false
        context.dataStore.edit { prefs ->
            val current = decodeBookmarks(prefs[Keys.BOOKMARKS_JSON]).toMutableList()
            val existingIndex = current.indexOfFirst { it.url == url }
            if (existingIndex >= 0) {
                current.removeAt(existingIndex)
                added = false
            } else {
                current.add(
                    0,
                    BookmarkItem(
                        title = title.ifBlank { url },
                        url = url,
                        addedAtMillis = System.currentTimeMillis(),
                    ),
                )
                added = true
            }
            prefs[Keys.BOOKMARKS_JSON] = encodeBookmarks(current)
        }
        return added
    }

    suspend fun removeBookmark(url: String) {
        context.dataStore.edit { prefs ->
            val current = decodeBookmarks(prefs[Keys.BOOKMARKS_JSON]).filterNot { it.url == url }
            prefs[Keys.BOOKMARKS_JSON] = encodeBookmarks(current)
        }
    }

    private fun decodeBookmarks(raw: String?): List<BookmarkItem> {
        if (raw.isNullOrBlank()) return emptyList()
        return runCatching {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val url = obj.optString("url")
                    if (url.isNotBlank()) {
                        add(
                            BookmarkItem(
                                title = obj.optString("title", url),
                                url = url,
                                addedAtMillis = obj.optLong("addedAtMillis", 0L),
                            ),
                        )
                    }
                }
            }
        }.getOrDefault(emptyList())
    }

    private fun encodeBookmarks(items: List<BookmarkItem>): String {
        val array = JSONArray()
        items.forEach { item ->
            val obj = JSONObject()
                .put("title", item.title)
                .put("url", item.url)
                .put("addedAtMillis", item.addedAtMillis)
            array.put(obj)
        }
        return array.toString()
    }
}
