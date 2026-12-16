package com.andy.englishcoach.ui.announcement

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.PushPin
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.announcement.AnnouncementCategory
import com.andy.englishcoach.announcement.AnnouncementUiState
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

internal fun AnnouncementCategory.accentColor(): Color = when (this) {
    AnnouncementCategory.EVENT -> Color(0xFFDB2933)
    AnnouncementCategory.NEW_FEATURE -> EnglishCoachColors.Purple
    AnnouncementCategory.VERSION_UPDATE -> EnglishCoachColors.Indigo
    AnnouncementCategory.IMPORTANT_NOTICE -> EnglishCoachColors.Orange
    AnnouncementCategory.STUDY_RECOMMENDATION -> Color(0xFF0D9488)
}

/**
 * Rounded purple-branded Dashboard entry card for the Announcement Center.
 * Mirrors iOS DashboardAnnouncementCardView without any forced modal popup.
 */
@Composable
fun DashboardAnnouncementCard(
    uiState: AnnouncementUiState,
    onOpenAnnouncementCenter: () -> Unit,
    modifier: Modifier = Modifier
) {
    val hasUnread = uiState.hasUnreadAnnouncements
    val unreadCount = uiState.unreadCount
    val latest = uiState.latestAnnouncement

    Card(
        modifier = modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onOpenAnnouncementCenter),
        shape = EnglishCoachShapes.secondaryCard,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(
            width = if (hasUnread) 1.2.dp else 1.dp,
            color = EnglishCoachColors.Purple.copy(alpha = if (hasUnread) 0.30f else 0.16f)
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = if (hasUnread) 2.dp else 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(
                    Brush.linearGradient(
                        colors = listOf(
                            EnglishCoachColors.Surface,
                            EnglishCoachColors.Purple.copy(alpha = if (hasUnread) 0.06f else 0.025f)
                        )
                    )
                )
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            // Top Row: Megaphone Icon + Title + NEW + Unread Count + "查看全部"
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(contentAlignment = Alignment.TopEnd) {
                    Box(
                        modifier = Modifier
                            .size(32.dp)
                            .clip(RoundedCornerShape(9.dp))
                            .background(
                                Brush.linearGradient(
                                    colors = listOf(
                                        EnglishCoachColors.Purple.copy(alpha = 0.18f),
                                        EnglishCoachColors.Indigo.copy(alpha = 0.14f)
                                    )
                                )
                            ),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Campaign,
                            contentDescription = "最新公告",
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(18.dp)
                        )
                    }

                    if (hasUnread) {
                        Box(
                            modifier = Modifier
                                .offset(x = 3.dp, y = (-3).dp)
                                .size(9.dp)
                                .clip(CircleShape)
                                .background(EnglishCoachColors.Red)
                                .border(1.5.dp, EnglishCoachColors.Surface, CircleShape)
                        )
                    }
                }

                Text(
                    text = "最新公告",
                    style = EnglishCoachTypography.button.copy(
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Bold
                    ),
                    color = EnglishCoachColors.TextPrimary
                )

                if (hasUnread) {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(5.dp))
                            .background(EnglishCoachColors.Red)
                            .padding(horizontal = 6.dp, vertical = 2.dp)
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

                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(EnglishCoachColors.Purple)
                            .padding(horizontal = 7.dp, vertical = 2.dp)
                    ) {
                        Text(
                            text = unreadCount.toString(),
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = Color.White
                        )
                    }
                }

                Spacer(modifier = Modifier.weight(1f))

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(3.dp)
                ) {
                    Text(
                        text = "查看全部",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold
                        ),
                        color = EnglishCoachColors.Purple
                    )
                    Icon(
                        imageVector = EnglishCoachIcons.ChevronRight,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(11.dp)
                    )
                }
            }

            // Latest Announcement Preview or Empty State
            if (latest != null) {
                val categoryColor = latest.category.accentColor()
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.spacedBy(5.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(5.dp))
                                .background(categoryColor.copy(alpha = 0.12f))
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = latest.category.displayName,
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 10.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = categoryColor
                            )
                        }

                        if (latest.isPinned) {
                            Row(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(5.dp))
                                    .background(EnglishCoachColors.Purple.copy(alpha = 0.10f))
                                    .padding(horizontal = 6.dp, vertical = 2.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(2.dp)
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.PushPin,
                                    contentDescription = null,
                                    tint = EnglishCoachColors.Purple,
                                    modifier = Modifier.size(10.dp)
                                )
                                Text(
                                    text = "置頂",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 10.sp,
                                        fontWeight = FontWeight.Bold
                                    ),
                                    color = EnglishCoachColors.Purple
                                )
                            }
                        }

                        Spacer(modifier = Modifier.weight(1f))

                        Text(
                            text = latest.formattedPublishedDate(),
                            style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }

                    Text(
                        text = latest.title,
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 14.5.sp,
                            fontWeight = if (uiState.isUnread(latest)) FontWeight.Bold else FontWeight.SemiBold,
                            lineHeight = 20.sp
                        ),
                        color = EnglishCoachColors.TextPrimary,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )

                    Text(
                        text = latest.summary,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.5.sp,
                            lineHeight = 18.sp
                        ),
                        color = EnglishCoachColors.TextSecondary,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            } else {
                Text(
                    text = "目前沒有最新公告，有任何新功能與活動將顯示於此。",
                    style = EnglishCoachTypography.caption.copy(fontSize = 12.5.sp),
                    color = EnglishCoachColors.TextSecondary,
                    maxLines = 2
                )
            }
        }
    }
}
