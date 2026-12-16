package com.andy.englishcoach.ui.learning

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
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
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.ContextualSpeakingUiState
import com.andy.englishcoach.speaking.SpeakingComparisonResult
import com.andy.englishcoach.speaking.SpeakingPracticePhase
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Contextual Speaking Practice surface integrated inside DailyLearningScreen.
 * Reuses the current TOEIC vocabulary word, shared TtsManager, and dedicated SpeechRecognizer.
 */
@Composable
fun ContextualSpeakingPracticeContent(
    word: Word,
    speakingState: ContextualSpeakingUiState,
    cardIndex: Int,
    totalWords: Int,
    isLastCard: Boolean,
    onSpeakWord: () -> Unit,
    onSpeakSentence: (String) -> Unit,
    onStartRecordingClick: () -> Unit,
    onStopRecordingClick: () -> Unit,
    onRetryPractice: () -> Unit,
    onNextWord: () -> Unit,
    onBackToCard: () -> Unit,
    onOpenAppSettings: (() -> Unit)? = null,
    onToggleDirection: (() -> Unit)? = null,
    onToggleTranslation: (() -> Unit)? = null,
    onToggleSm2Details: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val scrollState = rememberScrollState()
    val targetSentence = speakingState.targetSentence.ifBlank {
        word.example.trim().ifBlank { word.word }
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(scrollState)
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.sm, bottom = EnglishCoachSpacing.xxxl),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
    ) {
        // Progress row
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                val dirLabel = if (speakingState.direction == com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE) {
                    "情境口說・英 ➔ 中 (en-US)"
                } else {
                    "情境口說・中 ➔ 英 (zh-TW)"
                }
                Box(
                    modifier = Modifier
                        .clip(EnglishCoachShapes.pill)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                        .let { m -> if (onToggleDirection != null) m.clickable { onToggleDirection() } else m }
                        .padding(horizontal = EnglishCoachSpacing.md, vertical = EnglishCoachSpacing.xxs)
                ) {
                    Text(
                        text = if (onToggleDirection != null) "$dirLabel ⇄" else dirLabel,
                        style = EnglishCoachTypography.caption.copy(
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }
            Text(
                text = "單字 ${cardIndex + 1} / $totalWords",
                style = EnglishCoachTypography.caption.copy(
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.TextSecondary
                )
            )
        }

        // 1. Contextual Word Card
        ContextualWordCard(
            word = word,
            targetSentence = targetSentence,
            onSpeakWord = onSpeakWord,
            onSpeakSentence = { onSpeakSentence(targetSentence) }
        )

        // 1.5 Quick Actions: 翻譯這句 & 複習這個單字 (iOS WordContextPracticeSheet parity)
        if (onToggleTranslation != null || onToggleSm2Details != null) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                if (onToggleTranslation != null) {
                    OutlinedButton(
                        onClick = onToggleTranslation,
                        modifier = Modifier.weight(1f),
                        shape = EnglishCoachShapes.button
                    ) {
                        Text(if (speakingState.showTranslationReveal) "隱藏翻譯" else "翻譯這句")
                    }
                }
                if (onToggleSm2Details != null) {
                    OutlinedButton(
                        onClick = onToggleSm2Details,
                        modifier = Modifier.weight(1f),
                        shape = EnglishCoachShapes.button
                    ) {
                        Text(if (speakingState.showSm2Details) "收合記憶狀態" else "複習這個單字")
                    }
                }
            }
        }

        if (speakingState.showTranslationReveal) {
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Purple.copy(alpha = 0.08f))
            ) {
                Column(
                    modifier = Modifier.padding(12.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "情境翻譯對照",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.Purple
                    )
                    Text(
                        text = if (speakingState.direction == com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE) {
                            word.exampleTranslation.ifBlank { word.translation }
                        } else {
                            word.example.ifBlank { word.word }
                        },
                        style = EnglishCoachTypography.body
                    )
                }
            }
        }

        if (speakingState.showSm2Details) {
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.secondaryCard,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
            ) {
                Column(
                    modifier = Modifier.padding(12.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "SM-2 智慧記憶追蹤",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.Purple
                    )
                    Text(
                        text = "難度係數 EF：${String.format("%.2f", speakingState.sm2EasinessFactor)}｜複習間隔：${speakingState.sm2IntervalDays} 天｜連續正確：${speakingState.sm2RepetitionCount} 次",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }

        // 2. Recording & Recognition Control Card
        SpeakingRecorderCard(
            speakingState = speakingState,
            onStartRecordingClick = onStartRecordingClick,
            onStopRecordingClick = onStopRecordingClick,
            onOpenAppSettings = onOpenAppSettings
        )

        // 3. Speaking Feedback Card (only when evaluated)
        speakingState.comparisonResult?.let { comparison ->
            SpeakingFeedbackCard(comparison = comparison)
        }

        // 4. Bottom Action Bar
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            OutlinedButton(
                onClick = onRetryPractice,
                modifier = Modifier
                    .weight(1f)
                    .height(52.dp),
                shape = EnglishCoachShapes.button,
                border = BorderStroke(1.2.dp, EnglishCoachColors.Purple)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Replay,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(18.dp)
                    )
                    Text(
                        text = "再次練習",
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 14.sp,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }

            Box(
                modifier = Modifier
                    .weight(1.25f)
                    .height(52.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(EnglishCoachGradients.purpleBlue)
                    .clickable(role = Role.Button, onClick = onNextWord),
                contentAlignment = Alignment.Center
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = if (isLastCard) "完成學習" else "下一個單字",
                        style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                        color = Color.White
                    )
                    Icon(
                        imageVector = if (isLastCard) EnglishCoachIcons.Check else EnglishCoachIcons.ArrowForward,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(16.dp)
                    )
                }
            }
        }

        // Subtle secondary return button
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .clip(EnglishCoachShapes.button)
                .clickable(role = Role.Button, onClick = onBackToCard)
                .padding(vertical = 8.dp),
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = "返回單字卡",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 13.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.TextSecondary
                )
            )
        }
    }
}

@Composable
private fun ContextualWordCard(
    word: Word,
    targetSentence: String,
    onSpeakWord: () -> Unit,
    onSpeakSentence: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .border(1.dp, EnglishCoachGradients.cardBorder, EnglishCoachShapes.card)
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // Word + Part of speech + Word pronunciation button
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text(
                            text = word.word,
                            style = EnglishCoachTypography.screenTitle.copy(
                                fontSize = 24.sp,
                                fontWeight = FontWeight.Bold
                            ),
                            color = EnglishCoachColors.TextPrimary
                        )
                        if (word.partOfSpeech.isNotBlank()) {
                            Box(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(6.dp))
                                    .background(EnglishCoachColors.Border.copy(alpha = 0.45f))
                                    .padding(horizontal = 8.dp, vertical = 2.dp)
                            ) {
                                Text(
                                    text = word.partOfSpeech,
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.SemiBold,
                                        color = EnglishCoachColors.TextSecondary
                                    )
                                )
                            }
                        }
                    }

                    if (word.phonetic.isNotBlank()) {
                        Text(
                            text = word.phonetic,
                            style = EnglishCoachTypography.ipa.copy(fontSize = 13.sp),
                            color = EnglishCoachColors.Purple
                        )
                    }

                    Text(
                        text = word.translation,
                        style = EnglishCoachTypography.bodyMedium.copy(
                            fontSize = 16.sp,
                            fontWeight = FontWeight.SemiBold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                }

                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .clickable(
                            role = Role.Button,
                            onClickLabel = "朗讀單字",
                            onClick = onSpeakWord
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Volume,
                        contentDescription = "朗讀單字",
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(22.dp)
                    )
                }
            }

            HorizontalDivider(color = EnglishCoachColors.Border.copy(alpha = 0.6f))

            // Target Contextual Example Sentence
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.06f))
                    .padding(12.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = "目標英文例句",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                    Row(
                        modifier = Modifier
                            .clip(EnglishCoachShapes.pill)
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.14f))
                            .clickable(
                                role = Role.Button,
                                onClickLabel = "朗讀例句",
                                onClick = onSpeakSentence
                            )
                            .padding(horizontal = 10.dp, vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Volume,
                            contentDescription = "朗讀例句",
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(14.dp)
                        )
                        Text(
                            text = "朗讀例句",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }

                Text(
                    text = targetSentence,
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontSize = 16.sp,
                        fontWeight = FontWeight.SemiBold,
                        lineHeight = 23.sp
                    ),
                    color = EnglishCoachColors.TextPrimary
                )

                if (word.exampleTranslation.isNotBlank()) {
                    Text(
                        text = word.exampleTranslation,
                        style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun SpeakingRecorderCard(
    speakingState: ContextualSpeakingUiState,
    onStartRecordingClick: () -> Unit,
    onStopRecordingClick: () -> Unit,
    onOpenAppSettings: (() -> Unit)? = null
) {
    val isRecording = speakingState.isRecording
    val pulseScale = if (isRecording) {
        val transition = rememberInfiniteTransition(label = "micPulse")
        val animated by transition.animateFloat(
            initialValue = 1.0f,
            targetValue = 1.14f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 650, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "micPulseScale"
        )
        animated
    } else {
        1.0f
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // Animated Mic Button
            Box(
                modifier = Modifier
                    .size(84.dp),
                contentAlignment = Alignment.Center
            ) {
                if (isRecording) {
                    Box(
                        modifier = Modifier
                            .size(84.dp)
                            .scale(pulseScale)
                            .clip(CircleShape)
                            .background(EnglishCoachColors.Orange.copy(alpha = 0.22f))
                    )
                }
                Box(
                    modifier = Modifier
                        .size(68.dp)
                        .clip(CircleShape)
                        .background(
                            if (isRecording) EnglishCoachGradients.purpleOrange
                            else EnglishCoachGradients.purpleBlue
                        )
                        .clickable(
                            role = Role.Button,
                            onClickLabel = if (isRecording) "停止錄音" else "開始口說"
                        ) {
                            if (isRecording) onStopRecordingClick() else onStartRecordingClick()
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Mic,
                        contentDescription = if (isRecording) "停止錄音" else "開始口說",
                        tint = Color.White,
                        modifier = Modifier.size(30.dp)
                    )
                }
            }

            // Primary Recording Action Button
            Button(
                onClick = { if (isRecording) onStopRecordingClick() else onStartRecordingClick() },
                shape = EnglishCoachShapes.pill,
                colors = ButtonDefaults.buttonColors(
                    containerColor = if (isRecording) EnglishCoachColors.Orange else EnglishCoachColors.Purple
                )
            ) {
                Text(
                    text = if (isRecording) "停止錄音並比對" else "開始口說",
                    style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                    color = Color.White
                )
            }

            // Live 5-bar RMS audio level visualizer while recording (iOS WordCardView parity)
            if (isRecording) {
                val level = speakingState.soundLevel.coerceIn(0f, 1f)
                val barMultipliers = listOf(0.55f, 0.85f, 1.0f, 0.85f, 0.55f)
                Row(
                    modifier = Modifier.height(26.dp),
                    horizontalArrangement = Arrangement.spacedBy(5.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    barMultipliers.forEach { mult ->
                        val barHeight = (6f + (18f * level * mult)).dp
                        Box(
                            modifier = Modifier
                                .width(5.dp)
                                .height(barHeight)
                                .clip(RoundedCornerShape(3.dp))
                                .background(EnglishCoachColors.Orange)
                        )
                    }
                }
            }

            // Status Message
            val statusLabel = when (speakingState.phase) {
                SpeakingPracticePhase.LISTENING -> "正在錄音辨識中… 請清晰朗讀上方英文例句"
                SpeakingPracticePhase.EVALUATED -> "已完成語音辨識與文字比對"
                SpeakingPracticePhase.PERMISSION_DENIED -> "需要麥克風權限才能進行口說練習"
                SpeakingPracticePhase.ERROR -> "語音辨識未完成，請確認裝置狀態後重試"
                SpeakingPracticePhase.IDLE -> "點擊「開始口說」朗讀上方英文例句（en-US）"
            }
            Text(
                text = statusLabel,
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 13.sp,
                    fontWeight = if (isRecording) FontWeight.Bold else FontWeight.Medium,
                    color = if (isRecording) EnglishCoachColors.Orange else EnglishCoachColors.TextSecondary
                ),
                textAlign = TextAlign.Center
            )

            // Live partial transcript while recording
            if (isRecording && speakingState.partialTranscript.isNotBlank()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "即時辨識文字",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                    Text(
                        text = speakingState.partialTranscript,
                        style = EnglishCoachTypography.bodyMedium.copy(fontSize = 14.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }

            // Permission Denied / Error Notice (never crashes, never fakes results)
            val errMsg = speakingState.errorMessage
            if (!errMsg.isNullOrBlank()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Orange.copy(alpha = 0.1f))
                        .border(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.35f), RoundedCornerShape(10.dp))
                        .padding(12.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.WarningAmber,
                            contentDescription = null,
                            tint = EnglishCoachColors.Orange,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = if (speakingState.isPermissionDenied) "麥克風權限未開啟" else "語音辨識提醒",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Orange
                            )
                        )
                    }
                    Text(
                        text = errMsg,
                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                    if (speakingState.isPermissionDenied && onOpenAppSettings != null) {
                        OutlinedButton(
                            onClick = onOpenAppSettings,
                            shape = EnglishCoachShapes.pill,
                            border = BorderStroke(1.dp, EnglishCoachColors.Orange)
                        ) {
                            Text(
                                text = "前往系統設定開啟權限",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = EnglishCoachColors.Orange
                                )
                            )
                        }
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun SpeakingFeedbackCard(
    comparison: SpeakingComparisonResult
) {
    val accentColor = when {
        comparison.similarityPercentage >= 80 -> EnglishCoachColors.Green
        comparison.similarityPercentage >= 50 -> EnglishCoachColors.Purple
        else -> EnglishCoachColors.Orange
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(1.2.dp, accentColor.copy(alpha = 0.35f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // Header + Similarity Percentage Pill
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(
                        text = "口說練習回饋",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                    Text(
                        text = "符合單字：${comparison.matchedWordCount} / ${comparison.totalTargetWords}",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            color = EnglishCoachColors.TextSecondary
                        )
                    )
                }

                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(accentColor.copy(alpha = 0.14f))
                        .padding(horizontal = 12.dp, vertical = 6.dp)
                ) {
                    Text(
                        text = "文字相似度 ${comparison.similarityPercentage}%",
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 15.sp,
                            fontWeight = FontWeight.Bold,
                            color = accentColor
                        )
                    )
                }
            }

            // 1. Recognized Speech-to-Text Result
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(10.dp))
                    .background(EnglishCoachColors.Background)
                    .padding(12.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = "語音辨識結果",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                )
                Text(
                    text = comparison.recognizedText.ifBlank { "（未辨識到語音文字）" },
                    style = EnglishCoachTypography.bodyMedium.copy(fontSize = 14.sp),
                    color = EnglishCoachColors.TextPrimary
                )
            }

            // 2. Missed Words to Reinforce
            if (comparison.missedWords.isNotEmpty()) {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        text = "需要加強的單字",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Orange
                        )
                    )
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        verticalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        comparison.missedWords.forEach { word ->
                            Box(
                                modifier = Modifier
                                    .clip(EnglishCoachShapes.pill)
                                    .background(EnglishCoachColors.Orange.copy(alpha = 0.12f))
                                    .border(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.35f), EnglishCoachShapes.pill)
                                    .padding(horizontal = 10.dp, vertical = 4.dp)
                            ) {
                                Text(
                                    text = word,
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = EnglishCoachColors.Orange
                                    )
                                )
                            }
                        }
                    }
                }
            }

            // 3. Extra Words (if any)
            if (comparison.extraWords.isNotEmpty()) {
                Text(
                    text = "多辨識出的字詞：${comparison.extraWords.joinToString("、")}",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        color = EnglishCoachColors.TextSecondary
                    )
                )
            }

            // 4. Practice Tip
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(10.dp))
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                    .padding(10.dp)
            ) {
                Text(
                    text = "💡 ${comparison.feedbackHint}",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        color = EnglishCoachColors.TextPrimary
                    )
                )
            }

            // 5. Honest Disclaimer: Text similarity != acoustic/phoneme pronunciation scoring
            Text(
                text = "說明：此百分比係依語音辨識文字（Speech-to-Text）與目標例句之文字相似度計算，僅供練習參考，並非專業音素或口音發音評分。",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 11.sp,
                    color = EnglishCoachColors.TextSecondary
                )
            )
        }
    }
}
