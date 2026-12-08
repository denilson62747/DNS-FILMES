package com.example.ui

import android.app.Activity
import android.content.pm.ActivityInfo
import android.view.View
import android.view.ViewGroup
import android.webkit.WebChromeClient
import android.widget.FrameLayout
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.FullscreenExit
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material.icons.rounded.Tv
import androidx.compose.material.icons.rounded.WifiOff
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.R
import com.example.adblock.AdBlockEngine
import com.example.ui.theme.CinemaObsidian
import com.example.ui.theme.CinemaSurface
import com.example.ui.theme.CinemaSurfaceElevated
import com.example.ui.theme.CrimsonContainer
import com.example.ui.theme.CrimsonPrimary
import com.example.ui.theme.CrimsonSoft
import com.example.ui.theme.DividerSubtle
import com.example.ui.theme.OutfitFontFamily
import com.example.ui.theme.ShieldGold
import com.example.ui.theme.TextMuted
import com.example.ui.theme.TextSecondary
import kotlinx.coroutines.delay

@Composable
fun BrowserScreen(
    viewModel: BrowserViewModel = viewModel(),
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val context = LocalContext.current
    val activity = context as? Activity

    var fullscreenView by remember { mutableStateOf<View?>(null) }
    var fullscreenCallback by remember { mutableStateOf<WebChromeClient.CustomViewCallback?>(null) }

    val exitFullscreen: () -> Unit = {
        fullscreenCallback?.onCustomViewHidden()
        fullscreenView = null
        fullscreenCallback = null
    }

    // Manage system bars & orientation during HTML5 fullscreen video playback
    DisposableEffect(fullscreenView) {
        val window = activity?.window
        val controller = window?.let { WindowCompat.getInsetsController(it, it.decorView) }
        if (fullscreenView != null) {
            controller?.systemBarsBehavior =
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            controller?.hide(WindowInsetsCompat.Type.systemBars())
            activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
        } else {
            controller?.show(WindowInsetsCompat.Type.systemBars())
            activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        }
        onDispose {
            controller?.show(WindowInsetsCompat.Type.systemBars())
            activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        }
    }

    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_STOP -> viewModel.onAppBackgrounded()
                Lifecycle.Event.ON_START -> viewModel.onAppForegrounded()
                else -> Unit
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
        }
    }

    // Auto-clear non-intrusive status notice pills
    LaunchedEffect(uiState.statusNotice) {
        if (uiState.statusNotice != null) {
            delay(2200)
            viewModel.clearStatusNotice()
        }
    }

    // Handle system back navigation cleanly
    BackHandler(
        enabled = fullscreenView != null ||
            uiState.showInstagramPrompt ||
            uiState.activeSheet != ActiveSheet.NONE ||
            uiState.focusModeEnabled ||
            uiState.canGoBack,
    ) {
        when {
            fullscreenView != null -> exitFullscreen()
            uiState.showInstagramPrompt -> viewModel.dismissInstagramPrompt()
            uiState.activeSheet != ActiveSheet.NONE -> viewModel.closeSheet()
            uiState.focusModeEnabled -> viewModel.setFocusModeEnabled(false)
            uiState.canGoBack -> viewModel.goBack()
        }
    }

    val popupBlockedNotice = stringResource(R.string.popup_blocked_notice)
    val cacheClearedNotice = stringResource(R.string.cache_cleared_notice)
    val bookmarkAddedNotice = stringResource(R.string.bookmark_added)
    val bookmarkRemovedNotice = stringResource(R.string.bookmark_removed)

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(CinemaObsidian),
    ) {
        Column(modifier = Modifier.fillMaxSize()) {
            // Modern Netflix Top Bar
            AnimatedVisibility(
                visible = !uiState.focusModeEnabled && fullscreenView == null,
                enter = slideInVertically { -it } + fadeIn(),
                exit = slideOutVertically { -it } + fadeOut(),
            ) {
                TopNetflixBar(
                    isLoading = uiState.isLoading,
                    progress = uiState.progress,
                    moviesWatched = uiState.moviesWatched,
                    seriesWatched = uiState.seriesWatched,
                    totalWatchedSeconds = uiState.totalWatchedSeconds,
                    onOpenHistory = { viewModel.openSheet(ActiveSheet.HISTORY) },
                    onOpenShield = { viewModel.openSheet(ActiveSheet.SHIELD) },
                )
            }

            Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .let { mod ->
                        if (uiState.focusModeEnabled) mod.statusBarsPadding() else mod
                    },
            ) {
                CinemaWebView(
                    initialUrl = AdBlockEngine.HOME_URL,
                    adBlockEnabled = uiState.adBlockEnabled,
                    strictRedirectBlock = uiState.strictRedirectBlock,
                    mobileOptimizationEnabled = uiState.mobileOptimizationEnabled,
                    desktopModeEnabled = uiState.desktopModeEnabled,
                    commands = viewModel.commands,
                    popupBlockedNotice = popupBlockedNotice,
                    cacheClearedNotice = cacheClearedNotice,
                    onPageStarted = viewModel::onPageStarted,
                    onPageFinished = viewModel::onPageFinished,
                    onProgressChanged = viewModel::onProgressChanged,
                    onTitleReceived = viewModel::onTitleReceived,
                    onNavigationStateChanged = viewModel::onNavigationStateChanged,
                    onMainFrameError = viewModel::onMainFrameError,
                    onAdBlocked = viewModel::onAdBlocked,
                    onShowNotice = viewModel::showStatusNotice,
                    onEnterFullscreen = { view, callback ->
                        fullscreenView = view
                        fullscreenCallback = callback
                    },
                    onExitFullscreen = {
                        fullscreenView = null
                        fullscreenCallback = null
                    },
                    onPlaybackSample = viewModel::onPlaybackSample,
                    onPlaybackEnded = viewModel::onPlaybackEnded,
                    onServerChanged = viewModel::onServerChanged,
                    onExternalPlayerDetected = viewModel::onExternalPlayerDetected,
                    onFlushPlayback = viewModel::onFlushPlayback,
                    modifier = Modifier.fillMaxSize(),
                )

                // Error overlay when page cannot be loaded
                if (uiState.hasError) {
                    ErrorStateOverlay(
                        errorDescription = uiState.errorDescription,
                        onRetry = viewModel::retryLoad,
                        onOpenHome = viewModel::navigateHome,
                    )
                }

                // Floating notice pill (e.g. popup blocked / bookmark saved)
                androidx.compose.animation.AnimatedVisibility(
                    visible = uiState.statusNotice != null && fullscreenView == null,
                    enter = fadeIn() + slideInVertically { it / 2 },
                    exit = fadeOut() + slideOutVertically { it / 2 },
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .padding(bottom = 14.dp, start = 16.dp, end = 16.dp),
                ) {
                    Surface(
                        color = CinemaSurfaceElevated.copy(alpha = 0.95f),
                        shape = CircleShape,
                        tonalElevation = 6.dp,
                        modifier = Modifier.border(1.dp, DividerSubtle, CircleShape),
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Shield,
                                contentDescription = null,
                                tint = ShieldGold,
                                modifier = Modifier.size(16.dp),
                            )
                            Text(
                                text = uiState.statusNotice.orEmpty(),
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onSurface,
                            )
                        }
                    }
                }

                // Floating button to exit Focus Mode
                if (uiState.focusModeEnabled && fullscreenView == null) {
                    Surface(
                        onClick = { viewModel.setFocusModeEnabled(false) },
                        color = CinemaSurfaceElevated.copy(alpha = 0.85f),
                        shape = CircleShape,
                        modifier = Modifier
                            .align(Alignment.BottomEnd)
                            .navigationBarsPadding()
                            .padding(16.dp)
                            .minimumInteractiveComponentSize()
                            .border(1.dp, DividerSubtle, CircleShape)
                            .testTag("exit_focus_mode_button"),
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.FullscreenExit,
                                contentDescription = stringResource(R.string.cd_cinema_mode),
                                tint = Color.White,
                                modifier = Modifier.size(18.dp),
                            )
                            Text(
                                text = stringResource(R.string.exit_cinema_hint),
                                style = MaterialTheme.typography.labelSmall,
                                color = Color.White,
                            )
                        }
                    }
                }
            }

            // Modern 5-tab Netflix Bottom Navigation Bar
            AnimatedVisibility(
                visible = !uiState.focusModeEnabled && fullscreenView == null,
                enter = slideInVertically { it } + fadeIn(),
                exit = slideOutVertically { it } + fadeOut(),
            ) {
                BottomNetflixBar(
                    selectedTab = uiState.selectedTab,
                    onSelectTab = viewModel::selectTab,
                )
            }
        }

        // Fullscreen HTML5 video container
        val activeCustomView = fullscreenView
        if (activeCustomView != null) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color.Black),
            ) {
                AndroidView(
                    factory = { ctx ->
                        FrameLayout(ctx).apply {
                            (activeCustomView.parent as? ViewGroup)?.removeView(activeCustomView)
                            addView(
                                activeCustomView,
                                FrameLayout.LayoutParams(
                                    ViewGroup.LayoutParams.MATCH_PARENT,
                                    ViewGroup.LayoutParams.MATCH_PARENT,
                                ),
                            )
                        }
                    },
                    modifier = Modifier.fillMaxSize(),
                )
            }
        }

        // Modal Sheets
        when (uiState.activeSheet) {
            ActiveSheet.SEARCH -> NetflixSearchSheet(
                searchHistory = uiState.searchHistory,
                onDismiss = viewModel::closeSheet,
                onSearch = viewModel::executeSearch,
                onRemoveHistoryItem = viewModel::removeSearchHistoryItem,
                onClearHistory = viewModel::clearSearchHistory,
            )

            ActiveSheet.PROFILE -> NetflixProfileSheet(
                uiState = uiState,
                onDismiss = viewModel::closeSheet,
                onOpenHistory = { viewModel.openSheet(ActiveSheet.HISTORY) },
                onOpenInstagram = {
                    openInstagramProfile(
                        context = context,
                        onOpenInWebView = viewModel::openUrl,
                    )
                },
                onToggleAdBlock = viewModel::setAdBlockEnabled,
                onToggleStrictRedirect = viewModel::setStrictRedirectBlock,
                onToggleMobileOpt = viewModel::setMobileOptimizationEnabled,
                onToggleDesktopMode = viewModel::setDesktopModeEnabled,
                onToggleFocusMode = viewModel::setFocusModeEnabled,
                onClearCache = viewModel::clearCache,
            )

            ActiveSheet.SHIELD -> ShieldSettingsSheet(
                uiState = uiState,
                onDismiss = viewModel::closeSheet,
                onGoBack = viewModel::goBack,
                onGoForward = viewModel::goForward,
                onReloadOrStop = viewModel::reloadOrStop,
                onToggleBookmark = {
                    viewModel.toggleBookmark(bookmarkAddedNotice, bookmarkRemovedNotice)
                },
                onOpenBookmarks = { viewModel.openSheet(ActiveSheet.BOOKMARKS) },
                onOpenHistory = { viewModel.openSheet(ActiveSheet.HISTORY) },
                onOpenInstagram = {
                    openInstagramProfile(
                        context = context,
                        onOpenInWebView = viewModel::openUrl,
                    )
                },
                onToggleAdBlock = viewModel::setAdBlockEnabled,
                onToggleStrictRedirect = viewModel::setStrictRedirectBlock,
                onToggleMobileOpt = viewModel::setMobileOptimizationEnabled,
                onToggleDesktopMode = viewModel::setDesktopModeEnabled,
                onToggleFocusMode = viewModel::setFocusModeEnabled,
                onClearCache = viewModel::clearCache,
            )

            ActiveSheet.BOOKMARKS -> BookmarksSheet(
                bookmarks = uiState.bookmarks,
                onDismiss = viewModel::closeSheet,
                onSelectBookmark = { item -> viewModel.openUrl(item.url) },
                onRemoveBookmark = { item -> viewModel.removeBookmark(item.url) },
            )

            ActiveSheet.HISTORY -> PlaybackHistorySheet(
                uiState = uiState,
                onDismiss = viewModel::closeSheet,
                onSwitchProfile = viewModel::switchUserProfile,
                onCreateProfile = viewModel::createUserProfile,
                onClearHistory = viewModel::clearCurrentUserHistory,
            )

            ActiveSheet.NONE -> Unit
        }

        // Instagram follow screen shown on first entry
        AnimatedVisibility(
            visible = uiState.showInstagramPrompt && fullscreenView == null,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            InstagramFollowOverlay(
                onFollowClick = {
                    viewModel.onInstagramFollowClicked()
                    openInstagramProfile(
                        context = context,
                        onOpenInWebView = viewModel::openUrl,
                    )
                },
                onContinueClick = viewModel::dismissInstagramPrompt,
            )
        }
    }
}

private fun openInstagramProfile(
    context: android.content.Context,
    onOpenInWebView: (String) -> Unit,
) {
    val instaUrl = "https://www.instagram.com/denilson_13sp/"
    val launchedNative = runCatching {
        val intent = android.content.Intent(
            android.content.Intent.ACTION_VIEW,
            android.net.Uri.parse(instaUrl),
        ).apply {
            setPackage("com.instagram.android")
        }
        context.startActivity(intent)
        true
    }.getOrDefault(false)
    if (!launchedNative) {
        onOpenInWebView(instaUrl)
    }
}

@Composable
private fun TopNetflixBar(
    isLoading: Boolean,
    progress: Int,
    moviesWatched: Int,
    seriesWatched: Int,
    totalWatchedSeconds: Long,
    onOpenHistory: () -> Unit,
    onOpenShield: () -> Unit,
) {
    val durationLabel = formatCompactDuration(totalWatchedSeconds)

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(CinemaObsidian)
            .statusBarsPadding(),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(start = 12.dp, end = 8.dp, top = 6.dp, bottom = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            // Real Streaming Stats Card (Replacing DNS FILME) — opens History & Real Tracking sheet
            Surface(
                onClick = onOpenHistory,
                color = CinemaSurfaceElevated,
                shape = RoundedCornerShape(10.dp),
                modifier = Modifier
                    .border(1.dp, DividerSubtle, RoundedCornerShape(10.dp))
                    .testTag("streaming_stats_pill"),
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Text(text = "🎬", fontSize = 11.sp)
                        Text(
                            text = "$moviesWatched filmes",
                            style = MaterialTheme.typography.labelSmall,
                            color = Color.White,
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.sp,
                        )
                    }

                    Text(text = "•", color = TextMuted, fontSize = 10.sp)

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Text(text = "📺", fontSize = 11.sp)
                        Text(
                            text = "$seriesWatched séries",
                            style = MaterialTheme.typography.labelSmall,
                            color = Color.White,
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.sp,
                        )
                    }

                    Text(text = "•", color = TextMuted, fontSize = 10.sp)

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Text(text = "⏱️", fontSize = 11.sp)
                        Text(
                            text = durationLabel,
                            style = MaterialTheme.typography.labelSmall,
                            color = CrimsonPrimary,
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.sp,
                        )
                    }
                }
            }

            // Shield / Settings Quick Access
            IconButton(
                onClick = onOpenShield,
                modifier = Modifier
                    .minimumInteractiveComponentSize()
                    .testTag("top_shield_button"),
            ) {
                Icon(
                    imageVector = Icons.Rounded.Shield,
                    contentDescription = stringResource(R.string.cd_shield),
                    tint = Color.White,
                    modifier = Modifier.size(22.dp),
                )
            }
        }

        if (isLoading) {
            LinearProgressIndicator(
                progress = { (progress.coerceIn(5, 100)) / 100f },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(2.dp),
                color = CrimsonPrimary,
                trackColor = CinemaSurfaceElevated,
            )
        } else {
            HorizontalDivider(color = DividerSubtle.copy(alpha = 0.6f), thickness = 0.5.dp)
        }
    }
}


@Composable
private fun BottomNetflixBar(
    selectedTab: BottomTab,
    onSelectTab: (BottomTab) -> Unit,
) {
    Surface(
        color = CinemaSurface,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            HorizontalDivider(color = DividerSubtle, thickness = 0.5.dp)
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .padding(vertical = 4.dp),
                horizontalArrangement = Arrangement.SpaceAround,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                NetflixTabItem(
                    icon = Icons.Rounded.Home,
                    label = stringResource(R.string.tab_home),
                    selected = selectedTab == BottomTab.HOME,
                    onClick = { onSelectTab(BottomTab.HOME) },
                    testTag = "bottom_tab_home",
                )
                NetflixTabItem(
                    icon = Icons.Rounded.Movie,
                    label = stringResource(R.string.tab_movies),
                    selected = selectedTab == BottomTab.MOVIES,
                    onClick = { onSelectTab(BottomTab.MOVIES) },
                    testTag = "bottom_tab_movies",
                )
                NetflixTabItem(
                    icon = Icons.Rounded.Tv,
                    label = stringResource(R.string.tab_series),
                    selected = selectedTab == BottomTab.SERIES,
                    onClick = { onSelectTab(BottomTab.SERIES) },
                    testTag = "bottom_tab_series",
                )
                NetflixTabItem(
                    icon = Icons.Rounded.Bookmark,
                    label = stringResource(R.string.tab_bookmarks),
                    selected = selectedTab == BottomTab.BOOKMARKS,
                    onClick = { onSelectTab(BottomTab.BOOKMARKS) },
                    testTag = "bottom_tab_bookmarks",
                )
                NetflixTabItem(
                    icon = Icons.Rounded.Person,
                    label = stringResource(R.string.tab_profile),
                    selected = selectedTab == BottomTab.PROFILE,
                    onClick = { onSelectTab(BottomTab.PROFILE) },
                    testTag = "bottom_tab_profile",
                )
            }
        }
    }
}

@Composable
private fun NetflixTabItem(
    icon: ImageVector,
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String,
) {
    Column(
        modifier = Modifier
            .minimumInteractiveComponentSize()
            .clip(RoundedCornerShape(8.dp))
            .clickable(onClick = onClick)
            .padding(horizontal = 8.dp, vertical = 4.dp)
            .testTag(testTag),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        Icon(
            imageVector = icon,
            contentDescription = label,
            tint = if (selected) CrimsonPrimary else TextMuted,
            modifier = Modifier.size(22.dp),
        )
        Text(
            text = label,
            style = MaterialTheme.typography.labelSmall,
            fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal,
            color = if (selected) Color.White else TextMuted,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            fontSize = 10.sp,
        )
    }
}

@Composable
private fun ErrorStateOverlay(
    errorDescription: String?,
    onRetry: () -> Unit,
    onOpenHome: () -> Unit,
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(CinemaObsidian)
            .padding(24.dp),
        contentAlignment = Alignment.Center,
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 420.dp)
                .clip(RoundedCornerShape(20.dp))
                .background(CinemaSurfaceElevated)
                .border(1.dp, DividerSubtle, RoundedCornerShape(20.dp))
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Box(
                modifier = Modifier
                    .size(56.dp)
                    .clip(CircleShape)
                    .background(CrimsonContainer),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = Icons.Rounded.WifiOff,
                    contentDescription = null,
                    tint = CrimsonSoft,
                    modifier = Modifier.size(28.dp),
                )
            }

            Text(
                text = stringResource(R.string.error_title),
                style = MaterialTheme.typography.titleMedium,
                textAlign = TextAlign.Center,
            )

            Text(
                text = stringResource(R.string.error_subtitle),
                style = MaterialTheme.typography.bodyMedium,
                color = TextSecondary,
                textAlign = TextAlign.Center,
            )

            if (!errorDescription.isNullOrBlank()) {
                Text(
                    text = errorDescription,
                    style = MaterialTheme.typography.bodySmall,
                    color = TextSecondary.copy(alpha = 0.75f),
                    textAlign = TextAlign.Center,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                )
            }

            Spacer(modifier = Modifier.height(4.dp))

            Button(
                onClick = onRetry,
                colors = ButtonDefaults.buttonColors(containerColor = CrimsonPrimary),
                shape = RoundedCornerShape(12.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("error_retry_button"),
            ) {
                Text(
                    text = stringResource(R.string.retry_button),
                    style = MaterialTheme.typography.labelMedium,
                    color = Color.White,
                )
            }

            OutlinedButton(
                onClick = onOpenHome,
                shape = RoundedCornerShape(12.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("error_home_button"),
            ) {
                Text(
                    text = stringResource(R.string.open_home_button),
                    style = MaterialTheme.typography.labelMedium,
                )
            }
        }
    }
}

@Composable
private fun InstagramFollowOverlay(
    onFollowClick: () -> Unit,
    onContinueClick: () -> Unit,
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.92f))
            .clickable(enabled = true, onClick = {})
            .statusBarsPadding()
            .navigationBarsPadding()
            .padding(24.dp),
        contentAlignment = Alignment.Center,
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 420.dp)
                .clip(RoundedCornerShape(24.dp))
                .background(CinemaSurfaceElevated)
                .border(1.dp, DividerSubtle, RoundedCornerShape(24.dp))
                .padding(horizontal = 24.dp, vertical = 28.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Box(
                modifier = Modifier
                    .size(72.dp)
                    .clip(RoundedCornerShape(20.dp))
                    .background(
                        Brush.linearGradient(
                            colors = listOf(
                                Color(0xFFF58529),
                                Color(0xFFDD2A7B),
                                Color(0xFF8134AF),
                            ),
                        ),
                    ),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "IG",
                    fontFamily = OutfitFontFamily,
                    fontWeight = FontWeight.Bold,
                    fontSize = 28.sp,
                    color = Color.White,
                )
            }

            Text(
                text = stringResource(R.string.insta_prompt_badge),
                style = MaterialTheme.typography.labelSmall,
                color = CrimsonSoft,
                letterSpacing = 1.2.sp,
            )

            Text(
                text = stringResource(R.string.insta_prompt_title),
                style = MaterialTheme.typography.titleLarge,
                color = Color.White,
                textAlign = TextAlign.Center,
            )

            Text(
                text = stringResource(R.string.insta_prompt_subtitle),
                style = MaterialTheme.typography.bodyMedium,
                color = TextSecondary,
                textAlign = TextAlign.Center,
            )

            Spacer(modifier = Modifier.height(6.dp))

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(50.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(
                        Brush.horizontalGradient(
                            colors = listOf(
                                Color(0xFFF58529),
                                Color(0xFFDD2A7B),
                                Color(0xFF8134AF),
                            ),
                        ),
                    )
                    .clickable(onClick = onFollowClick)
                    .testTag("insta_prompt_follow_button"),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = stringResource(R.string.insta_prompt_cta),
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold,
                    color = Color.White,
                )
            }

            OutlinedButton(
                onClick = onContinueClick,
                shape = RoundedCornerShape(14.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("insta_prompt_skip_button"),
            ) {
                Text(
                    text = stringResource(R.string.insta_prompt_skip),
                    style = MaterialTheme.typography.labelMedium,
                    color = TextSecondary,
                )
            }
        }
    }
}
