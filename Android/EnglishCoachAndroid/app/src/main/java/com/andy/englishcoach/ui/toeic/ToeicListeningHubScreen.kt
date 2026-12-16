package com.andy.englishcoach.ui.toeic

import android.app.Activity
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * TOEIC Listening Hub (首頁).
 * Matches iOS TOEICListeningHomeView.swift:
 * - Header Banner with purple-to-indigo gradient and headphones hero icon.
 * - Daily quota & Rewarded Ad banner.
 * - Part 1 ~ Part 4 Segmented Selector side-by-side with smooth switching.
 * - Dynamic Material List for selected Part with Part 1 photo thumbnails, Part 2/3/4 icons, status badges.
 * - Direct practice launch and quota-exhausted dialog handling.
 */
@Composable
fun ToeicListeningHubScreen(
    viewModel: ToeicListeningHubViewModel,
    onNavigateBack: () -> Unit,
    onStartPractice: (ToeicPart) -> Unit,
    onStartPracticeAt: (ToeicPart, Int) -> Unit = { part, _ -> onStartPractice(part) },
    onOpenPaywall: () -> Unit,
    modifier: Modifier = Modifier
) {
    val state by viewModel.uiState.collectAsState()
    val context = LocalContext.current
    var adTargetPart by remember { mutableStateOf<ToeicPart?>(null) }

    LaunchedEffect(Unit) {
        viewModel.refresh()
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            HubTopBar(
                isPremium = state.isPremium,
                onNavigateBack = onNavigateBack,
                onOpenPaywall = onOpenPaywall
            )
        }
    ) { innerPadding ->
        if (state.isLoading) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator(color = EnglishCoachColors.Purple)
            }
        } else {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                    .padding(bottom = EnglishCoachSpacing.xxxl),
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
            ) {
                // 1. Header Banner (matches iOS headerBanner)
                HeaderBanner()

                // 2. Daily Quota & Rewarded Ad Banner (matches iOS quotaBanner)
                QuotaBanner(
                    isPremium = state.isPremium,
                    selectedPart = state.selectedPart,
                    summary = state.partSummaries.firstOrNull { it.part == state.selectedPart },
                    onWatchAdClick = {
                        val activity = context as? Activity
                        if (activity != null) {
                            viewModel.watchRewardedAd(activity, state.selectedPart)
                        } else {
                            adTargetPart = state.selectedPart
                        }
                    }
                )

                // 3. Part 1 ~ Part 4 Segmented Selector (matches iOS partSelectorSection)
                PartSelectorSection(
                    selectedPart = state.selectedPart,
                    summaries = state.partSummaries,
                    onSelectPart = { part ->
                        viewModel.selectPart(part)
                    }
                )

                // 4. Quick Action Button: Start Practice for current Part
                StartPracticeAction(
                    selectedPart = state.selectedPart,
                    canPractice = state.isPremium || (state.partSummaries.firstOrNull { it.part == state.selectedPart }?.canPractice ?: false),
                    onStartPractice = {
                        val currentSummary = state.partSummaries.firstOrNull { it.part == state.selectedPart }
                        if (state.isPremium || (currentSummary?.canPractice == true)) {
                            onStartPractice(state.selectedPart)
                        } else {
                            adTargetPart = state.selectedPart
                        }
                    }
                )

                // 5. Material List for Selected Part (matches iOS materialListSection)
                MaterialListSection(
                    selectedPart = state.selectedPart,
                    items = state.itemsForSelectedPart,
                    isPremium = state.isPremium,
                    onItemClick = { item ->
                        if (state.isPremium || item.canAccess || item.isUnlocked) {
                            onStartPracticeAt(state.selectedPart, item.targetIndex)
                        } else {
                            adTargetPart = state.selectedPart
                        }
                    }
                )
            }
        }

        // Quota exhausted / Rewarded Ad offer dialog
        adTargetPart?.let { part ->
            ToeicQuotaExhaustedDialog(
                part = part,
                onWatchAd = {
                    val activity = context as? Activity
                    if (activity != null) {
                        viewModel.watchRewardedAd(activity, part) {
                            adTargetPart = null
                        }
                    } else {
                        adTargetPart = null
                    }
                },
                onOpenPaywall = {
                    adTargetPart = null
                    onOpenPaywall()
                },
                onDismiss = {
                    adTargetPart = null
                }
            )
        }
    }
}

// MARK: - TopBar

@Composable
private fun HubTopBar(
    isPremium: Boolean,
    onNavigateBack: () -> Unit,
    onOpenPaywall: () -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.lg, bottom = EnglishCoachSpacing.sm),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            IconButton(onClick = onNavigateBack) {
                Icon(
                    imageVector = EnglishCoachIcons.ArrowBack,
                    contentDescription = "返回",
                    tint = EnglishCoachColors.TextPrimary
                )
            }
            Text(
                text = "英文聽力練習",
                style = EnglishCoachTypography.screenTitle.copy(
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.TextPrimary
            )
        }

        if (isPremium) {
            Box(
                modifier = Modifier
                    .clip(EnglishCoachShapes.pill)
                    .background(EnglishCoachColors.Green.copy(alpha = 0.12f))
                    .padding(horizontal = 10.dp, vertical = 6.dp),
                contentAlignment = Alignment.Center
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.CheckCircle,
                        contentDescription = null,
                        tint = EnglishCoachColors.Green,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = "PRO 會員",
                        style = EnglishCoachTypography.caption.copy(
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Green
                        )
                    )
                }
            }
        } else {
            Box(
                modifier = Modifier
                    .clip(EnglishCoachShapes.pill)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                    .clickable(role = Role.Button) { onOpenPaywall() }
                    .padding(horizontal = 12.dp, vertical = 6.dp),
                contentAlignment = Alignment.Center
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Crown,
                        contentDescription = "升級 PRO",
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = "PRO",
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }
        }
    }
}

// MARK: - Header Banner

@Composable
private fun HeaderBanner() {
    val gradientBrush = Brush.linearGradient(
        colors = listOf(
            EnglishCoachColors.Purple,
            Color(0xFF6366F1) // Indigo
        )
    )

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .shadow(elevation = 6.dp, shape = RoundedCornerShape(20.dp), spotColor = EnglishCoachColors.Purple.copy(alpha = 0.25f)),
        shape = RoundedCornerShape(20.dp),
        colors = CardDefaults.cardColors(containerColor = Color.Transparent)
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .background(gradientBrush)
                .padding(18.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(56.dp)
                        .clip(CircleShape)
                        .background(Color.White.copy(alpha = 0.2f)),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Speaker,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(26.dp)
                    )
                }

                Column(
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "英文聽力練習",
                        style = EnglishCoachTypography.screenTitle.copy(
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = Color.White
                    )
                    Text(
                        text = "全四大題型・純聽力精進・逐句對照",
                        style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                        color = Color.White.copy(alpha = 0.85f)
                    )
                }
            }
        }
    }
}

// MARK: - Quota & Ad Banner

@Composable
private fun QuotaBanner(
    isPremium: Boolean,
    selectedPart: ToeicPart,
    summary: ToeicPartSummary?,
    onWatchAdClick: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 14.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                modifier = Modifier.weight(1f),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Icon(
                    imageVector = if (isPremium) EnglishCoachIcons.Crown else EnglishCoachIcons.Trophy,
                    contentDescription = null,
                    tint = if (isPremium) EnglishCoachColors.Orange else EnglishCoachColors.Purple,
                    modifier = Modifier.size(20.dp)
                )

                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    if (isPremium) {
                        Text(
                            text = "PRO 尊榮會員",
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 14.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.TextPrimary
                        )
                        Text(
                            text = "享有全題庫無限暢聽，不受每日額度限制",
                            style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                            color = EnglishCoachColors.TextSecondary
                        )
                    } else {
                        val remaining = summary?.totalAvailablePractice ?: 0
                        val bonus = summary?.bonusQuota ?: 0
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Text(
                                text = "今日剩餘額度：$remaining 題",
                                style = EnglishCoachTypography.button.copy(
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = EnglishCoachColors.TextPrimary
                            )
                            if (bonus > 0) {
                                Text(
                                    text = "(含獎勵 $bonus)",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Medium,
                                        color = EnglishCoachColors.Purple
                                    )
                                )
                            }
                        }
                        Text(
                            text = "每日免費 1 題・觀看廣告解鎖額外 +1 題",
                            style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }
            }

            if (!isPremium) {
                val canClaim = (summary?.bonusQuota ?: 0) < 1 // daily ad unlock available
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(10.dp))
                        .background(
                            if (canClaim) EnglishCoachColors.Purple.copy(alpha = 0.12f)
                            else EnglishCoachColors.TextSecondary.copy(alpha = 0.1f)
                        )
                        .clickable(enabled = canClaim, role = Role.Button) {
                            onWatchAdClick()
                        }
                        .padding(horizontal = 10.dp, vertical = 6.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.PlayArrow,
                            contentDescription = null,
                            tint = if (canClaim) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary,
                            modifier = Modifier.size(12.dp)
                        )
                        Text(
                            text = if (canClaim) "解鎖 +1" else "今日已滿",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = if (canClaim) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary
                            )
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Part 1 ~ Part 4 Segmented Selector

@Composable
private fun PartSelectorSection(
    selectedPart: ToeicPart,
    summaries: List<ToeicPartSummary>,
    onSelectPart: (ToeicPart) -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        // Horizontal Segmented Buttons Row
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            ToeicPart.entries.forEach { part ->
                val isSelected = (selectedPart == part)
                val summary = summaries.firstOrNull { it.part == part }
                val countText = when (part) {
                    ToeicPart.PART1 -> "25 題"
                    ToeicPart.PART2 -> "25 題"
                    ToeicPart.PART3 -> "9 組"
                    ToeicPart.PART4 -> "9 組"
                }

                val backgroundColor by animateColorAsState(
                    targetValue = if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.Surface,
                    animationSpec = tween(durationMillis = 200),
                    label = "part_button_bg"
                )
                val textColor by animateColorAsState(
                    targetValue = if (isSelected) Color.White else EnglishCoachColors.TextPrimary,
                    animationSpec = tween(durationMillis = 200),
                    label = "part_button_text"
                )

                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(12.dp))
                        .background(backgroundColor)
                        .border(
                            width = 1.dp,
                            color = if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.Border.copy(alpha = 0.5f),
                            shape = RoundedCornerShape(12.dp)
                        )
                        .clickable(role = Role.Tab) {
                            onSelectPart(part)
                        }
                        .padding(vertical = 10.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(3.dp)
                    ) {
                        Text(
                            text = "Part ${part.number}",
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 14.sp,
                                fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                            ),
                            color = textColor
                        )
                        Text(
                            text = countText,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                color = if (isSelected) Color.White.copy(alpha = 0.9f) else EnglishCoachColors.TextSecondary
                            )
                        )
                    }
                }
            }
        }

        // Subtitle Description Row
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            val partIcon = when (selectedPart) {
                ToeicPart.PART1 -> EnglishCoachIcons.Description
                ToeicPart.PART2 -> EnglishCoachIcons.Speaker
                ToeicPart.PART3 -> EnglishCoachIcons.Person
                ToeicPart.PART4 -> EnglishCoachIcons.Speaker
            }
            Icon(
                imageVector = partIcon,
                contentDescription = null,
                tint = EnglishCoachColors.TextSecondary,
                modifier = Modifier.size(14.dp)
            )
            Text(
                text = selectedPart.subtitle,
                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}

// MARK: - Quick Action Button

@Composable
private fun StartPracticeAction(
    selectedPart: ToeicPart,
    canPractice: Boolean,
    onStartPractice: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(46.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(
                Brush.linearGradient(
                    colors = listOf(
                        EnglishCoachColors.Purple,
                        Color(0xFF6366F1)
                    )
                )
            )
            .clickable(role = Role.Button) { onStartPractice() },
        contentAlignment = Alignment.Center
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Icon(
                imageVector = EnglishCoachIcons.PlayArrow,
                contentDescription = null,
                tint = Color.White,
                modifier = Modifier.size(18.dp)
            )
            Text(
                text = "開始 ${selectedPart.title} 練習",
                style = EnglishCoachTypography.button.copy(
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = Color.White
            )
        }
    }
}

// MARK: - Material List Section

@Composable
private fun MaterialListSection(
    selectedPart: ToeicPart,
    items: List<ToeicHubItem>,
    isPremium: Boolean,
    onItemClick: (ToeicHubItem) -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        // Section Header
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                text = "${selectedPart.title} 教材清單",
                style = EnglishCoachTypography.screenTitle.copy(
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.TextPrimary
            )
            Text(
                text = "共 ${items.size} ${if (selectedPart == ToeicPart.PART3 || selectedPart == ToeicPart.PART4) "組" else "題"}",
                style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                color = EnglishCoachColors.TextSecondary
            )
        }

        // Item Cards
        items.forEach { item ->
            MaterialCard(
                item = item,
                isPremium = isPremium,
                onClick = { onItemClick(item) }
            )
        }
    }
}

@Composable
private fun MaterialCard(
    item: ToeicHubItem,
    isPremium: Boolean,
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button) { onClick() },
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            // Left Graphic: 72x72 photo thumbnail for Part 1, 52x52 circle for Part 2/3/4
            if (item.part == ToeicPart.PART1) {
                val resId = getPart1DrawableRes(item.imageName)
                if (resId != 0) {
                    Image(
                        painter = painterResource(id = resId),
                        contentDescription = item.title,
                        modifier = Modifier
                            .size(72.dp)
                            .clip(RoundedCornerShape(12.dp)),
                        contentScale = ContentScale.Crop
                    )
                } else {
                    Box(
                        modifier = Modifier
                            .size(72.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.12f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Description,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(24.dp)
                        )
                    }
                }
            } else {
                Box(
                    modifier = Modifier
                        .size(52.dp)
                        .clip(CircleShape)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f)),
                    contentAlignment = Alignment.Center
                ) {
                    val icon = when (item.part) {
                        ToeicPart.PART2 -> EnglishCoachIcons.Speaker
                        ToeicPart.PART3 -> EnglishCoachIcons.Person
                        ToeicPart.PART4 -> EnglishCoachIcons.Speaker
                        else -> EnglishCoachIcons.Speaker
                    }
                    Icon(
                        imageVector = icon,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(22.dp)
                    )
                }
            }

            // Middle Column: Title & Subtitle/Tags
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = item.title,
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 14.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary,
                        maxLines = 1,
                        softWrap = false,
                        modifier = Modifier.weight(1f, fill = false)
                    )

                    Spacer(modifier = Modifier.width(6.dp))

                    if (isPremium) {
                        Icon(
                            imageVector = EnglishCoachIcons.CheckCircle,
                            contentDescription = "已解鎖",
                            tint = EnglishCoachColors.Green,
                            modifier = Modifier.size(16.dp)
                        )
                    } else if (item.isUnlocked) {
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(6.dp))
                                .background(EnglishCoachColors.Green.copy(alpha = 0.12f))
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = "已解鎖",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = EnglishCoachColors.Green
                                )
                            )
                        }
                    } else if (!item.canAccess) {
                        Icon(
                            imageVector = Icons.Filled.Lock,
                            contentDescription = "未解鎖",
                            tint = EnglishCoachColors.TextSecondary,
                            modifier = Modifier.size(14.dp)
                        )
                    }
                }

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                            .padding(horizontal = 6.dp, vertical = 2.dp)
                    ) {
                        Text(
                            text = item.tag,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Medium,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }

                    if (item.subtitle.isNotBlank()) {
                        Text(
                            text = item.subtitle,
                            style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                            color = EnglishCoachColors.TextSecondary,
                            maxLines = 1
                        )
                    }
                }
            }

            // Right Trailing: Chevron
            Icon(
                imageVector = EnglishCoachIcons.ChevronRight,
                contentDescription = null,
                tint = EnglishCoachColors.TextSecondary,
                modifier = Modifier.size(14.dp)
            )
        }
    }
}
