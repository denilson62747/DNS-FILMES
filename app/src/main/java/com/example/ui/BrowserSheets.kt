package com.example.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.ArrowForward
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.outlined.BookmarkBorder
import androidx.compose.material.icons.outlined.DeleteOutline
import androidx.compose.material.icons.rounded.AdUnits
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.Bookmarks
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.CleaningServices
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.DesktopWindows
import androidx.compose.material.icons.rounded.Fullscreen
import androidx.compose.material.icons.rounded.History
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.LinkOff
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.PhoneAndroid
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material.icons.rounded.Tv
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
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
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.data.BookmarkItem
import com.example.tracking.ContentProgress
import com.example.tracking.ContentType
import com.example.tracking.PlaybackObservability
import com.example.tracking.WatchSession
import com.example.ui.theme.CinemaObsidian
import com.example.ui.theme.CinemaSurface
import com.example.ui.theme.CinemaSurfaceElevated
import com.example.ui.theme.CinemaSurfaceHighlight
import com.example.ui.theme.CrimsonContainer
import com.example.ui.theme.CrimsonPrimary
import com.example.ui.theme.CrimsonSoft
import com.example.ui.theme.DividerSubtle
import com.example.ui.theme.OutfitFontFamily
import com.example.ui.theme.ShieldEmerald
import com.example.ui.theme.ShieldGold
import com.example.ui.theme.TextSecondary
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NetflixSearchSheet(
    searchHistory: List<String>,
    onDismiss: () -> Unit,
    onSearch: (String) -> Unit,
    onRemoveHistoryItem: (String) -> Unit,
    onClearHistory: () -> Unit,
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    var text by remember { mutableStateOf("") }

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = CinemaSurface,
        contentColor = MaterialTheme.colorScheme.onSurface,
        contentWindowInsets = { WindowInsets(0, 0, 0, 0) },
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .widthIn(max = 600.dp)
                .align(Alignment.CenterHorizontally)
                .navigationBarsPadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            // Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(CrimsonPrimary),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Search,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(20.dp),
                        )
                    }
                    Text(
                        text = stringResource(R.string.search_title),
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }

                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(34.dp),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = stringResource(R.string.action_stop),
                        tint = TextSecondary,
                    )
                }
            }

            // Modern Netflix Search Input Bar
            TextField(
                value = text,
                onValueChange = { text = it },
                placeholder = {
                    Text(
                        text = stringResource(R.string.search_placeholder),
                        style = MaterialTheme.typography.bodyMedium,
                        color = TextSecondary.copy(alpha = 0.7f),
                    )
                },
                leadingIcon = {
                    Icon(
                        imageVector = Icons.Rounded.Search,
                        contentDescription = null,
                        tint = CrimsonPrimary,
                    )
                },
                trailingIcon = {
                    if (text.isNotBlank()) {
                        IconButton(onClick = { text = "" }) {
                            Icon(
                                imageVector = Icons.Rounded.Close,
                                contentDescription = null,
                                tint = TextSecondary,
                            )
                        }
                    }
                },
                singleLine = true,
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(
                    onSearch = {
                        if (text.isNotBlank()) {
                            onSearch(text)
                        }
                    },
                ),
                shape = RoundedCornerShape(14.dp),
                colors = TextFieldDefaults.colors(
                    focusedContainerColor = CinemaSurfaceElevated,
                    unfocusedContainerColor = CinemaSurfaceElevated,
                    focusedIndicatorColor = Color.Transparent,
                    unfocusedIndicatorColor = Color.Transparent,
                    cursorColor = CrimsonPrimary,
                    focusedTextColor = Color.White,
                    unfocusedTextColor = Color.White,
                ),
                modifier = Modifier
                    .fillMaxWidth()
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .testTag("netflix_search_input"),
            )

            // Submit Button
            if (text.isNotBlank()) {
                Button(
                    onClick = { onSearch(text) },
                    colors = ButtonDefaults.buttonColors(containerColor = CrimsonPrimary),
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .testTag("netflix_search_submit_button"),
                ) {
                    Text(
                        text = stringResource(R.string.search_title),
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.Bold,
                        color = Color.White,
                    )
                }
            }

            // Quick Category Shortcuts
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = stringResource(R.string.search_categories_title),
                    style = MaterialTheme.typography.labelLarge,
                    color = TextSecondary,
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    CategoryPill(title = stringResource(R.string.cat_action), onClick = { onSearch("acao") }, modifier = Modifier.weight(1f))
                    CategoryPill(title = stringResource(R.string.cat_comedy), onClick = { onSearch("comedia") }, modifier = Modifier.weight(1f))
                    CategoryPill(title = stringResource(R.string.cat_horror), onClick = { onSearch("terror") }, modifier = Modifier.weight(1f))
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    CategoryPill(title = stringResource(R.string.cat_animation), onClick = { onSearch("animacao") }, modifier = Modifier.weight(1f))
                    CategoryPill(title = stringResource(R.string.cat_scifi), onClick = { onSearch("ficcao") }, modifier = Modifier.weight(1f))
                }
            }

            // Search History
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = stringResource(R.string.search_recent_title),
                        style = MaterialTheme.typography.labelLarge,
                        color = TextSecondary,
                    )
                    if (searchHistory.isNotEmpty()) {
                        Text(
                            text = stringResource(R.string.search_clear_history),
                            style = MaterialTheme.typography.labelSmall,
                            color = CrimsonSoft,
                            modifier = Modifier
                                .clip(RoundedCornerShape(4.dp))
                                .clickable(onClick = onClearHistory)
                                .padding(4.dp),
                        )
                    }
                }

                if (searchHistory.isEmpty()) {
                    Text(
                        text = stringResource(R.string.search_empty_history),
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary.copy(alpha = 0.6f),
                    )
                } else {
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        searchHistory.forEach { query ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(CinemaSurfaceElevated)
                                    .border(1.dp, DividerSubtle, RoundedCornerShape(10.dp))
                                    .clickable { onSearch(query) }
                                    .padding(start = 12.dp, end = 6.dp, top = 8.dp, bottom = 8.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween,
                            ) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                                    modifier = Modifier.weight(1f),
                                ) {
                                    Icon(
                                        imageVector = Icons.Rounded.History,
                                        contentDescription = null,
                                        tint = TextSecondary,
                                        modifier = Modifier.size(16.dp),
                                    )
                                    Text(
                                        text = query,
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = Color.White,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                }
                                IconButton(
                                    onClick = { onRemoveHistoryItem(query) },
                                    modifier = Modifier.size(32.dp),
                                ) {
                                    Icon(
                                        imageVector = Icons.Rounded.Close,
                                        contentDescription = null,
                                        tint = TextSecondary,
                                        modifier = Modifier.size(16.dp),
                                    )
                                }
                            }
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))
        }
    }
}

@Composable
private fun CategoryPill(
    title: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Surface(
        onClick = onClick,
        color = CinemaSurfaceElevated,
        shape = RoundedCornerShape(10.dp),
        modifier = modifier.border(1.dp, DividerSubtle, RoundedCornerShape(10.dp)),
    ) {
        Box(
            modifier = Modifier.padding(vertical = 10.dp, horizontal = 8.dp),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = title,
                style = MaterialTheme.typography.labelSmall,
                color = Color.White,
                fontWeight = FontWeight.Medium,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NetflixProfileSheet(
    uiState: BrowserUiState,
    onDismiss: () -> Unit,
    onOpenHistory: () -> Unit,
    onOpenInstagram: () -> Unit,
    onToggleAdBlock: (Boolean) -> Unit,
    onToggleStrictRedirect: (Boolean) -> Unit,
    onToggleMobileOpt: (Boolean) -> Unit,
    onToggleDesktopMode: (Boolean) -> Unit,
    onToggleFocusMode: (Boolean) -> Unit,
    onClearCache: () -> Unit,
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = CinemaSurface,
        contentColor = MaterialTheme.colorScheme.onSurface,
        contentWindowInsets = { WindowInsets(0, 0, 0, 0) },
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .widthIn(max = 600.dp)
                .align(Alignment.CenterHorizontally)
                .verticalScroll(rememberScrollState())
                .navigationBarsPadding()
                .padding(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            // Header with Netflix VIP Avatar
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                Box(
                    modifier = Modifier
                        .size(54.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .background(CinemaObsidian)
                        .border(1.5.dp, CrimsonPrimary, RoundedCornerShape(14.dp)),
                    contentAlignment = Alignment.Center,
                ) {
                    Image(
                        painter = painterResource(id = R.drawable.ic_denflix_logo),
                        contentDescription = stringResource(R.string.app_name),
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.fillMaxSize(),
                    )
                }

                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = stringResource(R.string.profile_title),
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = stringResource(R.string.profile_plan_label),
                        style = MaterialTheme.typography.bodySmall,
                        color = CrimsonSoft,
                        fontWeight = FontWeight.SemiBold,
                    )
                }

                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(34.dp),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = stringResource(R.string.action_stop),
                        tint = TextSecondary,
                    )
                }
            }

            // Instagram @denilson_13sp Card
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .clickable {
                        onDismiss()
                        onOpenInstagram()
                    }
                    .padding(horizontal = 14.dp, vertical = 12.dp)
                    .testTag("menu_open_instagram_button"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Box(
                    modifier = Modifier
                        .size(36.dp)
                        .clip(RoundedCornerShape(10.dp))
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
                        style = MaterialTheme.typography.labelMedium,
                        color = Color.White,
                        fontWeight = FontWeight.Bold,
                    )
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = stringResource(R.string.instagram_title),
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = stringResource(R.string.instagram_handle),
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                    )
                }
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowRight,
                    contentDescription = null,
                    tint = TextSecondary,
                )
            }

            // Real Watch History & Stats Card
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .clickable(onClick = onOpenHistory)
                    .padding(horizontal = 14.dp, vertical = 14.dp)
                    .testTag("profile_open_history_button"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Icon(
                    imageVector = Icons.Rounded.History,
                    contentDescription = null,
                    tint = CrimsonPrimary,
                    modifier = Modifier.size(22.dp),
                )
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = stringResource(R.string.history_title),
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = "${uiState.activeUserDisplayName} • ${uiState.moviesWatched} filmes • ${uiState.seriesWatched} séries • ${formatCompactDuration(uiState.totalWatchedSeconds)}",
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowRight,
                    contentDescription = null,
                    tint = TextSecondary,
                )
            }

            // Ad-block stats
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                StatCard(
                    value = uiState.sessionBlockedCount.toString(),
                    label = stringResource(R.string.stat_blocked_session),
                    accent = ShieldGold,
                    modifier = Modifier.weight(1f),
                )
                StatCard(
                    value = uiState.totalBlockedCount.toString(),
                    label = stringResource(R.string.stat_blocked_total),
                    accent = ShieldEmerald,
                    modifier = Modifier.weight(1f),
                )
            }

            // Protection & Playback Settings Toggles
            Text(
                text = stringResource(R.string.profile_appearance_title),
                style = MaterialTheme.typography.labelLarge,
                color = TextSecondary,
            )

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(16.dp)),
            ) {
                SettingToggleRow(
                    icon = Icons.Rounded.AdUnits,
                    title = stringResource(R.string.toggle_adblock),
                    subtitle = stringResource(R.string.toggle_adblock_desc),
                    checked = uiState.adBlockEnabled,
                    onCheckedChange = onToggleAdBlock,
                    testTag = "toggle_adblock_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.LinkOff,
                    title = stringResource(R.string.toggle_strict_redirects),
                    subtitle = stringResource(R.string.toggle_strict_redirects_desc),
                    checked = uiState.strictRedirectBlock,
                    enabled = uiState.adBlockEnabled,
                    onCheckedChange = onToggleStrictRedirect,
                    testTag = "toggle_strict_redirect_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.PhoneAndroid,
                    title = stringResource(R.string.toggle_mobile_opt),
                    subtitle = stringResource(R.string.toggle_mobile_opt_desc),
                    checked = uiState.mobileOptimizationEnabled,
                    onCheckedChange = onToggleMobileOpt,
                    testTag = "toggle_mobile_opt_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.DesktopWindows,
                    title = stringResource(R.string.toggle_desktop_mode),
                    subtitle = stringResource(R.string.toggle_desktop_mode_desc),
                    checked = uiState.desktopModeEnabled,
                    onCheckedChange = onToggleDesktopMode,
                    testTag = "toggle_desktop_mode_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.Fullscreen,
                    title = stringResource(R.string.toggle_cinema_focus),
                    subtitle = stringResource(R.string.toggle_cinema_focus_desc),
                    checked = uiState.focusModeEnabled,
                    onCheckedChange = {
                        onToggleFocusMode(it)
                        if (it) onDismiss()
                    },
                    testTag = "toggle_focus_mode_switch",
                )
            }

            // Clear Cache Action
            OutlinedButton(
                onClick = {
                    onClearCache()
                    onDismiss()
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("clear_cache_button"),
                shape = RoundedCornerShape(12.dp),
            ) {
                Icon(
                    imageVector = Icons.Rounded.CleaningServices,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                )
                Spacer(modifier = Modifier.width(8.dp))
                Text(
                    text = stringResource(R.string.clear_cache_button),
                    style = MaterialTheme.typography.labelMedium,
                )
            }

            // About App Section
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                Text(
                    text = stringResource(R.string.profile_version),
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold,
                    color = Color.White,
                )
                Text(
                    text = stringResource(R.string.profile_creator),
                    style = MaterialTheme.typography.bodySmall,
                    color = TextSecondary,
                )
            }

            Spacer(modifier = Modifier.height(8.dp))
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ShieldSettingsSheet(
    uiState: BrowserUiState,
    onDismiss: () -> Unit,
    onGoBack: () -> Unit,
    onGoForward: () -> Unit,
    onReloadOrStop: () -> Unit,
    onToggleBookmark: () -> Unit,
    onOpenBookmarks: () -> Unit,
    onOpenHistory: () -> Unit,
    onOpenInstagram: () -> Unit,
    onToggleAdBlock: (Boolean) -> Unit,
    onToggleStrictRedirect: (Boolean) -> Unit,
    onToggleMobileOpt: (Boolean) -> Unit,
    onToggleDesktopMode: (Boolean) -> Unit,
    onToggleFocusMode: (Boolean) -> Unit,
    onClearCache: () -> Unit,
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = CinemaSurface,
        contentColor = MaterialTheme.colorScheme.onSurface,
        contentWindowInsets = { WindowInsets(0, 0, 0, 0) },
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .widthIn(max = 600.dp)
                .align(Alignment.CenterHorizontally)
                .verticalScroll(rememberScrollState())
                .navigationBarsPadding()
                .padding(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            // Header: Menu & Controles + Current Page Title
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(
                            Brush.linearGradient(
                                colors = listOf(CrimsonPrimary, CrimsonContainer),
                            ),
                        ),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Shield,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(24.dp),
                    )
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = stringResource(R.string.menu_title),
                        style = MaterialTheme.typography.titleMedium,
                    )
                    Text(
                        text = uiState.pageTitle,
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }

            // Quick navigation & page actions
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                QuickActionTile(
                    icon = Icons.AutoMirrored.Rounded.ArrowBack,
                    label = stringResource(R.string.action_back),
                    enabled = uiState.canGoBack,
                    onClick = {
                        onGoBack()
                        onDismiss()
                    },
                    testTag = "menu_back_button",
                    modifier = Modifier.weight(1f),
                )
                QuickActionTile(
                    icon = Icons.AutoMirrored.Rounded.ArrowForward,
                    label = stringResource(R.string.action_forward),
                    enabled = uiState.canGoForward,
                    onClick = {
                        onGoForward()
                        onDismiss()
                    },
                    testTag = "menu_forward_button",
                    modifier = Modifier.weight(1f),
                )
                QuickActionTile(
                    icon = if (uiState.isLoading) Icons.Rounded.Close else Icons.Rounded.Refresh,
                    label = stringResource(
                        if (uiState.isLoading) R.string.action_stop else R.string.action_reload,
                    ),
                    enabled = true,
                    onClick = {
                        onReloadOrStop()
                        onDismiss()
                    },
                    testTag = "menu_reload_button",
                    modifier = Modifier.weight(1f),
                )
                QuickActionTile(
                    icon = if (uiState.isBookmarked) Icons.Rounded.Bookmark else Icons.Outlined.BookmarkBorder,
                    label = stringResource(
                        if (uiState.isBookmarked) R.string.action_bookmarked else R.string.action_bookmark,
                    ),
                    enabled = true,
                    accentColor = if (uiState.isBookmarked) ShieldGold else Color.White,
                    onClick = onToggleBookmark,
                    testTag = "menu_bookmark_toggle_button",
                    modifier = Modifier.weight(1f),
                )
            }

            // Instagram @denilson_13sp card
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .clickable {
                        onDismiss()
                        onOpenInstagram()
                    }
                    .padding(horizontal = 14.dp, vertical = 12.dp)
                    .testTag("menu_open_instagram_button"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Box(
                    modifier = Modifier
                        .size(34.dp)
                        .clip(RoundedCornerShape(10.dp))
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
                        style = MaterialTheme.typography.labelMedium,
                        color = Color.White,
                    )
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = stringResource(R.string.instagram_title),
                        style = MaterialTheme.typography.titleSmall,
                    )
                    Text(
                        text = stringResource(R.string.instagram_handle),
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                    )
                }
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowRight,
                    contentDescription = null,
                    tint = TextSecondary,
                )
            }

            // Saved Bookmarks row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .clickable(onClick = onOpenBookmarks)
                    .padding(horizontal = 14.dp, vertical = 14.dp)
                    .testTag("menu_open_bookmarks_button"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Icon(
                    imageVector = Icons.Rounded.Bookmarks,
                    contentDescription = null,
                    tint = ShieldGold,
                    modifier = Modifier.size(22.dp),
                )
                Text(
                    text = stringResource(R.string.open_bookmarks_label),
                    style = MaterialTheme.typography.titleSmall,
                    modifier = Modifier.weight(1f),
                )
                Text(
                    text = uiState.bookmarks.size.toString(),
                    style = MaterialTheme.typography.labelMedium,
                    color = TextSecondary,
                )
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowRight,
                    contentDescription = null,
                    tint = TextSecondary,
                )
            }

            // Real History & Stats row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .clickable(onClick = onOpenHistory)
                    .padding(horizontal = 14.dp, vertical = 14.dp)
                    .testTag("menu_open_history_button"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Icon(
                    imageVector = Icons.Rounded.History,
                    contentDescription = null,
                    tint = CrimsonPrimary,
                    modifier = Modifier.size(22.dp),
                )
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = stringResource(R.string.history_title),
                        style = MaterialTheme.typography.titleSmall,
                    )
                    Text(
                        text = "${uiState.moviesWatched} filmes • ${uiState.seriesWatched} séries • ${formatCompactDuration(uiState.totalWatchedSeconds)}",
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowRight,
                    contentDescription = null,
                    tint = TextSecondary,
                )
            }

            // Ad-block stats
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                StatCard(
                    value = uiState.sessionBlockedCount.toString(),
                    label = stringResource(R.string.stat_blocked_session),
                    accent = ShieldGold,
                    modifier = Modifier.weight(1f),
                )
                StatCard(
                    value = uiState.totalBlockedCount.toString(),
                    label = stringResource(R.string.stat_blocked_total),
                    accent = ShieldEmerald,
                    modifier = Modifier.weight(1f),
                )
            }

            // Shield & Optimization Toggles
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(16.dp)),
            ) {
                SettingToggleRow(
                    icon = Icons.Rounded.AdUnits,
                    title = stringResource(R.string.toggle_adblock),
                    subtitle = stringResource(R.string.toggle_adblock_desc),
                    checked = uiState.adBlockEnabled,
                    onCheckedChange = onToggleAdBlock,
                    testTag = "toggle_adblock_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.LinkOff,
                    title = stringResource(R.string.toggle_strict_redirects),
                    subtitle = stringResource(R.string.toggle_strict_redirects_desc),
                    checked = uiState.strictRedirectBlock,
                    enabled = uiState.adBlockEnabled,
                    onCheckedChange = onToggleStrictRedirect,
                    testTag = "toggle_strict_redirect_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.PhoneAndroid,
                    title = stringResource(R.string.toggle_mobile_opt),
                    subtitle = stringResource(R.string.toggle_mobile_opt_desc),
                    checked = uiState.mobileOptimizationEnabled,
                    onCheckedChange = onToggleMobileOpt,
                    testTag = "toggle_mobile_opt_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.DesktopWindows,
                    title = stringResource(R.string.toggle_desktop_mode),
                    subtitle = stringResource(R.string.toggle_desktop_mode_desc),
                    checked = uiState.desktopModeEnabled,
                    onCheckedChange = onToggleDesktopMode,
                    testTag = "toggle_desktop_mode_switch",
                )
                HorizontalDivider(color = DividerSubtle)
                SettingToggleRow(
                    icon = Icons.Rounded.Fullscreen,
                    title = stringResource(R.string.toggle_cinema_focus),
                    subtitle = stringResource(R.string.toggle_cinema_focus_desc),
                    checked = uiState.focusModeEnabled,
                    onCheckedChange = {
                        onToggleFocusMode(it)
                        if (it) onDismiss()
                    },
                    testTag = "toggle_focus_mode_switch",
                )
            }

            OutlinedButton(
                onClick = {
                    onClearCache()
                    onDismiss()
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("clear_cache_button"),
                shape = RoundedCornerShape(12.dp),
            ) {
                Icon(
                    imageVector = Icons.Rounded.CleaningServices,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                )
                Spacer(modifier = Modifier.width(8.dp))
                Text(
                    text = stringResource(R.string.clear_cache_button),
                    style = MaterialTheme.typography.labelMedium,
                )
            }

            Spacer(modifier = Modifier.height(8.dp))
        }
    }
}

@Composable
private fun QuickActionTile(
    icon: ImageVector,
    label: String,
    enabled: Boolean,
    onClick: () -> Unit,
    testTag: String,
    modifier: Modifier = Modifier,
    accentColor: Color = Color.White,
) {
    Column(
        modifier = modifier
            .minimumInteractiveComponentSize()
            .clip(RoundedCornerShape(14.dp))
            .background(CinemaSurfaceElevated)
            .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
            .clickable(enabled = enabled, onClick = onClick)
            .padding(vertical = 12.dp, horizontal = 6.dp)
            .testTag(testTag),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Icon(
            imageVector = icon,
            contentDescription = label,
            tint = if (enabled) accentColor else TextSecondary.copy(alpha = 0.35f),
            modifier = Modifier.size(22.dp),
        )
        Text(
            text = label,
            style = MaterialTheme.typography.labelSmall,
            color = if (enabled) MaterialTheme.colorScheme.onSurface else TextSecondary.copy(alpha = 0.45f),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
private fun StatCard(
    value: String,
    label: String,
    accent: Color,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(14.dp))
            .background(CinemaSurfaceElevated)
            .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
            .padding(horizontal = 14.dp, vertical = 12.dp),
    ) {
        Text(
            text = value,
            style = MaterialTheme.typography.titleLarge,
            color = accent,
            fontWeight = FontWeight.Bold,
        )
        Spacer(modifier = Modifier.height(2.dp))
        Text(
            text = label,
            style = MaterialTheme.typography.bodySmall,
            color = TextSecondary,
        )
    }
}

@Composable
private fun SettingToggleRow(
    icon: ImageVector,
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    testTag: String,
    enabled: Boolean = true,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(enabled = enabled) { onCheckedChange(!checked) }
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Icon(
            imageVector = icon,
            contentDescription = null,
            tint = if (enabled && checked) CrimsonSoft else TextSecondary,
            modifier = Modifier.size(22.dp),
        )
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.titleSmall,
                color = if (enabled) MaterialTheme.colorScheme.onSurface else TextSecondary,
            )
            Text(
                text = subtitle,
                style = MaterialTheme.typography.bodySmall,
                color = TextSecondary,
            )
        }
        Switch(
            checked = checked,
            enabled = enabled,
            onCheckedChange = onCheckedChange,
            modifier = Modifier.testTag(testTag),
            colors = SwitchDefaults.colors(
                checkedThumbColor = Color.White,
                checkedTrackColor = CrimsonPrimary,
                uncheckedThumbColor = TextSecondary,
                uncheckedTrackColor = CinemaSurfaceHighlight,
            ),
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BookmarksSheet(
    bookmarks: List<BookmarkItem>,
    onDismiss: () -> Unit,
    onSelectBookmark: (BookmarkItem) -> Unit,
    onRemoveBookmark: (BookmarkItem) -> Unit,
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = CinemaSurface,
        contentColor = MaterialTheme.colorScheme.onSurface,
        contentWindowInsets = { WindowInsets(0, 0, 0, 0) },
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .widthIn(max = 600.dp)
                .align(Alignment.CenterHorizontally)
                .navigationBarsPadding()
                .padding(horizontal = 20.dp, vertical = 8.dp),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 14.dp),
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(CrimsonPrimary),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Bookmark,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(20.dp),
                        )
                    }
                    Text(
                        text = stringResource(R.string.tab_bookmarks),
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }

                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(34.dp),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = stringResource(R.string.action_stop),
                        tint = TextSecondary,
                    )
                }
            }

            if (bookmarks.isEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(CinemaSurfaceElevated)
                        .border(1.dp, DividerSubtle, RoundedCornerShape(16.dp))
                        .padding(28.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(54.dp)
                            .clip(CircleShape)
                            .background(CinemaObsidian),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Outlined.BookmarkBorder,
                            contentDescription = null,
                            tint = CrimsonSoft,
                            modifier = Modifier.size(28.dp),
                        )
                    }
                    Text(
                        text = stringResource(R.string.bookmarks_empty),
                        style = MaterialTheme.typography.bodyMedium,
                        color = TextSecondary,
                    )
                }
            } else {
                LazyColumn(
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                    modifier = Modifier.fillMaxWidth(),
                ) {
                    items(bookmarks, key = { it.url }) { item ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(14.dp))
                                .background(CinemaSurfaceElevated)
                                .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                                .clickable {
                                    onSelectBookmark(item)
                                    onDismiss()
                                }
                                .padding(start = 14.dp, end = 6.dp, top = 10.dp, bottom = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(38.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(CrimsonContainer),
                                contentAlignment = Alignment.Center,
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.PlayArrow,
                                    contentDescription = null,
                                    tint = CrimsonPrimary,
                                    modifier = Modifier.size(22.dp),
                                )
                            }

                            Spacer(modifier = Modifier.width(12.dp))

                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = item.title,
                                    style = MaterialTheme.typography.titleSmall,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                Text(
                                    text = item.url,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = TextSecondary,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                )
                            }
                            IconButton(
                                onClick = { onRemoveBookmark(item) },
                                modifier = Modifier
                                    .minimumInteractiveComponentSize()
                                    .testTag("remove_bookmark_button"),
                            ) {
                                Icon(
                                    imageVector = Icons.Outlined.DeleteOutline,
                                    contentDescription = stringResource(R.string.bookmark_removed),
                                    tint = TextSecondary,
                                )
                            }
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))
        }
    }
}

fun formatCompactDuration(totalSeconds: Long): String {
    if (totalSeconds <= 0L) return "0h"
    val hours = totalSeconds / 3600L
    val minutes = (totalSeconds % 3600L) / 60L
    return when {
        hours > 0L && minutes > 0L -> "${hours}h ${minutes}m"
        hours > 0L -> "${hours}h"
        minutes > 0L -> "${minutes}m"
        else -> "${totalSeconds}s"
    }
}

private fun formatClockSeconds(seconds: Double): String {
    val total = seconds.toLong().coerceAtLeast(0L)
    val h = total / 3600L
    val m = (total % 3600L) / 60L
    val s = total % 60L
    return if (h > 0L) {
        String.format(Locale.US, "%d:%02d:%02d", h, m, s)
    } else {
        String.format(Locale.US, "%02d:%02d", m, s)
    }
}

private fun formatTimestamp(millis: Long): String {
    if (millis <= 0L) return ""
    return SimpleDateFormat("dd/MM HH:mm", Locale.getDefault()).format(Date(millis))
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PlaybackHistorySheet(
    uiState: BrowserUiState,
    onDismiss: () -> Unit,
    onSwitchProfile: (String) -> Unit,
    onCreateProfile: (String) -> Unit,
    onClearHistory: () -> Unit,
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    var newProfileName by remember { mutableStateOf("") }
    val progressList = remember(uiState.playbackState) {
        uiState.playbackState.progressByContent.values.sortedByDescending { it.lastUpdatedAtMillis }
    }
    val sessionsList = uiState.playbackState.sessions

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = CinemaSurface,
        contentColor = MaterialTheme.colorScheme.onSurface,
        contentWindowInsets = { WindowInsets(0, 0, 0, 0) },
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .widthIn(max = 600.dp)
                .align(Alignment.CenterHorizontally)
                .verticalScroll(rememberScrollState())
                .navigationBarsPadding()
                .padding(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            // Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(CrimsonPrimary),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.History,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(20.dp),
                        )
                    }
                    Text(
                        text = stringResource(R.string.history_title),
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }

                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(34.dp),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = stringResource(R.string.action_stop),
                        tint = TextSecondary,
                    )
                }
            }

            // Real Counters Summary (strictly 0 when empty)
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                StatCard(
                    value = uiState.moviesWatched.toString(),
                    label = "Filmes completos",
                    accent = Color.White,
                    modifier = Modifier.weight(1f),
                )
                StatCard(
                    value = uiState.seriesWatched.toString(),
                    label = "Séries completas",
                    accent = Color.White,
                    modifier = Modifier.weight(1f),
                )
                StatCard(
                    value = formatCompactDuration(uiState.totalWatchedSeconds),
                    label = "Tempo real",
                    accent = CrimsonPrimary,
                    modifier = Modifier.weight(1f),
                )
            }

            // Live Player Observability Status
            val live = uiState.livePlayback
            if (live.contentId != null || live.observability != PlaybackObservability.NONE) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(14.dp))
                        .background(CinemaSurfaceElevated)
                        .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                        .padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Text(
                        text = stringResource(R.string.history_live_section),
                        style = MaterialTheme.typography.labelLarge,
                        color = TextSecondary,
                    )
                    if (!live.title.isNullOrBlank()) {
                        Text(
                            text = live.title,
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.Bold,
                            color = Color.White,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                    val statusText = when {
                        live.observability == PlaybackObservability.EXTERNAL_RESTRICTED ->
                            "Player externo restrito (sem leitura HTML5)"
                        live.isPlaying ->
                            "Reproduzindo ao vivo (${formatClockSeconds(live.currentTimeSeconds)} / ${if (live.durationSeconds > 0) formatClockSeconds(live.durationSeconds) else "--:--"})"
                        live.isBuffering ->
                            "Buffering (tempo não contabilizado)"
                        else ->
                            "Pausado / Aguardando reprodução"
                    }
                    Text(
                        text = statusText,
                        style = MaterialTheme.typography.bodySmall,
                        color = when {
                            live.observability == PlaybackObservability.EXTERNAL_RESTRICTED -> ShieldGold
                            live.isPlaying -> ShieldEmerald
                            else -> TextSecondary
                        },
                    )
                    if (!live.serverLabel.isNullOrBlank()) {
                        Text(
                            text = "Servidor: ${live.serverLabel}",
                            style = MaterialTheme.typography.labelSmall,
                            color = TextSecondary,
                        )
                    }
                    if (!live.limitationReason.isNullOrBlank()) {
                        Text(
                            text = live.limitationReason,
                            style = MaterialTheme.typography.bodySmall,
                            color = ShieldGold,
                        )
                    }
                }
            }

            // Per-User Profile Selector + Creation
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(CinemaSurfaceElevated)
                    .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Text(
                    text = stringResource(R.string.history_profiles_section),
                    style = MaterialTheme.typography.labelLarge,
                    color = TextSecondary,
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    uiState.profiles.forEach { profile ->
                        val selected = profile.userId == uiState.activeUserId
                        Surface(
                            onClick = { onSwitchProfile(profile.userId) },
                            color = if (selected) CrimsonPrimary else CinemaObsidian,
                            shape = CircleShape,
                            modifier = Modifier
                                .border(
                                    1.dp,
                                    if (selected) CrimsonPrimary else DividerSubtle,
                                    CircleShape,
                                )
                                .testTag("profile_chip_${profile.userId}"),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 7.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.Person,
                                    contentDescription = null,
                                    tint = Color.White,
                                    modifier = Modifier.size(14.dp),
                                )
                                Text(
                                    text = profile.displayName,
                                    style = MaterialTheme.typography.labelSmall,
                                    color = Color.White,
                                    fontWeight = FontWeight.SemiBold,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                )
                            }
                        }
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    TextField(
                        value = newProfileName,
                        onValueChange = { newProfileName = it },
                        placeholder = {
                            Text(
                                text = stringResource(R.string.history_create_profile_placeholder),
                                style = MaterialTheme.typography.bodySmall,
                                color = TextSecondary.copy(alpha = 0.7f),
                            )
                        },
                        singleLine = true,
                        shape = RoundedCornerShape(10.dp),
                        colors = TextFieldDefaults.colors(
                            focusedContainerColor = CinemaObsidian,
                            unfocusedContainerColor = CinemaObsidian,
                            focusedIndicatorColor = Color.Transparent,
                            unfocusedIndicatorColor = Color.Transparent,
                            focusedTextColor = Color.White,
                            unfocusedTextColor = Color.White,
                        ),
                        modifier = Modifier
                            .weight(1f)
                            .testTag("create_profile_input"),
                    )
                    Button(
                        onClick = {
                            if (newProfileName.isNotBlank()) {
                                onCreateProfile(newProfileName)
                                newProfileName = ""
                            }
                        },
                        enabled = newProfileName.isNotBlank(),
                        colors = ButtonDefaults.buttonColors(containerColor = CrimsonPrimary),
                        shape = RoundedCornerShape(10.dp),
                        modifier = Modifier
                            .height(48.dp)
                            .testTag("create_profile_button"),
                    ) {
                        Text(
                            text = stringResource(R.string.history_create_profile_cta),
                            color = Color.White,
                            style = MaterialTheme.typography.labelMedium,
                        )
                    }
                }

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Info,
                        contentDescription = null,
                        tint = TextSecondary,
                        modifier = Modifier.size(16.dp),
                    )
                    Text(
                        text = stringResource(R.string.history_sync_local_only),
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                    )
                }
            }

            // Empty vs Real History Content
            if (progressList.isEmpty() && sessionsList.isEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(CinemaSurfaceElevated)
                        .border(1.dp, DividerSubtle, RoundedCornerShape(16.dp))
                        .padding(24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Text(
                        text = stringResource(R.string.history_empty),
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold,
                        color = Color.White,
                    )
                    Text(
                        text = stringResource(R.string.history_empty_desc),
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                        textAlign = TextAlign.Center,
                    )
                }
            } else {
                if (progressList.isNotEmpty()) {
                    Text(
                        text = stringResource(R.string.history_progress_section),
                        style = MaterialTheme.typography.labelLarge,
                        color = TextSecondary,
                    )
                    progressList.forEach { item ->
                        ContentProgressRow(item = item)
                    }
                }

                if (sessionsList.isNotEmpty()) {
                    Text(
                        text = stringResource(R.string.history_sessions_section),
                        style = MaterialTheme.typography.labelLarge,
                        color = TextSecondary,
                    )
                    sessionsList.take(20).forEach { session ->
                        WatchSessionRow(session = session)
                    }
                }

                OutlinedButton(
                    onClick = onClearHistory,
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .testTag("clear_playback_history_button"),
                ) {
                    Icon(
                        imageVector = Icons.Outlined.DeleteOutline,
                        contentDescription = null,
                        modifier = Modifier.size(18.dp),
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        text = stringResource(R.string.history_clear_button),
                        style = MaterialTheme.typography.labelMedium,
                    )
                }
            }

            Spacer(modifier = Modifier.height(12.dp))
        }
    }
}

@Composable
private fun ContentProgressRow(item: ContentProgress) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(CinemaSurfaceElevated)
            .border(1.dp, DividerSubtle, RoundedCornerShape(14.dp))
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Icon(
                imageVector = if (item.type == ContentType.EPISODE) {
                    Icons.Rounded.Tv
                } else {
                    Icons.Rounded.Movie
                },
                contentDescription = null,
                tint = CrimsonPrimary,
                modifier = Modifier.size(18.dp),
            )
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = item.title,
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold,
                    color = Color.White,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                if (item.type == ContentType.EPISODE && item.seasonNumber != null && item.episodeNumber != null) {
                    Text(
                        text = "${item.seriesTitle ?: "Série"} • Temporada ${item.seasonNumber} Episódio ${item.episodeNumber}",
                        style = MaterialTheme.typography.bodySmall,
                        color = TextSecondary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }
            if (item.isCompleted) {
                Icon(
                    imageVector = Icons.Rounded.CheckCircle,
                    contentDescription = "Completo",
                    tint = ShieldEmerald,
                    modifier = Modifier.size(18.dp),
                )
            }
        }

        val pct = (item.completionRatio * 100.0).toInt()
        if (item.durationSeconds > 0.0) {
            LinearProgressIndicator(
                progress = { item.completionRatio.toFloat() },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(4.dp)
                    .clip(CircleShape),
                color = if (item.isCompleted) ShieldEmerald else CrimsonPrimary,
                trackColor = CinemaObsidian,
            )
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            val durLabel = if (item.durationSeconds > 0.0) {
                " / ${formatCompactDuration(item.durationSeconds.toLong())} ($pct%)"
            } else {
                " (duração desconhecida)"
            }
            Text(
                text = "Assistido: ${formatCompactDuration(item.watchedSeconds)}$durLabel",
                style = MaterialTheme.typography.labelSmall,
                color = if (item.isCompleted) ShieldEmerald else TextSecondary,
            )
            if (!item.lastServer.isNullOrBlank()) {
                Text(
                    text = item.lastServer,
                    style = MaterialTheme.typography.labelSmall,
                    color = TextSecondary,
                )
            }
        }
    }
}

@Composable
private fun WatchSessionRow(session: WatchSession) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(CinemaSurfaceElevated)
            .border(1.dp, DividerSubtle, RoundedCornerShape(12.dp))
            .padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = session.title,
                style = MaterialTheme.typography.bodyMedium,
                fontWeight = FontWeight.SemiBold,
                color = Color.White,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.weight(1f),
            )
            Text(
                text = formatTimestamp(session.startedAtMillis),
                style = MaterialTheme.typography.labelSmall,
                color = TextSecondary,
            )
        }
        val details = buildString {
            append("Reprodução: ${formatCompactDuration(session.playbackSeconds)}")
            if (session.pausedSeconds > 0L) {
                append(" • Pausa: ${formatCompactDuration(session.pausedSeconds)}")
            }
            if (session.bufferingSeconds > 0L) {
                append(" • Buffer: ${formatCompactDuration(session.bufferingSeconds)}")
            }
            if (!session.serverLabel.isNullOrBlank()) {
                append(" • ${session.serverLabel}")
            }
        }
        Text(
            text = details,
            style = MaterialTheme.typography.bodySmall,
            color = TextSecondary,
        )
    }
}
