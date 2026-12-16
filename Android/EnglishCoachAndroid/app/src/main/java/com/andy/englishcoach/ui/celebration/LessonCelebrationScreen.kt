package com.andy.englishcoach.ui.celebration

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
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
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.R
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * LessonCelebrationScreen celebrates completion of daily learning sessions.
 * Features animated Purple Parrot hero, practice encouragement, and Google Play rating link.
 * Mirrors iOS LessonCelebrationView.swift.
 */
@Composable
fun LessonCelebrationScreen(
    onNavigateToTranslation: () -> Unit,
    onNavigateToReview: () -> Unit,
    onDismiss: () -> Unit,
    canClaimRewardedCombo: Boolean = false,
    hasClaimedRewardedCombo: Boolean = false,
    onWatchRewardedAd: (() -> Unit)? = null,
    onStartExtraWords: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val scrollState = rememberScrollState()

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(scrollState)
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            // Top Bar with Skip ("跳過")
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = EnglishCoachSpacing.md),
                horizontalArrangement = Arrangement.End
            ) {
                TextButton(onClick = onDismiss) {
                    Text(
                        text = "跳過",
                        style = EnglishCoachTypography.secondary.copy(fontWeight = FontWeight.Medium),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }

            // Animated Purple Parrot Hero
            AnimatedPurpleParrotHero(
                size = 112.dp,
                containerHeight = 160.dp
            )

            // Main Congratulations Content (Requirement 六)
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
            ) {
                Text(
                    text = "今日的練習結束",
                    style = EnglishCoachTypography.screenTitle.copy(
                        fontSize = 24.sp,
                        fontWeight = FontWeight.Bold
                    ),
                    color = EnglishCoachColors.TextPrimary,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "感謝練習！💜",
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontSize = 17.sp,
                        fontWeight = FontWeight.SemiBold
                    ),
                    color = EnglishCoachColors.Purple,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "恭喜完成今天的練習！🎉",
                    style = EnglishCoachTypography.body.copy(
                        fontSize = 15.sp,
                        lineHeight = 22.sp
                    ),
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(horizontal = EnglishCoachSpacing.md)
                )
            }

            // Option C: Extra Bonus Reward Unlock Card or Button
            if (hasClaimedRewardedCombo && onStartExtraWords != null) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.secondaryCard,
                    colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                    border = androidx.compose.foundation.BorderStroke(
                        1.dp,
                        EnglishCoachColors.Purple.copy(alpha = 0.25f)
                    ),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(EnglishCoachSpacing.lg),
                        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.CheckCircle,
                                contentDescription = null,
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = "🎉 額外學習已解鎖！",
                                style = EnglishCoachTypography.button,
                                color = EnglishCoachColors.TextPrimary
                            )
                        }
                        Text(
                            text = "已成功解鎖額外 5 個單字卡＋5 題單字測驗！您可以立即開始學習，或稍後再學。",
                            style = EnglishCoachTypography.caption,
                            color = EnglishCoachColors.TextSecondary
                        )
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(48.dp)
                                .clip(EnglishCoachShapes.button)
                                .background(EnglishCoachGradients.purpleBlue)
                                .clickable(role = Role.Button, onClick = onStartExtraWords),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = "開始學習額外 5 個單字卡 ➜",
                                style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                                color = Color.White
                            )
                        }
                    }
                }
            } else if (canClaimRewardedCombo && onWatchRewardedAd != null) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleOrange)
                        .clickable(role = Role.Button, onClick = onWatchRewardedAd),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.PlayArrow,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(20.dp)
                        )
                        Text(
                            text = "觀看廣告，解鎖額外 5 個單字＋5 題測驗",
                            style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                            color = Color.White
                        )
                    }
                }
            } else if (hasClaimedRewardedCombo) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(46.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f)),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Check,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            text = "今日額外獎勵已領取",
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 14.sp,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }
            }

            // Practice Encouragement Card (Voice Translation Shortcut)
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                border = androidx.compose.foundation.BorderStroke(
                    1.dp,
                    EnglishCoachColors.Purple.copy(alpha = 0.2f)
                ),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(EnglishCoachSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Mic,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            text = "想繼續練習嗎？",
                            style = EnglishCoachTypography.button,
                            color = EnglishCoachColors.TextPrimary
                        )
                    }
                    Text(
                        text = "試試即時雙向語音翻譯，將剛學到的英文用在真實情境中。",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }

            // Google Play Rating Card
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                border = androidx.compose.foundation.BorderStroke(
                    1.dp,
                    EnglishCoachColors.Orange.copy(alpha = 0.25f)
                ),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(EnglishCoachSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Star,
                            contentDescription = null,
                            tint = EnglishCoachColors.Orange,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            text = "喜歡今天的學習體驗嗎？",
                            style = EnglishCoachTypography.button,
                            color = EnglishCoachColors.TextPrimary
                        )
                    }
                    Text(
                        text = "您的鼓勵是我們前進的最大動力！歡迎前往 Google Play 為 EnglishCoach 留下好評或回饋。",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(10.dp))
                            .background(EnglishCoachColors.Orange.copy(alpha = 0.12f))
                            .clickable(role = Role.Button) {
                                openGooglePlayStore(context)
                            }
                            .padding(horizontal = 14.dp, vertical = 8.dp)
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.ArrowForward,
                                contentDescription = null,
                                tint = EnglishCoachColors.Orange,
                                modifier = Modifier.size(14.dp)
                            )
                            Text(
                                text = "前往 Google Play 評分",
                                style = EnglishCoachTypography.caption.copy(
                                    fontWeight = FontWeight.Bold,
                                    color = EnglishCoachColors.Orange
                                )
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(EnglishCoachSpacing.xs))

            // Action Buttons
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = EnglishCoachSpacing.xl),
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
            ) {
                // Primary Finish Action: Return to Home (Requirement 六)
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleBlue)
                        .clickable(role = Role.Button, onClick = onDismiss),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "返回首頁",
                        style = EnglishCoachTypography.button,
                        color = Color.White
                    )
                }

                // Option D: Continue Learning: Instant Voice Translation
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                        .clickable(role = Role.Button, onClick = onNavigateToTranslation),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Mic,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            text = "繼續練習：雙向即時翻譯",
                            style = EnglishCoachTypography.button,
                            color = EnglishCoachColors.Purple
                        )
                    }
                }

                // Smart Review Center
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachColors.Surface)
                        .border(1.dp, EnglishCoachColors.CardBorder, EnglishCoachShapes.button)
                        .clickable(role = Role.Button, onClick = onNavigateToReview),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.CalendarClock,
                            contentDescription = null,
                            tint = EnglishCoachColors.TextSecondary,
                            modifier = Modifier.size(18.dp)
                        )
                        Text(
                            text = "前往智慧複習中心",
                            style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }

                // Option A: Share EnglishCoach
                TextButton(
                    onClick = { shareEnglishCoach(context) },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Share,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "分享 EnglishCoach 給好友",
                            style = EnglishCoachTypography.caption.copy(
                                fontWeight = FontWeight.SemiBold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }

                // Option B: Rate App on Google Play
                TextButton(
                    onClick = { openGooglePlayStore(context) },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Star,
                            contentDescription = null,
                            tint = EnglishCoachColors.Orange,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "在 Google Play 留下好評 ★★★★★",
                            style = EnglishCoachTypography.caption.copy(
                                fontWeight = FontWeight.SemiBold,
                                color = EnglishCoachColors.TextPrimary
                            )
                        )
                    }
                }
            }
        }
    }
}

fun shareEnglishCoach(context: Context) {
    try {
        val shareText = "推薦好用的英文學習 App：EnglishCoach！\n" +
                "每天高效累積多益核心單字與聽力特訓，搭配 SM-2 間隔複習與即時雙向語音翻譯。\n" +
                "Google Play 商店下載：https://play.google.com/store/apps/details?id=${context.packageName}\n" +
                "官網連結：https://chunchiech.github.io/EnglishCoach/"
        val sendIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, "推薦好用的英文學習 App：EnglishCoach")
            putExtra(Intent.EXTRA_TEXT, shareText)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        val chooser = Intent.createChooser(sendIntent, "分享 EnglishCoach 給朋友").apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(chooser)
    } catch (_: Exception) {
        // Safe fallback
    }
}

fun openGooglePlayStore(context: Context) {
    try {
        val intent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("market://details?id=${context.packageName}")
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    } catch (_: Exception) {
        val webIntent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("https://play.google.com/store/apps/details?id=${context.packageName}")
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(webIntent)
    }
}
