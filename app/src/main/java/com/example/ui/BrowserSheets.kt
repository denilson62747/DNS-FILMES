package com.example.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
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
import androidx.compose.material.icons.rounded.CleaningServices
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.DesktopWindows
import androidx.compose.material.icons.rounded.Fullscreen
import androidx.compose.material.icons.rounded.LinkOff
import androidx.compose.material.icons.rounded.PhoneAndroid
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.data.BookmarkItem
import com.example.ui.theme.CinemaObsidian
import com.example.ui.theme.CinemaSurface
import com.example.ui.theme.CinemaSurfaceElevated
import com.example.ui.theme.CinemaSurfaceHighlight
import com.example.ui.theme.CrimsonContainer
import com.example.ui.theme.CrimsonPrimary
import com.example.ui.theme.CrimsonSoft
import com.example.ui.theme.DividerSubtle
import com.example.ui.theme.ShieldEmerald
import com.example.ui.theme.ShieldGold
import com.example.ui.theme.TextSecondary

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

            // Quick navigation & page actions moved from main screen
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
                horizontalArrangement = Arrangement.spacedBy(10.dp),
                modifier = Modifier.padding(bottom = 14.dp),
            ) {
                Icon(
                    imageVector = Icons.Rounded.Bookmark,
                    contentDescription = null,
                    tint = ShieldGold,
                    modifier = Modifier.size(22.dp),
                )
                Text(
                    text = stringResource(R.string.bookmarks_title),
                    style = MaterialTheme.typography.titleMedium,
                )
            }

            if (bookmarks.isEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(CinemaSurfaceElevated)
                        .padding(24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(CircleShape)
                            .background(CinemaObsidian),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Outlined.BookmarkBorder,
                            contentDescription = null,
                            tint = TextSecondary,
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
                                .clickable { onSelectBookmark(item) }
                                .padding(start = 14.dp, end = 6.dp, top = 10.dp, bottom = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = item.title,
                                    style = MaterialTheme.typography.titleSmall,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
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
