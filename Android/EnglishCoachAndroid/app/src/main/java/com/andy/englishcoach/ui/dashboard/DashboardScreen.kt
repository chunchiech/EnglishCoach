package com.andy.englishcoach.ui.dashboard

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.announcement.AnnouncementUiState
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.ui.announcement.DashboardAnnouncementCard
import com.andy.englishcoach.ui.components.DailyTargetBottomSheet
import com.andy.englishcoach.ui.components.ProgressRing
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import java.util.Locale

/**
 * Android EnglishCoach Home Hub (Dashboard).
 * Source of truth: iOS DashboardView.swift.
 */
@Composable
fun DashboardScreen(
    viewModel: DashboardViewModel,
    onStartLearning: () -> Unit,
    onStartQuiz: () -> Unit,
    onNavigateToReview: () -> Unit,
    onNavigateToSettings: () -> Unit = {},
    onNavigateToPaywall: () -> Unit = {},
    onNavigateToToeic: () -> Unit = {},
    onNavigateToReading: () -> Unit = {},
    onNavigateToTranslation: () -> Unit = {},
    onNavigateToPhotoTranslation: () -> Unit = {},
    onNavigateToWordContext: () -> Unit = {},
    onNavigateToCelebration: () -> Unit = {},
    announcementUiState: AnnouncementUiState? = null,
    onNavigateToAnnouncements: () -> Unit = {},
    onWatchRewardedComboAd: (() -> Unit)? = null,
    onNavigateToLibrary: (() -> Unit)? = null,
    onNavigateToSavedWords: (() -> Unit)? = null,
    onNavigateToChristmasShare: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val state by viewModel.uiState.collectAsState()

    LaunchedEffect(Unit) {
        viewModel.refresh()
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(bottom = EnglishCoachSpacing.xxxl),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxl)
        ) {
            // 1. Header Section
            DashboardHeader(
                greeting = state.greeting,
                isPremium = state.isPremium,
                onNavigateToPaywall = onNavigateToPaywall,
                onNavigateToSettings = onNavigateToSettings
            )

            // 2. Target Level Selector (Segmented Control)
            TargetLevelSelector(
                selectedTarget = state.targetLevel,
                onTargetSelected = { target ->
                    if (!viewModel.selectTargetLevelWithGate(target)) {
                        onNavigateToPaywall()
                    }
                }
            )

            // 3. Daily Practice Hero Card
            DailyPracticeHeroCard(
                state = state,
                onCtaClicked = {
                    when (state.ctaAction) {
                        DashboardCtaAction.START_LEARNING -> onStartLearning()
                        DashboardCtaAction.START_QUIZ -> onStartQuiz()
                        DashboardCtaAction.NAVIGATE_REVIEW -> onNavigateToReview()
                        DashboardCtaAction.COMPLETED -> {
                            if (state.reviewCount > 0) {
                                onNavigateToReview()
                            } else {
                                onNavigateToCelebration()
                            }
                        }
                    }
                },
                onAdjustDailyTargetClicked = {
                    viewModel.setDailyTargetSheetVisible(true)
                },
                onCelebrationClicked = onNavigateToCelebration,
                onWatchRewardedComboAd = onWatchRewardedComboAd
            )

            // 3.4 Christmas Gift Campaign Hero Card (12/1–12/31 Asia/Taipei)
            if (state.isChristmasSeason && onNavigateToChristmasShare != null) {
                ChristmasGiftHeroCard(
                    isUnlockedPermanently = state.isReadingUnlockedPermanently,
                    onOpenShareUnlock = onNavigateToChristmasShare,
                    onStartReading = onNavigateToReading
                )
            }

            // 3.5 Post-Completion Recommendations (iOS DashboardCompletionRecommendationsView parity)
            if (state.ctaAction == DashboardCtaAction.COMPLETED || state.todayProgress >= 1f) {
                CompletionRecommendationsCard(
                    onNavigateToToeic = onNavigateToToeic,
                    onNavigateToReading = onNavigateToReading
                )
            }

            // 4. Statistics Section (2x2 Grid + Optional Legacy Section)
            StatisticsSection(
                learnedWords = state.learnedWords,
                totalWords = state.totalWords,
                totalCoreVocabularyCount = state.totalCoreVocabularyCount,
                studyStreakDays = state.studyStreakDays,
                accuracyDisplayText = state.accuracyDisplayText,
                accuracySubTitle = state.accuracySubTitle,
                hasLegacyStats = state.hasLegacyStats,
                legacyAccuracyDisplayText = state.legacyAccuracyDisplayText,
                legacyTotalAttempts = state.legacyTotalAttempts
            )

            // 5. Action Section: Announcements, TOEIC, Smart Review Center & Premium
            ActionSection(
                reviewCount = state.reviewCount,
                isPremium = state.isPremium,
                isChristmasSeason = state.isChristmasSeason,
                isReadingUnlockedPermanently = state.isReadingUnlockedPermanently,
                announcementUiState = announcementUiState,
                onAnnouncementsClicked = onNavigateToAnnouncements,
                onReviewCenterClicked = onNavigateToReview,
                onPremiumClicked = onNavigateToPaywall,
                onToeicClicked = onNavigateToToeic,
                onReadingClicked = onNavigateToReading,
                onTranslationClicked = onNavigateToTranslation,
                onPhotoTranslationClicked = onNavigateToPhotoTranslation,
                onWordContextClicked = onNavigateToWordContext,
                onStartSpeakingPractice = onStartLearning
            )
        }

        if (state.showDailyTargetSheet) {
            DailyTargetBottomSheet(
                currentTarget = state.dailyTarget,
                isPremium = state.isPremium,
                availableTargets = state.availableDailyTargets,
                onDismiss = { viewModel.setDailyTargetSheetVisible(false) },
                onSelectTarget = { target ->
                    viewModel.selectDailyTarget(target)
                    viewModel.setDailyTargetSheetVisible(false)
                },
                onOpenPaywall = {
                    viewModel.setDailyTargetSheetVisible(false)
                    onNavigateToPaywall()
                }
            )
        }
    }
}

@Composable
private fun DashboardHeader(
    greeting: String,
    isPremium: Boolean = false,
    onNavigateToPaywall: () -> Unit = {},
    onNavigateToSettings: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.xl),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)) {
            Text(
                text = greeting,
                style = EnglishCoachTypography.secondary.copy(
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.Purple
            )
            Text(
                text = "EnglishCoach",
                style = EnglishCoachTypography.hero,
                color = EnglishCoachColors.TextPrimary
            )
        }

        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
        ) {
            // Interactive Membership / Upgrade Capsule (iOS DashboardView parity)
            Box(
                modifier = Modifier
                    .clip(CircleShape)
                    .then(
                        if (isPremium) {
                            Modifier.background(EnglishCoachColors.Orange.copy(alpha = 0.14f))
                        } else {
                            Modifier.background(EnglishCoachGradients.purpleBlue)
                        }
                    )
                    .clickable(role = Role.Button, onClick = onNavigateToPaywall)
                    .padding(horizontal = EnglishCoachSpacing.md, vertical = EnglishCoachSpacing.sm)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Crown,
                        contentDescription = if (isPremium) "PRO 會員" else "升級",
                        tint = if (isPremium) EnglishCoachColors.Orange else Color.White,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = if (isPremium) "PRO" else "升級",
                        style = EnglishCoachTypography.caption.copy(
                            fontWeight = FontWeight.Bold
                        ),
                        color = if (isPremium) EnglishCoachColors.Orange else Color.White
                    )
                }
            }

            // Settings Button
            Box(
                modifier = Modifier
                    .size(36.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Surface)
                    .border(1.dp, EnglishCoachColors.CardBorder, CircleShape)
                    .clickable(onClick = onNavigateToSettings),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Settings,
                    contentDescription = "設定",
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(20.dp)
                )
            }
        }
    }
}

@Composable
private fun TargetLevelSelector(
    selectedTarget: ToeicTarget,
    onTargetSelected: (ToeicTarget) -> Unit,
    modifier: Modifier = Modifier
) {
    val targets = listOf(
        ToeicTarget.BASIC,
        ToeicTarget.ADVANCED,
        ToeicTarget.GOLD
    )

    Box(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .height(42.dp)
            .clip(RoundedCornerShape(21.dp))
            .background(EnglishCoachColors.SurfaceVariant.copy(alpha = 0.75f))
            .padding(3.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxSize(),
            horizontalArrangement = Arrangement.spacedBy(2.dp)
        ) {
            targets.forEach { target ->
                val isSelected = target == selectedTarget
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .fillMaxSize()
                        .clip(RoundedCornerShape(18.dp))
                        .background(if (isSelected) EnglishCoachColors.Surface else Color.Transparent)
                        .clickable(role = Role.Tab) {
                            if (!isSelected) {
                                onTargetSelected(target)
                            }
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = target.displayName,
                        style = EnglishCoachTypography.bodyMedium.copy(
                            fontSize = 13.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                        ),
                        color = if (isSelected) EnglishCoachColors.TextPrimary else EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun DailyPracticeHeroCard(
    state: DashboardUiState,
    onCtaClicked: () -> Unit,
    onAdjustDailyTargetClicked: () -> Unit,
    onCelebrationClicked: () -> Unit = {},
    onWatchRewardedComboAd: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    Card(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.5f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.cardPadding),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xl)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xl),
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Progress Ring
                ProgressRing(
                    progress = state.todayProgress,
                    size = 110.dp,
                    strokeWidth = 11.dp,
                    centerText = if (state.isUnlimitedTarget) "∞" else null
                )

                // Practice & Quota Info
                Column(
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
                ) {
                    Text(
                        text = "每日練習",
                        style = EnglishCoachTypography.sectionHeader,
                        color = EnglishCoachColors.TextPrimary
                    )

                    // 1. 今日字卡
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Book,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(13.dp)
                        )
                        val wordLimit = if (state.isUnlimitedTarget) "不限" else "${state.dailyTarget}"
                        val completedWords = if (state.isLearningCompleted) wordLimit else "${state.todayWordsCompletedCount}"
                        Text(
                            text = "今日字卡：$completedWords / $wordLimit",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 13.sp,
                                fontWeight = FontWeight.SemiBold
                            ),
                            color = EnglishCoachColors.TextPrimary
                        )
                    }

                    // 2. 今日單字測驗
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.CheckCircle,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(13.dp)
                        )
                        val quizLimit = if (state.isUnlimitedTarget) "不限" else "${state.dailyTarget}"
                        Text(
                            text = "今日單字測驗：${state.todayQuizCompletedCount} / $quizLimit",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                    }

                    // 3. 今日語音翻譯
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Mic,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(13.dp)
                        )
                        val voiceText = if (state.isPremium) {
                            "今日語音翻譯：不限額度"
                        } else {
                            "今日語音翻譯：${state.remainingVoiceTranslations} / ${state.maxVoiceTranslations}"
                        }
                        Text(
                            text = voiceText,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Medium
                            ),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }

                    val adjustTargetText = if (state.isUnlimitedTarget) {
                        "調整每日學習量：不限"
                    } else {
                        "調整每日學習量：${state.dailyTarget} 題"
                    }
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(8.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                            .clickable { onAdjustDailyTargetClicked() }
                            .padding(horizontal = 8.dp, vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Settings,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(12.dp)
                        )
                        Text(
                            text = adjustTargetText,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                        Icon(
                            imageVector = EnglishCoachIcons.ChevronRight,
                            contentDescription = "調整每日學習量",
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(12.dp)
                        )
                    }
                }
            }

            // Dynamic CTA Button
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(50.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(
                        EnglishCoachGradients.purpleBlue
                    )
                    .clickable(role = Role.Button) {
                        onCtaClicked()
                    },
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = state.ctaTitle,
                    style = EnglishCoachTypography.button,
                    color = Color.White
                )
            }

            if (state.canClaimDailyComboReward && onWatchRewardedComboAd != null) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.orangePurple)
                        .clickable(role = Role.Button, onClick = onWatchRewardedComboAd),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.PlayArrow,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            text = "看廣告，解鎖 5 個單字＋5 題測驗",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = Color.White
                        )
                    }
                }
            }

            if (state.todayProgress >= 1f || state.ctaAction == DashboardCtaAction.COMPLETED) {
                TextButton(
                    onClick = onCelebrationClicked,
                    modifier = Modifier.align(Alignment.CenterHorizontally)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Star,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "查看今日學習成就與動畫 🎉",
                            style = EnglishCoachTypography.caption.copy(
                                fontWeight = FontWeight.SemiBold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun CompletionRecommendationsCard(
    onNavigateToToeic: () -> Unit,
    onNavigateToReading: () -> Unit,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
    ) {
        Text(
            text = "今日單字已完成・推薦延伸練習",
            style = EnglishCoachTypography.sectionHeader,
            color = EnglishCoachColors.TextPrimary
        )
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            Card(
                modifier = Modifier
                    .weight(1f)
                    .clickable(role = Role.Button, onClick = onNavigateToToeic),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.25f))
            ) {
                Column(
                    modifier = Modifier.padding(EnglishCoachSpacing.md),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "TOEIC 聽力",
                        style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                        color = EnglishCoachColors.Purple
                    )
                    Text(
                        text = "Part 1–4 實戰精聽",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
            Card(
                modifier = Modifier
                    .weight(1f)
                    .clickable(role = Role.Button, onClick = onNavigateToReading),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Blue.copy(alpha = 0.25f))
            ) {
                Column(
                    modifier = Modifier.padding(EnglishCoachSpacing.md),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "TOEIC 閱讀",
                        style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                        color = EnglishCoachColors.Blue
                    )
                    Text(
                        text = "Part 5–7 閱讀測驗",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun StatisticsSection(
    learnedWords: Int,
    totalWords: Int,
    totalCoreVocabularyCount: Int = 3600,
    studyStreakDays: Int = 0,
    accuracyDisplayText: String,
    accuracySubTitle: String,
    hasLegacyStats: Boolean = false,
    legacyAccuracyDisplayText: String = "--",
    legacyTotalAttempts: Int = 0,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
    ) {
        Text(
            text = "統計",
            style = EnglishCoachTypography.sectionHeader,
            color = EnglishCoachColors.TextPrimary
        )

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            // Stat 1: Learned Words
            StatBox(
                modifier = Modifier.weight(1f),
                title = "已學習",
                value = learnedWords.toString(),
                subTitle = "共 $totalWords 個單字",
                icon = EnglishCoachIcons.Book,
                color = EnglishCoachColors.Blue
            )

            // Stat 2: Accuracy
            StatBox(
                modifier = Modifier.weight(1f),
                title = "測驗正確率",
                value = accuracyDisplayText,
                subTitle = accuracySubTitle,
                icon = EnglishCoachIcons.Percent,
                color = EnglishCoachColors.Green
            )
        }

        // Row 2: Core Vocabulary & Study Streak (iOS DashboardStatsGrid 2x2 parity)
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            StatBox(
                modifier = Modifier.weight(1f),
                title = "核心單字庫",
                value = String.format(java.util.Locale.US, "%,d", totalCoreVocabularyCount),
                subTitle = "TOEIC 全分級字彙",
                icon = EnglishCoachIcons.Trophy,
                color = EnglishCoachColors.Purple
            )

            StatBox(
                modifier = Modifier.weight(1f),
                title = "連續學習",
                value = "$studyStreakDays 天",
                subTitle = if (studyStreakDays > 0) "保持每日學習節奏" else "完成練習開始累積",
                icon = EnglishCoachIcons.Calendar,
                color = EnglishCoachColors.Orange
            )
        }

        // Legacy Historical Statistics (Independent Section, only shown when legacy data exists)
        if (hasLegacyStats) {
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface.copy(alpha = 0.65f)),
                border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.4f)),
                elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = EnglishCoachSpacing.md, vertical = EnglishCoachSpacing.sm),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.History,
                            contentDescription = null,
                            tint = EnglishCoachColors.TextSecondary,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "舊版歷史學習統計",
                            style = EnglishCoachTypography.caption,
                            color = EnglishCoachColors.TextSecondary
                        )
                    }

                    Text(
                        text = "舊版歷史彙總：$legacyAccuracyDisplayText ($legacyTotalAttempts 題)",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun StatBox(
    title: String,
    value: String,
    subTitle: String,
    icon: ImageVector,
    color: Color,
    modifier: Modifier = Modifier
) {
    Card(
        modifier = modifier,
        shape = EnglishCoachShapes.secondaryCard,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.5f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            Box(
                modifier = Modifier
                    .size(32.dp)
                    .clip(CircleShape)
                    .background(color.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = title,
                    tint = color,
                    modifier = Modifier.size(16.dp)
                )
            }

            Column(verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)) {
                Text(
                    text = value,
                    style = EnglishCoachTypography.screenTitle,
                    color = EnglishCoachColors.TextPrimary
                )
                Text(
                    text = title,
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    ),
                    color = EnglishCoachColors.TextPrimary
                )
                Text(
                    text = subTitle,
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 11.sp
                    ),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }
    }
}

@Composable
private fun ActionSection(
    reviewCount: Int,
    isPremium: Boolean = false,
    isChristmasSeason: Boolean = false,
    isReadingUnlockedPermanently: Boolean = false,
    announcementUiState: AnnouncementUiState? = null,
    onAnnouncementsClicked: () -> Unit = {},
    onReviewCenterClicked: () -> Unit,
    onPremiumClicked: () -> Unit = {},
    onToeicClicked: () -> Unit = {},
    onReadingClicked: () -> Unit = {},
    onTranslationClicked: () -> Unit = {},
    onPhotoTranslationClicked: () -> Unit = {},
    onWordContextClicked: () -> Unit = {},
    onStartSpeakingPractice: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
    ) {
        // Announcement Center Entry Card (最新公告)
        if (announcementUiState != null) {
            DashboardAnnouncementCard(
                uiState = announcementUiState,
                onOpenAnnouncementCenter = onAnnouncementsClicked
            )
        }

        // TOEIC Listening Section Card
        if (com.andy.englishcoach.config.FeatureFlags.IS_TOEIC_PRACTICE_ENABLED) {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable(role = Role.Button) {
                        onToeicClicked()
                    },
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.25f)),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(EnglishCoachSpacing.lg),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
                ) {
                    val iconColor = EnglishCoachColors.Purple
                    Box(
                        modifier = Modifier
                            .size(44.dp)
                            .clip(CircleShape)
                            .background(iconColor.copy(alpha = 0.12f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Speaker,
                            contentDescription = "英文聽力練習",
                            tint = iconColor,
                            modifier = Modifier.size(20.dp)
                        )
                    }

                    Column(
                        modifier = Modifier.weight(1f),
                        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Text(
                                text = "英文聽力練習",
                                style = EnglishCoachTypography.button.copy(
                                    fontSize = 16.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = EnglishCoachColors.TextPrimary
                            )
                            Box(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(4.dp))
                                    .background(EnglishCoachColors.Purple.copy(alpha = 0.15f))
                                    .padding(horizontal = 6.dp, vertical = 2.dp)
                            ) {
                                Text(
                                    text = "Part 1~4",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 10.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = EnglishCoachColors.Purple
                                    )
                                )
                            }
                        }
                        Text(
                            text = "四大題型原創教材・五段變速與逐句中英精聽",
                            style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                            color = EnglishCoachColors.TextSecondary,
                            maxLines = 1
                        )
                    }

                Icon(
                    imageVector = EnglishCoachIcons.ChevronRight,
                    contentDescription = null,
                    tint = EnglishCoachColors.TextSecondary,
                    modifier = Modifier.size(14.dp)
                )
            }
        }
        }

        // TOEIC Reading Part 5~7 Entry Card (Stage M6)
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .clickable(role = Role.Button) {
                    onReadingClicked()
                },
            shape = EnglishCoachShapes.secondaryCard,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
            border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.25f)),
            elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(EnglishCoachSpacing.lg),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
            ) {
                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f)),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Description,
                        contentDescription = "TOEIC 閱讀訓練",
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(20.dp)
                    )
                }

                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Text(
                            text = "TOEIC 閱讀訓練",
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 16.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.TextPrimary
                        )
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(4.dp))
                                .background(
                                    if (isChristmasSeason && !isReadingUnlockedPermanently)
                                        Color(0xFFC41E3A).copy(alpha = 0.12f)
                                    else
                                        EnglishCoachColors.Purple.copy(alpha = 0.15f)
                                )
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = if (isChristmasSeason && !isReadingUnlockedPermanently)
                                    com.andy.englishcoach.christmas.ChristmasThemeManager.CARD_BADGE_CHRISTMAS
                                else
                                    "Part 5~7",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 10.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (isChristmasSeason && !isReadingUnlockedPermanently)
                                        Color(0xFFC41E3A)
                                    else
                                        EnglishCoachColors.Purple
                                )
                            )
                        }
                    }
                    Text(
                        text = "句子填空、段落克漏字與單／雙／三篇閱讀理解",
                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                        color = EnglishCoachColors.TextSecondary,
                        maxLines = 1
                    )
                }

                Icon(
                    imageVector = EnglishCoachIcons.ChevronRight,
                    contentDescription = null,
                    tint = EnglishCoachColors.TextSecondary,
                    modifier = Modifier.size(14.dp)
                )
            }
        }

        // Smart Review Center Action Card
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .clickable(role = Role.Button) {
                    onReviewCenterClicked()
                },
            shape = EnglishCoachShapes.secondaryCard,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
            border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.5f)),
            elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(EnglishCoachSpacing.lg),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
            ) {
                val iconColor = EnglishCoachColors.Orange
                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(iconColor.copy(alpha = 0.12f)),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.CalendarClock,
                        contentDescription = "智慧複習中心",
                        tint = iconColor,
                        modifier = Modifier.size(20.dp)
                    )
                }

                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                ) {
                    Text(
                        text = "智慧複習中心",
                        style = EnglishCoachTypography.button,
                        color = EnglishCoachColors.TextPrimary
                    )
                    Text(
                        text = if (reviewCount > 0) "${reviewCount} 個單字待加強與複習" else "目前沒有待複習單字",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }

                if (reviewCount > 0) {
                    Box(
                        modifier = Modifier
                            .clip(EnglishCoachShapes.pill)
                            .background(EnglishCoachColors.Orange)
                            .padding(horizontal = EnglishCoachSpacing.sm, vertical = EnglishCoachSpacing.xxs),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = reviewCount.toString(),
                            style = EnglishCoachTypography.caption.copy(
                                fontWeight = FontWeight.Bold
                            ),
                            color = Color.White
                        )
                    }
                }

                Icon(
                    imageVector = EnglishCoachIcons.ChevronRight,
                    contentDescription = null,
                    tint = EnglishCoachColors.TextSecondary,
                    modifier = Modifier.size(14.dp)
                )
            }
        }

        // 4. 英文翻譯工具整合區 (iOS DashboardView.swift lines 718-782 parity)
        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 4.dp, vertical = 2.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Sparkles,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        text = "英文翻譯工具",
                        style = EnglishCoachTypography.sectionHeader.copy(
                            fontSize = 17.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                }

                Text(
                    text = "口說・截圖・例句",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold
                    ),
                    color = EnglishCoachColors.Purple,
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                        .padding(horizontal = 8.dp, vertical = 3.dp)
                )
            }

            // Card 1: 照片截圖即時翻譯 (首頁推薦卡片)
            DashboardTranslationToolCard(
                title = "照片截圖即時翻譯",
                subtitle = "拍照或匯入截圖，快速辨識英文內容並翻譯成繁體中文，還能將重要單字加入複習。",
                icon = EnglishCoachIcons.Camera,
                iconTint = EnglishCoachColors.Purple,
                iconGradientColors = listOf(
                    EnglishCoachColors.Blue.copy(alpha = 0.15f),
                    EnglishCoachColors.Purple.copy(alpha = 0.15f)
                ),
                badgeText = "推薦",
                onClick = onPhotoTranslationClicked
            )

            // Card 2: 雙向語音即時翻譯
            DashboardTranslationToolCard(
                title = "雙向語音即時翻譯",
                subtitle = "英文 ↔ 繁體中文即時口說辨識、雙向翻譯與自然發音。",
                icon = EnglishCoachIcons.Mic,
                iconTint = EnglishCoachColors.Indigo,
                iconGradientColors = listOf(
                    EnglishCoachColors.Indigo.copy(alpha = 0.15f),
                    EnglishCoachColors.Purple.copy(alpha = 0.15f)
                ),
                onClick = onTranslationClicked
            )

            // Card 3: 單字例句情境翻譯
            DashboardTranslationToolCard(
                title = "單字例句情境翻譯",
                subtitle = "今日單字商務職場例句、情境翻譯與口說練習。",
                icon = EnglishCoachIcons.ChatBubble,
                iconTint = Color(0xFF00897B),
                iconGradientColors = listOf(
                    Color(0xFF00897B).copy(alpha = 0.15f),
                    EnglishCoachColors.Blue.copy(alpha = 0.15f)
                ),
                onClick = onWordContextClicked
            )
        }

        // Premium Promotional Area
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .clickable(role = Role.Button) {
                    onPremiumClicked()
                },
            shape = EnglishCoachShapes.secondaryCard,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
            border = androidx.compose.foundation.BorderStroke(
                1.dp,
                if (isPremium) EnglishCoachColors.Green.copy(alpha = 0.3f)
                else EnglishCoachColors.Purple.copy(alpha = 0.2f)
            ),
            elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(
                        Brush.linearGradient(
                            colors = if (isPremium) listOf(
                                EnglishCoachColors.Green.copy(alpha = 0.08f),
                                EnglishCoachColors.Blue.copy(alpha = 0.05f)
                            ) else listOf(
                                EnglishCoachColors.Purple.copy(alpha = 0.08f),
                                EnglishCoachColors.Blue.copy(alpha = 0.05f)
                            )
                        )
                    )
                    .padding(EnglishCoachSpacing.lg),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
            ) {
                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(
                            if (isPremium) EnglishCoachColors.Green.copy(alpha = 0.15f)
                            else EnglishCoachColors.Orange.copy(alpha = 0.15f)
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = if (isPremium) EnglishCoachIcons.CheckCircle else EnglishCoachIcons.Crown,
                        contentDescription = "Premium",
                        tint = if (isPremium) EnglishCoachColors.Green else EnglishCoachColors.Orange,
                        modifier = Modifier.size(20.dp)
                    )
                }

                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                ) {
                    Text(
                        text = if (isPremium) "Premium 會員" else "解鎖 Premium 尊榮會員",
                        style = EnglishCoachTypography.button,
                        color = EnglishCoachColors.TextPrimary
                    )
                    Text(
                        text = if (isPremium) "已開通無限每日練習與智慧複習" else "解鎖全 3,600 單字庫、每日無限練習與智慧複習",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                ) {
                    if (isPremium) {
                        Text(
                            text = "管理方案",
                            style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                            color = EnglishCoachColors.Purple
                        )
                    }
                    Icon(
                        imageVector = EnglishCoachIcons.ChevronRight,
                        contentDescription = if (isPremium) "管理方案" else "升級 Premium",
                        tint = if (isPremium) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary.copy(alpha = 0.5f),
                        modifier = Modifier.size(14.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun ChristmasGiftHeroCard(
    isUnlockedPermanently: Boolean,
    onOpenShareUnlock: () -> Unit,
    onStartReading: () -> Unit,
    modifier: Modifier = Modifier
) {
    val christmasGradient = Brush.linearGradient(
        colors = listOf(
            Color(0xFF4C1D95),
            Color(0xFF7F1D1D),
            Color(0xFF14532D)
        )
    )
    Card(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
        shape = EnglishCoachShapes.card,
        elevation = CardDefaults.cardElevation(defaultElevation = 4.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(christmasGradient)
                .padding(EnglishCoachSpacing.cardPadding),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
            ) {
                androidx.compose.foundation.Image(
                    painter = androidx.compose.ui.res.painterResource(id = com.andy.englishcoach.R.drawable.purple_parrot),
                    contentDescription = "聖誕波波",
                    modifier = Modifier
                        .size(56.dp)
                        .clip(CircleShape)
                )
                Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        text = com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_BADGE,
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = Color(0xFFFDE68A)
                    )
                    Text(
                        text = if (isUnlockedPermanently)
                            "🎉 100 題多益閱讀已永久解鎖！"
                        else
                            com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_MAIN_TITLE,
                        style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold),
                        color = Color.White
                    )
                }
            }
            Text(
                text = if (isUnlockedPermanently)
                    com.andy.englishcoach.christmas.ChristmasThemeManager.SUCCESS_CONTENT
                else
                    "${com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_SUBTITLE}（${com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_PERIOD}）",
                style = EnglishCoachTypography.caption,
                color = Color.White.copy(alpha = 0.9f)
            )
            Button(
                onClick = if (isUnlockedPermanently) onStartReading else onOpenShareUnlock,
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.button,
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFFF59E0B),
                    contentColor = Color(0xFF1F2937)
                )
            ) {
                Text(
                    text = if (isUnlockedPermanently)
                        "立即前往 100 題 TOEIC 閱讀 ➜"
                    else
                        com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_CTA,
                    style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold)
                )
            }
        }
    }
}

@Composable
private fun DashboardTranslationToolCard(
    title: String,
    subtitle: String,
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    iconTint: Color,
    iconGradientColors: List<Color>,
    onClick: () -> Unit,
    badgeText: String? = null
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onClick),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 14.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(48.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(androidx.compose.ui.graphics.Brush.linearGradient(iconGradientColors)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = title,
                    tint = iconTint,
                    modifier = Modifier.size(22.dp)
                )
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = title,
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 15.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                    if (!badgeText.isNullOrBlank()) {
                        Text(
                            text = badgeText,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple,
                            modifier = Modifier
                                .clip(RoundedCornerShape(6.dp))
                                .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        )
                    }
                }
                Text(
                    text = subtitle,
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        lineHeight = 17.sp
                    ),
                    color = EnglishCoachColors.TextSecondary,
                    maxLines = 2
                )
            }

            Icon(
                imageVector = EnglishCoachIcons.ChevronRight,
                contentDescription = null,
                tint = EnglishCoachColors.TextSecondary,
                modifier = Modifier.size(14.dp)
            )
        }
    }
}
