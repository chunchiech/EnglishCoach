package com.andy.englishcoach.ui.settings

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.widget.Toast
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import com.andy.englishcoach.util.FeedbackAndShareHelper

enum class FeedbackComposerStage {
    COMPOSING,
    AWAITING_CONFIRMATION,
    CONFIRMED_SENT
}

/**
 * Shared real email-backed user feedback sheet for SettingsScreen & ChristmasGiftUnlockSuccessScreen.
 *
 * Truthful send-confirmation flow (M22):
 * 1. Opens external mail app via ACTION_SENDTO (mailto:chunchiech@gmail.com).
 * 2. Upon returning, asks user to explicitly confirm ("我已寄出" / "尚未寄出") because Android
 *    cannot verify external mail app send completion.
 * 3. Displays iOS-parity "郵件已送出" completion state ONLY after explicit user confirmation.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsFeedbackBottomSheet(
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier
) {
    val categories = listOf("功能許願", "題目建議", "學習體驗", "其他回饋")
    var selectedCategory by remember { mutableStateOf(categories.first()) }
    var feedbackText by remember { mutableStateOf("") }
    var stage by remember { mutableStateOf(FeedbackComposerStage.COMPOSING) }
    var errorNotice by remember { mutableStateOf<String?>(null) }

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
                .verticalScroll(rememberScrollState())
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                .padding(bottom = EnglishCoachSpacing.xxl),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            when (stage) {
                FeedbackComposerStage.COMPOSING -> {
                    Text(
                        text = "提供改善建議",
                        style = EnglishCoachTypography.sectionTitle.copy(
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )

                    Text(
                        text = "請選擇回饋分類並輸入您的建議，點擊送出後將開啟您的電子郵件 App 由您確認並寄出。",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center
                    )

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
                                        width = 1.dp,
                                        color = if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.CardBorder,
                                        shape = RoundedCornerShape(10.dp)
                                    )
                                    .clickable {
                                        selectedCategory = category
                                        errorNotice = null
                                    }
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

                    OutlinedTextField(
                        value = feedbackText,
                        onValueChange = {
                            feedbackText = it
                            errorNotice = null
                        },
                        placeholder = {
                            Text(
                                text = "請輸入具體的建議、希望新增的功能或遇到的問題...",
                                style = EnglishCoachTypography.bodyMedium.copy(fontSize = 13.sp),
                                color = EnglishCoachColors.TextSecondary.copy(alpha = 0.7f)
                            )
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(min = 120.dp, max = 200.dp),
                        shape = EnglishCoachShapes.card,
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedBorderColor = EnglishCoachColors.Purple,
                            unfocusedBorderColor = EnglishCoachColors.CardBorder,
                            cursorColor = EnglishCoachColors.Purple
                        )
                    )

                    errorNotice?.let { message ->
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(10.dp))
                                .background(EnglishCoachColors.Orange.copy(alpha = 0.12f))
                                .padding(12.dp)
                        ) {
                            Text(
                                text = message,
                                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                                color = EnglishCoachColors.Orange
                            )
                        }
                    }

                    Button(
                        onClick = {
                            val intent = FeedbackAndShareHelper.buildFeedbackEmailIntent(
                                category = selectedCategory,
                                feedbackText = feedbackText
                            )
                            val opened = FeedbackAndShareHelper.launchIntentSafely(context, intent)
                            if (opened) {
                                errorNotice = null
                                stage = FeedbackComposerStage.AWAITING_CONFIRMATION
                            } else {
                                errorNotice = "目前裝置找不到可處理郵件的應用程式，請手動寄信至 ${FeedbackAndShareHelper.FEEDBACK_RECIPIENT}。"
                            }
                        },
                        enabled = feedbackText.isNotBlank(),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp),
                        shape = EnglishCoachShapes.button,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = EnglishCoachColors.Purple,
                            contentColor = Color.White,
                            disabledContainerColor = EnglishCoachColors.Purple.copy(alpha = 0.35f),
                            disabledContentColor = Color.White.copy(alpha = 0.7f)
                        )
                    ) {
                        Text(
                            text = "送出改善建議",
                            style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold)
                        )
                    }

                    if (errorNotice != null) {
                        OutlinedButton(
                            onClick = {
                                val body = FeedbackAndShareHelper.buildFeedbackEmailBody(
                                    category = selectedCategory,
                                    feedbackText = feedbackText
                                )
                                val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                                clipboard?.setPrimaryClip(ClipData.newPlainText("EnglishCoachFeedback", body))
                                Toast.makeText(context, "已複製回饋內容與收件信箱", Toast.LENGTH_SHORT).show()
                            },
                            modifier = Modifier.fillMaxWidth(),
                            shape = EnglishCoachShapes.button,
                            border = BorderStroke(1.dp, EnglishCoachColors.Purple)
                        ) {
                            Text("複製回饋內容", color = EnglishCoachColors.Purple, fontWeight = FontWeight.Bold)
                        }
                    }
                }

                FeedbackComposerStage.AWAITING_CONFIRMATION -> {
                    Icon(
                        imageVector = EnglishCoachIcons.Edit,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(44.dp)
                    )
                    Text(
                        text = "請確認郵件是否已寄出",
                        style = EnglishCoachTypography.sectionTitle.copy(
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary,
                        textAlign = TextAlign.Center
                    )
                    Text(
                        text = "已為您開啟外部郵件 App（收件人：${FeedbackAndShareHelper.FEEDBACK_RECIPIENT}）。由於系統無法自動偵測寄送結果，請確認您是否已完成寄出。",
                        style = EnglishCoachTypography.bodyMedium.copy(fontSize = 13.sp),
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center
                    )
                    Button(
                        onClick = { stage = FeedbackComposerStage.CONFIRMED_SENT },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp),
                        shape = EnglishCoachShapes.button,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = EnglishCoachColors.Purple,
                            contentColor = Color.White
                        )
                    ) {
                        Text(
                            text = "我已寄出",
                            style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold)
                        )
                    }
                    OutlinedButton(
                        onClick = { stage = FeedbackComposerStage.COMPOSING },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp),
                        shape = EnglishCoachShapes.button,
                        border = BorderStroke(1.dp, EnglishCoachColors.CardBorder)
                    ) {
                        Text(
                            text = "尚未寄出",
                            style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.SemiBold),
                            color = EnglishCoachColors.TextPrimary
                        )
                    }
                }

                FeedbackComposerStage.CONFIRMED_SENT -> {
                    Icon(
                        imageVector = EnglishCoachIcons.CheckCircle,
                        contentDescription = null,
                        tint = EnglishCoachColors.Green,
                        modifier = Modifier.size(56.dp)
                    )
                    Text(
                        text = "郵件已送出",
                        style = EnglishCoachTypography.sectionTitle.copy(
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary,
                        textAlign = TextAlign.Center
                    )
                    Text(
                        text = "感謝你主動寄送意見給我們！團隊收到郵件後會仔細閱讀每一則建議。",
                        style = EnglishCoachTypography.bodyMedium.copy(fontSize = 14.sp),
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center
                    )
                    Button(
                        onClick = onDismiss,
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp),
                        shape = EnglishCoachShapes.button,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = EnglishCoachColors.Purple,
                            contentColor = Color.White
                        )
                    ) {
                        Text(
                            text = "完成",
                            style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold)
                        )
                    }
                }
            }
        }
    }
}
