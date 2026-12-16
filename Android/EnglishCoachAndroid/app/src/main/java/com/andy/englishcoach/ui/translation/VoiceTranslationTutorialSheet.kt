package com.andy.englishcoach.ui.translation

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * VoiceTranslationTutorialSheet presenting onboarding instructions for real-time
 * bi-directional voice translation, directly matching iOS VoiceTranslationTutorialSheet.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VoiceTranslationTutorialSheet(
    onDismissRequest: () -> Unit,
    onStartPractice: () -> Unit,
    onPlaySampleAudio: () -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismissRequest,
        sheetState = sheetState,
        containerColor = EnglishCoachColors.Surface,
        shape = EnglishCoachShapes.card
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .navigationBarsPadding()
                .padding(horizontal = EnglishCoachSpacing.lg, vertical = EnglishCoachSpacing.sm)
                .verticalScroll(rememberScrollState()),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // Top Bar with Close button
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End
            ) {
                IconButton(
                    onClick = onDismissRequest,
                    modifier = Modifier.size(32.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Close,
                        contentDescription = "關閉",
                        tint = EnglishCoachColors.TextSecondary,
                        modifier = Modifier.size(20.dp)
                    )
                }
            }

            // Header Icon & Title
            Box(
                modifier = Modifier
                    .size(64.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.15f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Mic,
                    contentDescription = null,
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(32.dp)
                )
            }

            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xxs)
            ) {
                Text(
                    text = "口語即時翻譯教學",
                    style = EnglishCoachTypography.screenTitle.copy(fontSize = 22.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                Text(
                    text = "只需 5 個簡單步驟，輕鬆掌握雙向口說對話",
                    style = EnglishCoachTypography.caption,
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
            }

            // 5 Steps List
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
            ) {
                TutorialStepRow(
                    stepNumber = 1,
                    icon = EnglishCoachIcons.SwapHoriz,
                    title = "確認說話語言",
                    detail = "在畫面上方切換「英文 ➔ 中文」或「中文 ➔ 英文」，選定您即將說出的語言。"
                )

                TutorialStepRow(
                    stepNumber = 2,
                    icon = EnglishCoachIcons.Mic,
                    title = "點擊麥克風說話",
                    detail = "輕觸底部麥克風按鈕開始錄音，對著手機清楚說出完整的英文或中文句子。"
                )

                TutorialStepRow(
                    stepNumber = 3,
                    icon = EnglishCoachIcons.Speaker,
                    title = "等待辨識與翻譯",
                    detail = "說完後系統即時辨識語音內容，並迅速轉換為精準流暢的雙向翻譯結果。"
                )

                TutorialStepRow(
                    stepNumber = 4,
                    icon = EnglishCoachIcons.Volume,
                    title = "聆聽發音與跟讀",
                    detail = "輕觸發音按鈕聆聽道地發音，您可以跟著再次說出句子，鞏固口語手感。"
                )

                TutorialStepRow(
                    stepNumber = 5,
                    icon = EnglishCoachIcons.Star,
                    title = "掌握今日免費額度",
                    detail = "免費使用者每日享有 10 句完整體驗額度，頂部進度卡隨時掌握剩餘句數（可透過自願廣告領取額外 +10 句，每日一次）。"
                )
            }

            // Practice Example Card
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.card,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Background),
                border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.5f))
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(EnglishCoachSpacing.md),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "🎯 立即跟讀示範句",
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 14.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple
                        )

                        Row(
                            modifier = Modifier
                                .clip(EnglishCoachShapes.pill)
                                .background(EnglishCoachColors.Purple)
                                .clickable(role = Role.Button, onClick = onPlaySampleAudio)
                                .padding(horizontal = 10.dp, vertical = 5.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Volume,
                                contentDescription = "播放發音",
                                tint = Color.White,
                                modifier = Modifier.size(14.dp)
                            )
                            Text(
                                text = "播放發音",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = Color.White
                            )
                        }
                    }

                    Text(
                        text = "“Could I have a glass of water?”",
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )

                    Text(
                        text = "中文意思：我可以要一杯水嗎？",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Medium
                        ),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }

            // Action Buttons
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleBlue)
                        .clickable(
                            role = Role.Button,
                            onClick = onStartPractice
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "開始練習 ➜",
                        style = EnglishCoachTypography.button,
                        color = Color.White
                    )
                }

                TextButton(
                    onClick = onDismissRequest,
                    modifier = Modifier.padding(bottom = EnglishCoachSpacing.sm)
                ) {
                    Text(
                        text = "跳過教學",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold
                        ),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun TutorialStepRow(
    stepNumber: Int,
    icon: ImageVector,
    title: String,
    detail: String
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Background),
        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.35f))
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            verticalAlignment = Alignment.Top,
            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
        ) {
            Box(
                modifier = Modifier
                    .size(36.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(18.dp)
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
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(4.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.15f))
                            .padding(horizontal = 6.dp, vertical = 2.dp)
                    ) {
                        Text(
                            text = "步驟 $stepNumber",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                    }

                    Text(
                        text = title,
                        style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                }

                Text(
                    text = detail,
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextSecondary,
                    lineHeight = 18.sp
                )
            }
        }
    }
}
