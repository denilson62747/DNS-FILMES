package com.example.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.adblock.AdBlockEngine
import com.example.data.BookmarkItem
import com.example.data.UserPreferencesRepository
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

enum class BottomTab {
    HOME,
    MOVIES,
    SERIES,
    BOOKMARKS,
    PROFILE,
}

enum class ActiveSheet {
    NONE,
    SHIELD,
    BOOKMARKS,
    SEARCH,
    PROFILE,
}

sealed interface WebViewCommand {
    data class LoadUrl(val url: String) : WebViewCommand
    data object Reload : WebViewCommand
    data object StopLoading : WebViewCommand
    data object GoBack : WebViewCommand
    data object GoForward : WebViewCommand
    data object ClearCache : WebViewCommand
}

data class BrowserUiState(
    val currentUrl: String = AdBlockEngine.HOME_URL,
    val pageTitle: String = "DNS FILME",
    val isLoading: Boolean = true,
    val progress: Int = 0,
    val canGoBack: Boolean = false,
    val canGoForward: Boolean = false,
    val hasError: Boolean = false,
    val errorDescription: String? = null,
    val sessionBlockedCount: Int = 0,
    val totalBlockedCount: Long = 0L,
    val adBlockEnabled: Boolean = true,
    val strictRedirectBlock: Boolean = true,
    val mobileOptimizationEnabled: Boolean = true,
    val desktopModeEnabled: Boolean = false,
    val focusModeEnabled: Boolean = false,
    val bookmarks: List<BookmarkItem> = emptyList(),
    val searchHistory: List<String> = emptyList(),
    val moviesWatched: Int = 24,
    val seriesWatched: Int = 8,
    val hoursWatched: Int = 142,
    val selectedTab: BottomTab = BottomTab.HOME,
    val activeSheet: ActiveSheet = ActiveSheet.NONE,
    val statusNotice: String? = null,
    val showInstagramPrompt: Boolean = true,
) {
    val isBookmarked: Boolean
        get() = bookmarks.any { it.url == currentUrl }
}

class BrowserViewModel(application: Application) : AndroidViewModel(application) {

    private val repository = UserPreferencesRepository(application.applicationContext)

    private val _uiState = MutableStateFlow(BrowserUiState())
    val uiState: StateFlow<BrowserUiState> = _uiState.asStateFlow()

    private val _commands = MutableSharedFlow<WebViewCommand>(extraBufferCapacity = 16)
    val commands: SharedFlow<WebViewCommand> = _commands.asSharedFlow()

    private var wasBackgrounded = false
    private var suppressNextForegroundPrompt = false

    fun dismissInstagramPrompt() {
        _uiState.update { it.copy(showInstagramPrompt = false) }
    }

    fun onInstagramFollowClicked() {
        suppressNextForegroundPrompt = true
        _uiState.update { it.copy(showInstagramPrompt = false) }
    }

    fun onAppBackgrounded() {
        wasBackgrounded = true
    }

    fun onAppForegrounded() {
        if (!wasBackgrounded) return
        wasBackgrounded = false
        if (suppressNextForegroundPrompt) {
            suppressNextForegroundPrompt = false
            return
        }
        _uiState.update { it.copy(showInstagramPrompt = true) }
    }

    init {
        viewModelScope.launch {
            repository.preferencesFlow.collect { prefs ->
                _uiState.update { state ->
                    state.copy(
                        adBlockEnabled = prefs.adBlockEnabled,
                        strictRedirectBlock = prefs.strictRedirectBlock,
                        mobileOptimizationEnabled = prefs.mobileOptimizationEnabled,
                        desktopModeEnabled = prefs.desktopModeEnabled,
                        totalBlockedCount = prefs.totalBlockedCount,
                        bookmarks = prefs.bookmarks,
                        searchHistory = prefs.searchHistory,
                        moviesWatched = prefs.moviesWatched,
                        seriesWatched = prefs.seriesWatched,
                        hoursWatched = prefs.hoursWatched,
                    )
                }
            }
        }
    }

    fun onPageStarted(url: String) {
        _uiState.update {
            it.copy(
                currentUrl = url,
                isLoading = true,
                hasError = false,
                errorDescription = null,
            )
        }
    }

    fun onPageFinished(url: String, canGoBack: Boolean, canGoForward: Boolean) {
        val detectedTab = when {
            url.contains("/filmes", ignoreCase = true) -> BottomTab.MOVIES
            url.contains("/series", ignoreCase = true) -> BottomTab.SERIES
            url == AdBlockEngine.HOME_URL || url.trimEnd('/') == AdBlockEngine.HOME_URL.trimEnd('/') -> BottomTab.HOME
            else -> _uiState.value.selectedTab
        }
        _uiState.update {
            it.copy(
                currentUrl = url,
                isLoading = false,
                progress = 100,
                canGoBack = canGoBack,
                canGoForward = canGoForward,
                selectedTab = detectedTab,
            )
        }
    }

    fun onProgressChanged(progress: Int) {
        _uiState.update {
            it.copy(
                progress = progress,
                isLoading = progress in 1..99,
            )
        }
    }

    fun onTitleReceived(title: String?) {
        val raw = title?.trim().orEmpty()
        if (raw.isNotBlank() && !raw.startsWith("http")) {
            val sanitized = raw
                .replace(Regex("pobreflix(\\s*tv)?(\\.(now|com|tv|biz))?", RegexOption.IGNORE_CASE), "DNS FILME")
                .replace(Regex("pobre\\s*play", RegexOption.IGNORE_CASE), "DNS FILME")
                .replace(Regex("\\bdiscord\\b", RegexOption.IGNORE_CASE), "@denilson_13sp")
            _uiState.update { it.copy(pageTitle = sanitized) }
        }
    }

    fun onNavigationStateChanged(canGoBack: Boolean, canGoForward: Boolean) {
        _uiState.update { it.copy(canGoBack = canGoBack, canGoForward = canGoForward) }
    }

    fun onMainFrameError(description: String?) {
        _uiState.update {
            it.copy(
                isLoading = false,
                hasError = true,
                errorDescription = description,
            )
        }
    }

    fun onAdBlocked(showNotice: Boolean = false, noticeText: String? = null) {
        _uiState.update { state ->
            state.copy(
                sessionBlockedCount = state.sessionBlockedCount + 1,
                totalBlockedCount = state.totalBlockedCount + 1,
                statusNotice = if (showNotice && noticeText != null) noticeText else state.statusNotice,
            )
        }
        viewModelScope.launch {
            repository.incrementTotalBlockedCount(1L)
        }
    }

    fun clearStatusNotice() {
        _uiState.update { it.copy(statusNotice = null) }
    }

    fun showStatusNotice(message: String) {
        _uiState.update { it.copy(statusNotice = message) }
    }

    fun openSheet(sheet: ActiveSheet) {
        _uiState.update { it.copy(activeSheet = sheet) }
    }

    fun closeSheet() {
        _uiState.update { it.copy(activeSheet = ActiveSheet.NONE) }
    }

    fun selectTab(tab: BottomTab) {
        _uiState.update { it.copy(selectedTab = tab) }
        when (tab) {
            BottomTab.HOME -> {
                closeSheet()
                navigateHome()
            }
            BottomTab.MOVIES -> {
                closeSheet()
                openUrl("https://www.pobreflixtv.now/filmes/")
            }
            BottomTab.SERIES -> {
                closeSheet()
                openUrl("https://www.pobreflixtv.now/series/")
            }
            BottomTab.BOOKMARKS -> {
                openSheet(ActiveSheet.BOOKMARKS)
            }
            BottomTab.PROFILE -> {
                openSheet(ActiveSheet.PROFILE)
            }
        }
    }

    fun executeSearch(query: String) {
        val trimmed = query.trim()
        if (trimmed.isNotBlank()) {
            viewModelScope.launch {
                repository.addSearchHistory(trimmed)
            }
            closeSheet()
            val encoded = runCatching { java.net.URLEncoder.encode(trimmed, "UTF-8") }.getOrDefault(trimmed)
            openUrl("https://www.pobreflixtv.now/?s=$encoded")
        }
    }

    fun removeSearchHistoryItem(query: String) {
        viewModelScope.launch {
            repository.removeSearchHistoryItem(query)
        }
    }

    fun clearSearchHistory() {
        viewModelScope.launch {
            repository.clearSearchHistory()
        }
    }

    fun recordWatchTime(seconds: Int, isSeries: Boolean) {
        viewModelScope.launch {
            repository.recordWatchProgress(seconds, isSeries)
        }
    }

    fun navigateHome() {
        _uiState.update { it.copy(selectedTab = BottomTab.HOME) }
        _commands.tryEmit(WebViewCommand.LoadUrl(AdBlockEngine.HOME_URL))
    }

    fun openUrl(url: String) {
        closeSheet()
        _commands.tryEmit(WebViewCommand.LoadUrl(url))
    }

    fun reloadOrStop() {
        if (_uiState.value.isLoading) {
            _commands.tryEmit(WebViewCommand.StopLoading)
            _uiState.update { it.copy(isLoading = false) }
        } else {
            _commands.tryEmit(WebViewCommand.Reload)
        }
    }

    fun retryLoad() {
        _uiState.update { it.copy(hasError = false, errorDescription = null, isLoading = true) }
        _commands.tryEmit(WebViewCommand.Reload)
    }

    fun goBack() {
        _commands.tryEmit(WebViewCommand.GoBack)
    }

    fun goForward() {
        _commands.tryEmit(WebViewCommand.GoForward)
    }

    fun clearCache() {
        _commands.tryEmit(WebViewCommand.ClearCache)
    }

    fun toggleBookmark(addedMessage: String, removedMessage: String) {
        val current = _uiState.value
        val url = current.currentUrl
        val title = current.pageTitle
        viewModelScope.launch {
            val added = repository.toggleBookmark(title = title, url = url)
            showStatusNotice(if (added) addedMessage else removedMessage)
        }
    }

    fun removeBookmark(url: String) {
        viewModelScope.launch {
            repository.removeBookmark(url)
        }
    }

    fun setAdBlockEnabled(enabled: Boolean) {
        viewModelScope.launch {
            repository.setAdBlockEnabled(enabled)
            _commands.tryEmit(WebViewCommand.Reload)
        }
    }

    fun setStrictRedirectBlock(enabled: Boolean) {
        viewModelScope.launch {
            repository.setStrictRedirectBlock(enabled)
        }
    }

    fun setMobileOptimizationEnabled(enabled: Boolean) {
        viewModelScope.launch {
            repository.setMobileOptimizationEnabled(enabled)
            _commands.tryEmit(WebViewCommand.Reload)
        }
    }

    fun setDesktopModeEnabled(enabled: Boolean) {
        viewModelScope.launch {
            repository.setDesktopModeEnabled(enabled)
            _commands.tryEmit(WebViewCommand.Reload)
        }
    }

    fun setFocusModeEnabled(enabled: Boolean) {
        _uiState.update { it.copy(focusModeEnabled = enabled) }
    }
}
