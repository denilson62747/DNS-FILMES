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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.FullscreenExit
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Menu
import androidx.compose.material.icons.rounded.Shield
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
            AnimatedVisibility(
                visible = !uiState.focusModeEnabled && fullscreenView == null,
                enter = slideInVertically { -it } + fadeIn(),
                exit = slideOutVertically { -it } + fadeOut(),
            ) {
                TopCinemaBar(
                    isLoading = uiState.isLoading,
                    progress = uiState.progress,
                    onBrandClick = viewModel::navigateHome,
                    onOpenMenu = { viewModel.openSheet(ActiveSheet.SHIELD) },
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

                // Subtle floating button to exit Focus Mode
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

            // Minimal bottom bar with ONLY the Home ("casinha") button
            AnimatedVisibility(
                visible = !uiState.focusModeEnabled && fullscreenView == null,
                enter = slideInVertically { it } + fadeIn(),
                exit = slideOutVertically { it } + fadeOut(),
            ) {
                BottomHomeBar(
                    onHome = viewModel::navigateHome,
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

        // Modal sheets triggered from the top-right 3-line menu icon
        when (uiState.activeSheet) {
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
                onOpenInstagram = {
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
                        viewModel.openUrl(instaUrl)
                    }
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

            ActiveSheet.NONE -> Unit
        }

        // Instagram follow screen shown every time the user opens or returns to the app
        androidx.compose.animation.AnimatedVisibility(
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
private fun TopCinemaBar(
    isLoading: Boolean,
    progress: Int,
    onBrandClick: () -> Unit,
    onOpenMenu: () -> Unit,
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(CinemaObsidian)
            .statusBarsPadding(),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(start = 16.dp, end = 8.dp, top = 6.dp, bottom = 6.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            Text(
                text = "DNS FILME",
                fontFamily = OutfitFontFamily,
                fontWeight = FontWeight.Bold,
                fontSize = 23.sp,
                letterSpacing = 0.6.sp,
                color = CrimsonPrimary,
                modifier = Modifier
                    .clip(RoundedCornerShape(6.dp))
                    .clickable(onClick = onBrandClick)
                    .padding(vertical = 4.dp, horizontal = 2.dp),
            )

            IconButton(
                onClick = onOpenMenu,
                modifier = Modifier
                    .minimumInteractiveComponentSize()
                    .testTag("top_menu_button"),
            ) {
                Icon(
                    imageVector = Icons.Rounded.Menu,
                    contentDescription = stringResource(R.string.cd_menu),
                    tint = Color.White,
                    modifier = Modifier.size(28.dp),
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
private fun BottomHomeBar(
    onHome: () -> Unit,
) {
    Surface(
        color = CinemaSurface,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            HorizontalDivider(color = DividerSubtle, thickness = 0.5.dp)
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .padding(vertical = 6.dp),
                contentAlignment = Alignment.Center,
            ) {
                Column(
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .clip(RoundedCornerShape(12.dp))
                        .clickable(onClick = onHome)
                        .padding(horizontal = 24.dp, vertical = 4.dp)
                        .testTag("nav_home_button"),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(2.dp),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Home,
                        contentDescription = stringResource(R.string.cd_home),
                        tint = CrimsonPrimary,
                        modifier = Modifier.size(26.dp),
                    )
                    Text(
                        text = stringResource(R.string.cd_home),
                        style = MaterialTheme.typography.labelSmall,
                        color = CrimsonPrimary,
                    )
                }
            }
        }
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
