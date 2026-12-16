package com.andy.englishcoach.ui.announcement

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.filled.AutoAwesome
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.CardGiftcard
import androidx.compose.material.icons.filled.NotificationsActive
import androidx.compose.material.icons.filled.PushPin
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.SystemUpdateAlt
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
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
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.announcement.Announcement
import com.andy.englishcoach.announcement.AnnouncementCategory
import com.andy.englishcoach.announcement.AnnouncementCtaDestination
import com.andy.englishcoach.announcement.AnnouncementUiState
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

private fun AnnouncementCategory.icon(): ImageVector = when (this) {
    AnnouncementCategory.EVENT -> Icons.Filled.CardGiftcard
    AnnouncementCategory.NEW_FEATURE -> Icons.Filled.AutoAwesome
    AnnouncementCategory.VERSION_UPDATE -> Icons.Filled.SystemUpdateAlt
    AnnouncementCategory.IMPORTANT_NOTICE -> Icons.Filled.NotificationsActive
    AnnouncementCategory.STUDY_RECOMMENDATION -> Icons.AutoMirrored.Filled.MenuBook
}

// MARK: - Announcement Center List Screen

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AnnouncementCenterScreen(
    uiState: AnnouncementUiState,
    onNavigateBack: () -> Unit,
    onSelectAnnouncement: (Announcement) -> Unit,
    onMarkAllAsRead: () -> Unit,
    modifier: Modifier = Modifier
) {
    var selectedCategory by remember { mutableStateOf<AnnouncementCategory?>(null) }
    val filteredAnnouncements = uiState.filteredBy(selectedCategory)

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            CenterAlignedTopAppBar(
                title = {
                    Text(
                        text = "公告中心",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    TextButton(
                        onClick = onNavigateBack,
                        modifier = Modifier.semantics { contentDescription = "返回" }
                    ) {
                        Text(
                            text = "關閉",
                            style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                            color = EnglishCoachColors.Purple
                        )
                    }
                },
                actions = {
                    if (uiState.hasUnreadAnnouncements) {
                        TextButton(onClick = onMarkAllAsRead) {
                            Text(
                                text = "全部已讀",
                                style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
                    containerColor = EnglishCoachColors.Background
                )
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
        ) {
            if (!uiState.isEmpty) {
                CategoryFilterBar(
                    selectedCategory = selectedCategory,
                    onSelectCategory = { selectedCategory = it }
                )
            }

            if (filteredAnnouncements.isEmpty()) {
                AnnouncementEmptyState(
                    hasCategoryFilter = selectedCategory != null,
                    hasAnyAnnouncements = !uiState.isEmpty,
                    onResetFilter = { selectedCategory = null }
                )
            } else {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(
                        horizontal = EnglishCoachSpacing.lg,
                        vertical = EnglishCoachSpacing.md
                    ),
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    items(filteredAnnouncements, key = { it.id }) { announcement ->
                        AnnouncementRowCard(
                            announcement = announcement,
                            isUnread = uiState.isUnread(announcement),
                            onClick = { onSelectAnnouncement(announcement) }
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun CategoryFilterBar(
    selectedCategory: AnnouncementCategory?,
    onSelectCategory: (AnnouncementCategory?) -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .horizontalScroll(rememberScrollState())
            .padding(horizontal = EnglishCoachSpacing.lg, vertical = 10.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        CategoryFilterChip(
            title = "全部",
            isSelected = selectedCategory == null,
            onClick = { onSelectCategory(null) }
        )
        AnnouncementCategory.entries.forEach { category ->
            CategoryFilterChip(
                title = category.displayName,
                isSelected = selectedCategory == category,
                onClick = { onSelectCategory(category) }
            )
        }
    }
}

@Composable
private fun CategoryFilterChip(
    title: String,
    isSelected: Boolean,
    onClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .clip(CircleShape)
            .background(if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.Surface)
            .border(
                width = 1.dp,
                color = if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.Purple.copy(alpha = 0.14f),
                shape = CircleShape
            )
            .clickable(role = Role.Tab, onClick = onClick)
            .padding(horizontal = 13.dp, vertical = 7.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(
            text = title,
            style = EnglishCoachTypography.caption.copy(
                fontSize = 13.sp,
                fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
            ),
            color = if (isSelected) Color.White else EnglishCoachColors.TextPrimary
        )
    }
}

@Composable
private fun AnnouncementRowCard(
    announcement: Announcement,
    isUnread: Boolean,
    onClick: () -> Unit
) {
    val categoryColor = announcement.category.accentColor()

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onClick),
        shape = EnglishCoachShapes.secondaryCard,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(
            width = if (isUnread) 1.3.dp else 1.dp,
            color = if (isUnread) EnglishCoachColors.Purple.copy(alpha = 0.34f)
            else EnglishCoachColors.Border.copy(alpha = 0.6f)
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = if (isUnread) 2.dp else 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            // Badges & Date Row
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                if (isUnread) {
                    Box(
                        modifier = Modifier
                            .size(8.dp)
                            .clip(CircleShape)
                            .background(EnglishCoachColors.Red)
                    )
                }

                // Category Pill
                Row(
                    modifier = Modifier
                        .clip(RoundedCornerShape(7.dp))
                        .background(categoryColor.copy(alpha = 0.12f))
                        .padding(horizontal = 8.dp, vertical = 3.5.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Icon(
                        imageVector = announcement.category.icon(),
                        contentDescription = null,
                        tint = categoryColor,
                        modifier = Modifier.size(12.dp)
                    )
                    Text(
                        text = announcement.category.displayName,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = categoryColor
                    )
                }

                if (announcement.isPinned) {
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(7.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                            .padding(horizontal = 7.dp, vertical = 3.5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(3.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Filled.PushPin,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(11.dp)
                        )
                        Text(
                            text = "置頂",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                    }
                }

                if (isUnread) {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(5.dp))
                            .background(EnglishCoachColors.Red)
                            .padding(horizontal = 6.dp, vertical = 2.5.dp)
                    ) {
                        Text(
                            text = "NEW",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 10.sp,
                                fontWeight = FontWeight.ExtraBold
                            ),
                            color = Color.White
                        )
                    }
                } else {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(5.dp))
                            .background(EnglishCoachColors.SurfaceVariant)
                            .padding(horizontal = 6.dp, vertical = 2.5.dp)
                    ) {
                        Text(
                            text = "已讀",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 10.sp,
                                fontWeight = FontWeight.SemiBold
                            ),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }

                Spacer(modifier = Modifier.weight(1f))

                Text(
                    text = announcement.formattedPublishedDate(),
                    style = EnglishCoachTypography.caption.copy(fontSize = 11.5.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }

            // Title
            Text(
                text = announcement.title,
                style = EnglishCoachTypography.button.copy(
                    fontSize = 16.sp,
                    fontWeight = if (isUnread) FontWeight.Bold else FontWeight.SemiBold,
                    lineHeight = 22.sp
                ),
                color = if (isUnread) EnglishCoachColors.TextPrimary
                else EnglishCoachColors.TextPrimary.copy(alpha = 0.78f)
            )

            // Summary
            Text(
                text = announcement.summary,
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 13.5.sp,
                    lineHeight = 19.sp
                ),
                color = EnglishCoachColors.TextSecondary,
                maxLines = 3,
                overflow = TextOverflow.Ellipsis
            )

            // Bottom Action Hint Row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 2.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                announcement.cta?.let { cta ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Text(
                            text = cta.title,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 12.5.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                        Icon(
                            imageVector = EnglishCoachIcons.ArrowForward,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(13.dp)
                        )
                    }
                }

                Spacer(modifier = Modifier.weight(1f))

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(3.dp)
                ) {
                    Text(
                        text = "查看詳情",
                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                    Icon(
                        imageVector = EnglishCoachIcons.ChevronRight,
                        contentDescription = null,
                        tint = EnglishCoachColors.TextSecondary,
                        modifier = Modifier.size(11.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun AnnouncementEmptyState(
    hasCategoryFilter: Boolean,
    hasAnyAnnouncements: Boolean,
    onResetFilter: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 32.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            modifier = Modifier
                .size(72.dp)
                .clip(CircleShape)
                .background(EnglishCoachColors.Purple.copy(alpha = 0.10f)),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = Icons.Filled.Campaign,
                contentDescription = null,
                tint = EnglishCoachColors.Purple,
                modifier = Modifier.size(32.dp)
            )
        }

        Spacer(modifier = Modifier.height(14.dp))

        Text(
            text = if (hasCategoryFilter) "此分類目前沒有公告" else "目前沒有最新公告",
            style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
            color = EnglishCoachColors.TextPrimary,
            textAlign = TextAlign.Center
        )

        Spacer(modifier = Modifier.height(8.dp))

        Text(
            text = if (hasCategoryFilter) {
                "可以切換回「全部」查看其他分類的最新公告。"
            } else {
                "新功能、學習活動與版本更新資訊都會在這裡第一時間通知你。"
            },
            style = EnglishCoachTypography.caption.copy(fontSize = 14.sp, lineHeight = 20.sp),
            color = EnglishCoachColors.TextSecondary,
            textAlign = TextAlign.Center
        )

        if (hasCategoryFilter && hasAnyAnnouncements) {
            Spacer(modifier = Modifier.height(16.dp))
            Button(
                onClick = onResetFilter,
                shape = EnglishCoachShapes.secondaryButton,
                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
            ) {
                Text(
                    text = "查看全部公告",
                    style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                    color = Color.White
                )
            }
        }
    }
}

// MARK: - Announcement Detail Screen

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AnnouncementDetailScreen(
    announcement: Announcement,
    onNavigateBack: () -> Unit,
    onMarkAsRead: (String) -> Unit,
    onNavigateCta: (AnnouncementCtaDestination) -> Unit,
    modifier: Modifier = Modifier
) {
    LaunchedEffect(announcement.id) {
        onMarkAsRead(announcement.id)
    }

    val categoryColor = announcement.category.accentColor()

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = "公告詳情",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(
                            imageVector = EnglishCoachIcons.ArrowBack,
                            contentDescription = "返回",
                            tint = EnglishCoachColors.Purple
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = EnglishCoachColors.Surface
                )
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = EnglishCoachSpacing.lg, vertical = EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // Header Metadata Card
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(18.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Row(
                            modifier = Modifier
                                .clip(RoundedCornerShape(8.dp))
                                .background(categoryColor.copy(alpha = 0.12f))
                                .padding(horizontal = 10.dp, vertical = 4.5.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Icon(
                                imageVector = announcement.category.icon(),
                                contentDescription = null,
                                tint = categoryColor,
                                modifier = Modifier.size(13.dp)
                            )
                            Text(
                                text = announcement.category.displayName,
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = categoryColor
                            )
                        }

                        if (announcement.isPinned) {
                            Row(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                                    .padding(horizontal = 9.dp, vertical = 4.5.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(3.dp)
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.PushPin,
                                    contentDescription = null,
                                    tint = EnglishCoachColors.Purple,
                                    modifier = Modifier.size(12.dp)
                                )
                                Text(
                                    text = "置頂公告",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold
                                    ),
                                    color = EnglishCoachColors.Purple
                                )
                            }
                        }
                    }

                    Text(
                        text = announcement.title,
                        style = EnglishCoachTypography.screenTitle.copy(
                            fontSize = 21.sp,
                            fontWeight = FontWeight.Bold,
                            lineHeight = 29.sp
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Calendar,
                                contentDescription = null,
                                tint = EnglishCoachColors.TextSecondary,
                                modifier = Modifier.size(14.dp)
                            )
                            Text(
                                text = "發布日期：${announcement.formattedPublishedDate()}",
                                style = EnglishCoachTypography.caption.copy(fontSize = 12.5.sp),
                                color = EnglishCoachColors.TextSecondary
                            )
                        }

                        announcement.formattedExpiryDate()?.let { expiry ->
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(4.dp)
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.Schedule,
                                    contentDescription = null,
                                    tint = categoryColor,
                                    modifier = Modifier.size(14.dp)
                                )
                                Text(
                                    text = "至 $expiry 止",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 12.5.sp,
                                        fontWeight = FontWeight.SemiBold
                                    ),
                                    color = categoryColor
                                )
                            }
                        }
                    }
                }
            }

            // Full Content Card
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(18.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text(
                        text = "公告內容",
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 14.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.Purple
                    )

                    Text(
                        text = announcement.content,
                        style = EnglishCoachTypography.bodyMedium.copy(
                            fontSize = 15.5.sp,
                            lineHeight = 25.sp
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }

            // CTA Button
            announcement.cta?.let { cta ->
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(
                            Brush.linearGradient(
                                colors = listOf(EnglishCoachColors.Purple, EnglishCoachColors.Indigo)
                            )
                        )
                        .clickable(role = Role.Button) {
                            onMarkAsRead(announcement.id)
                            onNavigateCta(cta.destination)
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text(
                            text = cta.title,
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 16.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = Color.White
                        )
                        Icon(
                            imageVector = EnglishCoachIcons.ArrowForward,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }
            }
        }
    }
}
