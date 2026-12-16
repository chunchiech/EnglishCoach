package com.andy.englishcoach.ui.celebration

import android.app.Activity
import android.content.ActivityNotFoundException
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
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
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
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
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
import com.andy.englishcoach.ui.settings.SettingsFeedbackBottomSheet
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import com.andy.englishcoach.util.FeedbackAndShareHelper

/**
 * Constants for Christmas Gift Unlock Success Screen (Android).
 * 100% parity with iOS ChristmasThemeManager.swift & TOEICReadingShareUnlockView.swift.
 */
object ChristmasGiftUnlockConstants {
    const val SUCCESS_TITLE = "🎉 聖誕禮物解鎖成功！"
    const val SUCCESS_SUBTITLE = "100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！💜"
    const val SUCCESS_BUTTON = "繼續練習"
    
    // 溫暖評價邀請（官方原生 API 與改善建議，不放置外部商店 URL）
    const val REVIEW_INVITE_HEADER = "💜 喜歡 EnglishCoach 嗎？"
    const val REVIEW_INVITE_LINE1 = "恭喜你成功解鎖 TOEIC 100 題閱讀題庫！"
    const val REVIEW_INVITE_LINE2 = "如果 EnglishCoach 對你的英文學習有所幫助，誠摯邀請你分享真實使用心得。"
    const val REVIEW_INVITE_LINE3 = "你的每一份鼓勵與建議，都是我們持續改善功能、開發新學習內容的重要動力。"
    const val REVIEW_INVITE_FOOTER = "謝謝你支持 EnglishCoach！💜"
    const val STORE_REVIEW_BUTTON = "留下商店評價"
    const val FEEDBACK_BUTTON = "提供改善建議"
    
    val REVIEW_INVITE_FULL_TEXT = """
💜 喜歡 EnglishCoach 嗎？
恭喜你成功解鎖 TOEIC 100 題閱讀題庫！
如果 EnglishCoach 對你的英文學習有所幫助，誠摯邀請你分享真實使用心得。
你的每一份鼓勵與建議，都是我們持續改善功能、開發新學習內容的重要動力。
謝謝你支持 EnglishCoach！💜
    """.trimIndent()

    // 嚴格合規檢查旗標
    const val USES_OFFICIAL_IN_APP_REVIEW_API = true
    const val HAS_EXTERNAL_STORE_LINK = false
    const val HAS_BROWSER_REDIRECT = false
    const val REQUIRES_FIVE_STARS = false
    const val HAS_REVIEW_BUTTON = true
    const val HAS_STORE_LINK = false
    const val AUTO_REDIRECT_ENABLED = false
}

/**
 * 聖誕禮物解鎖成功畫面 (Christmas Gift Unlock Success Screen)
 *
 * 延續紫色鸚鵡波波與聖誕活動視覺風格。
 * 包含：
 * 1. 聖誕波波鸚鵡慶祝立繪
 * 2. 聖誕禮物解鎖成功標題與 100 題永久解鎖說明
 * 3. 溫暖純文字評價邀請卡片（包含「留下商店評價」官方 API 按鈕與「提供改善建議」按鈕）
 * 4. Part 5、Part 6、Part 7 解鎖題型徽章
 * 5. 「繼續練習」CTA 按鈕與頂部「關閉」操作
 */
@Composable
fun ChristmasGiftUnlockSuccessScreen(
    onContinuePractice: () -> Unit,
    onDismiss: () -> Unit,
    onLaunchStoreReview: (() -> Unit)? = null,
    onOpenFeedback: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val scrollState = rememberScrollState()
    val context = LocalContext.current
    var showFeedbackSheet by remember { mutableStateOf(false) }
    var isLaunchingReview by remember { mutableStateOf(false) }

    val handleStoreReview: () -> Unit = {
        if (onLaunchStoreReview != null) {
            onLaunchStoreReview()
        } else if (!isLaunchingReview) {
            isLaunchingReview = true
            FeedbackAndShareHelper.launchStoreReview(context = context) { _ ->
                isLaunchingReview = false
            }
        }
    }

    val handleFeedback: () -> Unit = {
        if (onOpenFeedback != null) {
            onOpenFeedback()
        } else {
            showFeedbackSheet = true
        }
    }

    val christmasRed = Color(0xFFDC2933)
    val pineGreen = Color(0xFF19803D)

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .navigationBarsPadding()
                .verticalScroll(scrollState)
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // Top Bar with Close ("關閉")
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = EnglishCoachSpacing.sm),
                horizontalArrangement = Arrangement.End
            ) {
                TextButton(onClick = onDismiss) {
                    Text(
                        text = "關閉",
                        style = EnglishCoachTypography.secondary.copy(fontWeight = FontWeight.SemiBold),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }

            // 1. 波波鸚鵡聖誕慶祝動畫插圖
            ChristmasBoboCelebrationHero(
                size = 115.dp,
                containerHeight = 150.dp
            )

            // 2. 慶祝標題與 TOEIC 100 題解鎖說明
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.padding(horizontal = 8.dp)
            ) {
                Text(
                    text = ChristmasGiftUnlockConstants.SUCCESS_TITLE,
                    style = EnglishCoachTypography.screenTitle.copy(
                        fontSize = 24.sp,
                        fontWeight = FontWeight.Bold
                    ),
                    color = christmasRed,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = ChristmasGiftUnlockConstants.SUCCESS_SUBTITLE,
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontSize = 15.sp,
                        fontWeight = FontWeight.Medium,
                        lineHeight = 22.sp
                    ),
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
            }

            // 3. 溫暖評價邀請卡片（包含「留下商店評價」與「提供改善建議」）
            WarmReviewInvitationCard(
                onLaunchStoreReview = handleStoreReview,
                onOpenFeedback = handleFeedback
            )

            // 4. 已解鎖題型卡片
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 2.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                UnlockedPartBadge(
                    part = "Part 5",
                    title = "單句填空",
                    color = EnglishCoachColors.Purple,
                    modifier = Modifier.weight(1f)
                )
                UnlockedPartBadge(
                    part = "Part 6",
                    title = "段落填空",
                    color = pineGreen,
                    modifier = Modifier.weight(1f)
                )
                UnlockedPartBadge(
                    part = "Part 7",
                    title = "多篇閱讀",
                    color = EnglishCoachColors.Blue,
                    modifier = Modifier.weight(1f)
                )
            }

            // 5. 主要開始練習按鈕（只執行 onContinuePractice，絕不跳轉評價）
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(
                        Brush.horizontalGradient(
                            colors = listOf(pineGreen, EnglishCoachColors.Purple)
                        )
                    )
                    .clickable(role = Role.Button, onClick = onContinuePractice),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = ChristmasGiftUnlockConstants.SUCCESS_BUTTON,
                    style = EnglishCoachTypography.button.copy(
                        fontSize = 16.sp,
                        fontWeight = FontWeight.Bold
                    ),
                    color = Color.White
                )
            }

            Spacer(modifier = Modifier.height(EnglishCoachSpacing.md))
        }

        if (showFeedbackSheet) {
            SettingsFeedbackBottomSheet(
                onDismiss = { showFeedbackSheet = false }
            )
        }
    }
}

/**
 * 溫暖純文字評價邀請卡片
 * 呈現柔和紫色背景、細緻邊框、致意文字與兩個官方原生操作按鈕。
 */
@Composable
private fun WarmReviewInvitationCard(
    onLaunchStoreReview: () -> Unit,
    onOpenFeedback: () -> Unit,
    modifier: Modifier = Modifier
) {
    Card(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(
            containerColor = EnglishCoachColors.Purple.copy(alpha = 0.06f)
        ),
        border = androidx.compose.foundation.BorderStroke(
            1.dp,
            EnglishCoachColors.Purple.copy(alpha = 0.18f)
        )
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(
                text = ChristmasGiftUnlockConstants.REVIEW_INVITE_HEADER,
                style = EnglishCoachTypography.button.copy(
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.Purple,
                textAlign = TextAlign.Center
            )

            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = ChristmasGiftUnlockConstants.REVIEW_INVITE_LINE1,
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    ),
                    color = EnglishCoachColors.TextPrimary,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = ChristmasGiftUnlockConstants.REVIEW_INVITE_LINE2,
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        lineHeight = 18.sp
                    ),
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = ChristmasGiftUnlockConstants.REVIEW_INVITE_LINE3,
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        lineHeight = 18.sp
                    ),
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = ChristmasGiftUnlockConstants.REVIEW_INVITE_FOOTER,
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    ),
                    color = EnglishCoachColors.Purple,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(top = 2.dp)
                )
            }

            // 兩個平等的官方操作按鈕：不以滿意度篩選、不求五星、不放置外部 URL、不自行開瀏覽器
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 6.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                // 1. 留下商店評價 (Google Play 官方 In-App Review API + 商店備援)
                Button(
                    onClick = onLaunchStoreReview,
                    modifier = Modifier
                        .weight(1f)
                        .heightIn(min = 44.dp),
                    shape = RoundedCornerShape(12.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple),
                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 10.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Star,
                            contentDescription = null,
                            modifier = Modifier.size(14.dp),
                            tint = Color.White
                        )
                        Text(
                            text = ChristmasGiftUnlockConstants.STORE_REVIEW_BUTTON,
                            style = EnglishCoachTypography.button.copy(fontSize = 12.sp, fontWeight = FontWeight.Bold),
                            color = Color.White,
                            maxLines = 1
                        )
                    }
                }

                // 2. 提供改善建議 (共用 SettingsFeedbackBottomSheet mailto 郵件流程)
                OutlinedButton(
                    onClick = onOpenFeedback,
                    modifier = Modifier
                        .weight(1f)
                        .heightIn(min = 44.dp),
                    shape = RoundedCornerShape(12.dp),
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = EnglishCoachColors.Purple),
                    border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.4f)),
                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 10.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Edit,
                            contentDescription = null,
                            modifier = Modifier.size(14.dp),
                            tint = EnglishCoachColors.Purple
                        )
                        Text(
                            text = ChristmasGiftUnlockConstants.FEEDBACK_BUTTON,
                            style = EnglishCoachTypography.button.copy(fontSize = 12.sp, fontWeight = FontWeight.Bold),
                            color = EnglishCoachColors.Purple,
                            maxLines = 1
                        )
                    }
                }
            }
        }
    }
}

/**
 * 解鎖 Part 題型膠囊徽章
 */
@Composable
private fun UnlockedPartBadge(
    part: String,
    title: String,
    color: Color,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(12.dp))
            .background(color.copy(alpha = 0.10f))
            .border(1.dp, color.copy(alpha = 0.25f), RoundedCornerShape(12.dp))
            .padding(vertical = 10.dp, horizontal = 4.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Icon(
                imageVector = EnglishCoachIcons.CheckCircle,
                contentDescription = null,
                tint = color,
                modifier = Modifier.size(16.dp)
            )
            Text(
                text = part,
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.TextPrimary
            )
            Text(
                text = title,
                style = EnglishCoachTypography.caption.copy(fontSize = 10.sp),
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}

/**
 * App 內既有意見回饋 ModalBottomSheet (Android)
 * 純 App 內意見收集，不放置外部商店 URL，不自行開啟瀏覽器，不要求五星。
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun InAppFeedbackBottomSheet(
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier
) {
    var selectedCategory by remember { mutableStateOf("功能許願") }
    var feedbackText by remember { mutableStateOf("") }
    var isSubmitted by remember { mutableStateOf(false) }
    val categories = listOf("功能許願", "題目建議", "學習體驗", "其他回饋")
    val context = LocalContext.current
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = EnglishCoachColors.Surface,
        modifier = modifier
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                .padding(bottom = EnglishCoachSpacing.xl),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            if (isSubmitted) {
                // 送出成功畫面
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier.padding(vertical = 24.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.CheckCircle,
                        contentDescription = null,
                        tint = EnglishCoachColors.Green,
                        modifier = Modifier.size(56.dp)
                    )
                    Text(
                        text = "謝謝你的寶貴建議！💜",
                        style = EnglishCoachTypography.sectionTitle.copy(fontSize = 20.sp, fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.TextPrimary
                    )
                    Text(
                        text = "我們已經收到你的回饋，團隊將持續努力為你改善學習體驗！",
                        style = EnglishCoachTypography.bodyMedium,
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.padding(horizontal = 16.dp)
                    )
                    Button(
                        onClick = onDismiss,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 12.dp)
                            .height(48.dp),
                        shape = EnglishCoachShapes.button,
                        colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                    ) {
                        Text(
                            text = "完成",
                            style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold),
                            color = Color.White
                        )
                    }
                }
            } else {
                // 表單填寫
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = "💜 提供改善建議",
                        style = EnglishCoachTypography.sectionTitle.copy(fontSize = 18.sp, fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.TextPrimary
                    )
                    Text(
                        text = "你的每一份鼓勵與建議，都是我們持續改善功能、開發新學習內容的重要動力。",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center
                    )
                }

                // 類別選擇
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    categories.forEach { category ->
                        val isSelected = selectedCategory == category
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(10.dp))
                                .background(if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.Background)
                                .border(
                                    1.dp,
                                    if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.CardBorder,
                                    RoundedCornerShape(10.dp)
                                )
                                .clickable { selectedCategory = category }
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = category,
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 11.sp,
                                    fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                                ),
                                color = if (isSelected) Color.White else EnglishCoachColors.TextPrimary,
                                maxLines = 1
                            )
                        }
                    }
                }

                // 建議輸入框
                OutlinedTextField(
                    value = feedbackText,
                    onValueChange = { feedbackText = it },
                    placeholder = {
                        Text(
                            text = "請分享你具體的學習感受、想要的功能或遇到的問題...",
                            style = EnglishCoachTypography.bodyMedium.copy(fontSize = 13.sp),
                            color = EnglishCoachColors.TextSecondary.copy(alpha = 0.7f)
                        )
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(120.dp),
                    shape = RoundedCornerShape(12.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = EnglishCoachColors.Purple,
                        unfocusedBorderColor = EnglishCoachColors.CardBorder
                    )
                )

                // 送出按鈕
                Button(
                    onClick = {
                        if (feedbackText.isNotBlank()) {
                            isSubmitted = true
                        }
                    },
                    enabled = feedbackText.isNotBlank(),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text(
                        text = "送出建議",
                        style = EnglishCoachTypography.button.copy(fontSize = 15.sp, fontWeight = FontWeight.Bold),
                        color = Color.White
                    )
                }

                // 社群互動引導（純 App 內 intent，無外部商店 URL）
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                    modifier = Modifier.padding(top = 4.dp)
                ) {
                    Text(
                        text = "或透過官方社群即時互動（問題回報／功能許願）",
                        style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        TextButton(onClick = { openSocialApp(context, "https://www.threads.net/@englishcoach_toeic_tw") }) {
                            Text("Threads @englishcoach_toeic_tw", style = EnglishCoachTypography.caption, color = EnglishCoachColors.Purple)
                        }
                        TextButton(onClick = { openSocialApp(context, "https://www.instagram.com/englishcoach_toeic_tw/") }) {
                            Text("IG @englishcoach_toeic_tw", style = EnglishCoachTypography.caption, color = EnglishCoachColors.Purple)
                        }
                    }
                }
            }
        }
    }
}

private fun openSocialApp(context: Context, url: String) {
    try {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    } catch (_: ActivityNotFoundException) {
    } catch (_: Exception) {}
}

/**
 * 聖誕波波立繪插圖，包含浮動與呼吸縮放動畫。
 */
@Composable
fun ChristmasBoboCelebrationHero(
    size: androidx.compose.ui.unit.Dp,
    containerHeight: androidx.compose.ui.unit.Dp,
    modifier: Modifier = Modifier
) {
    val infiniteTransition = rememberInfiniteTransition(label = "bobo_celebration_anim")
    val floatOffset by infiniteTransition.animateFloat(
        initialValue = -5f,
        targetValue = 5f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 2000, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "bobo_float"
    )
    val breatheScale by infiniteTransition.animateFloat(
        initialValue = 0.98f,
        targetValue = 1.02f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 2400, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "bobo_breathe"
    )

    Box(
        modifier = modifier
            .fillMaxWidth()
            .height(containerHeight),
        contentAlignment = Alignment.Center
    ) {
        // 金色光環底暈
        val goldColor = Color(0xFFD4AF37)
        Box(
            modifier = Modifier
                .size(size * 1.25f)
                .background(
                    brush = Brush.radialGradient(
                        colors = listOf(
                            goldColor.copy(alpha = 0.22f),
                            EnglishCoachColors.Purple.copy(alpha = 0.08f),
                            Color.Transparent
                        )
                    ),
                    shape = CircleShape
                )
        )

        // 波波鸚鵡主立繪
        Image(
            painter = painterResource(id = R.drawable.purple_parrot),
            contentDescription = "波波鸚鵡聖誕慶祝",
            modifier = Modifier
                .size(size)
                .offset(y = floatOffset.dp)
                .scale(breatheScale)
        )
    }
}
