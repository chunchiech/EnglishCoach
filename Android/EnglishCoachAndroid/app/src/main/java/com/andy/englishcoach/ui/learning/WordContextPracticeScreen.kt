package com.andy.englishcoach.ui.learning

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.widget.Toast
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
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
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.WordExampleContextUiState
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import java.util.Locale

/**
 * iOS-parity Word Example & Contextual Translation screen ("單字例句・情境翻譯").
 * Mirrors `WordContextPracticeSheet` in `EnglishCoach/Views/WordCardView.swift` while
 * connecting to Android's TtsManager, TranslationService, Contextual Speaking, and SM-2 Review.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun WordContextPracticeScreen(
    word: Word,
    state: WordExampleContextUiState,
    currentlySpeakingText: String?,
    onDone: () -> Unit,
    onSpeakWord: () -> Unit,
    onToggleDirection: () -> Unit,
    onListenExample: () -> Unit,
    onStartSpeakingPractice: () -> Unit,
    onTranslateSentence: () -> Unit,
    onToggleReviewWord: () -> Unit,
    onNavigateToReview: (() -> Unit)? = null,
    onClearSpeakingError: (() -> Unit)? = null,
    onCancelTranslation: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val isEnglishToChinese = state.direction == TranslationDirection.ENGLISH_TO_CHINESE
    val activeEnglishSentence = word.example.trim().ifBlank { word.word.trim() }
    val activeChineseTranslation = word.exampleTranslation.trim().ifBlank { word.translation.trim() }
    val activeListenSentence = if (isEnglishToChinese) activeEnglishSentence else activeChineseTranslation
    val isExampleSpeaking = !currentlySpeakingText.isNullOrBlank() &&
        currentlySpeakingText == activeListenSentence

    BackHandler(onBack = onDone)

    Scaffold(
        modifier = modifier.fillMaxSize(),
        topBar = {
            CenterAlignedTopAppBar(
                title = {
                    Text(
                        text = "單字例句・情境翻譯",
                        style = EnglishCoachTypography.screenTitle.copy(
                            fontSize = 17.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                actions = {
                    TextButton(
                        onClick = onDone,
                        modifier = Modifier.testTag("word_example_done_button")
                    ) {
                        Text(
                            text = "完成",
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
                    containerColor = EnglishCoachColors.Background
                )
            )
        },
        containerColor = EnglishCoachColors.Background
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp, vertical = 16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            WordHeaderCard(
                word = word,
                isWordSpeaking = !currentlySpeakingText.isNullOrBlank() &&
                    currentlySpeakingText == word.word,
                onSpeakWord = onSpeakWord
            )

            ExampleSentenceCard(
                isEnglishToChinese = isEnglishToChinese,
                englishSentence = activeEnglishSentence,
                chineseTranslation = activeChineseTranslation,
                onToggleDirection = onToggleDirection
            )

            ActionButtonsGrid(
                isExampleSpeaking = isExampleSpeaking,
                isTranslating = state.isTranslating,
                isRecording = state.isRecording,
                hasSpokenResult = state.spokenText.isNotBlank(),
                onListenExample = onListenExample,
                onStartSpeakingPractice = onStartSpeakingPractice,
                onTranslateSentence = onTranslateSentence,
                onToggleReviewWord = onToggleReviewWord
            )

            if (state.isTranslating) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        modifier = Modifier.weight(1f)
                    ) {
                        CircularProgressIndicator(
                            modifier = Modifier.size(16.dp),
                            strokeWidth = 2.dp,
                            color = EnglishCoachColors.Purple
                        )
                        Text(
                            text = state.translationStatusMessage ?: "正在翻譯中...",
                            fontSize = 13.sp,
                            color = EnglishCoachColors.Purple
                        )
                    }
                    if (onCancelTranslation != null) {
                        TextButton(onClick = onCancelTranslation) {
                            Text(
                                text = "取消",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                }
            }

            if (state.isRecording) {
                LiveRecordingCard(
                    transcript = state.liveTranscript
                )
            }

            state.speakingError?.let { errorMsg ->
                TranslationErrorCard(
                    error = errorMsg,
                    onRetry = {
                        onClearSpeakingError?.invoke()
                        onStartSpeakingPractice()
                    }
                )
            }

            state.translationError?.let { errorMsg ->
                TranslationErrorCard(
                    error = errorMsg,
                    onRetry = onTranslateSentence
                )
            }

            if (state.showReviewDetails) {
                Sm2ReviewDetailsCard(
                    state = state,
                    onNavigateToReview = onNavigateToReview
                )
            }

            if (state.spokenText.isNotBlank() || state.translatedResult.isNotBlank()) {
                TranslationComparisonCard(
                    spokenText = state.spokenText,
                    translatedResult = state.translatedResult,
                    onCopy = {
                        val copyText = buildString {
                            append("【原文例句】$activeEnglishSentence")
                            if (state.spokenText.isNotBlank()) {
                                append("\n【口說辨識】${state.spokenText}")
                            }
                            if (state.translatedResult.isNotBlank()) {
                                append("\n【翻譯】${state.translatedResult}")
                            }
                        }
                        val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                        clipboard?.setPrimaryClip(ClipData.newPlainText("WordExampleTranslation", copyText))
                        Toast.makeText(context, "已複製對照內容", Toast.LENGTH_SHORT).show()
                    }
                )
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun WordHeaderCard(
    word: Word,
    isWordSpeaking: Boolean,
    onSpeakWord: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                FlowRow(
                    modifier = Modifier
                        .weight(1f)
                        .padding(end = 8.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                    itemVerticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = word.word,
                        fontSize = 26.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.TextPrimary
                    )

                    if (word.phonetic.isNotBlank()) {
                        Text(
                            text = word.phonetic,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.Medium,
                            fontFamily = FontFamily.Serif,
                            color = EnglishCoachColors.Purple,
                            modifier = Modifier
                                .clip(RoundedCornerShape(8.dp))
                                .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                                .padding(horizontal = 8.dp, vertical = 2.dp)
                        )
                    }

                    if (word.partOfSpeech.isNotBlank()) {
                        Text(
                            text = word.partOfSpeech,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.TextSecondary,
                            modifier = Modifier
                                .clip(RoundedCornerShape(6.dp))
                                .background(EnglishCoachColors.SurfaceVariant)
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        )
                    }
                }

                Box(
                    modifier = Modifier
                        .size(40.dp)
                        .clip(CircleShape)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .testTag("word_example_word_speaker_button")
                        .clickable(
                            role = Role.Button,
                            onClickLabel = "朗讀單字",
                            onClick = onSpeakWord
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = if (isWordSpeaking) EnglishCoachIcons.Volume else EnglishCoachIcons.Speaker,
                        contentDescription = "朗讀單字",
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(20.dp)
                    )
                }
            }

            Text(
                text = word.translation,
                fontSize = 18.sp,
                fontWeight = FontWeight.SemiBold,
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}

@Composable
private fun ExampleSentenceCard(
    isEnglishToChinese: Boolean,
    englishSentence: String,
    chineseTranslation: String,
    onToggleDirection: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (isEnglishToChinese) "🇺🇸 英文例句" else "🇹🇼 中文句意",
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.Purple
                )

                Row(
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .testTag("word_example_direction_toggle")
                        .clickable(
                            role = Role.Button,
                            onClickLabel = "切換翻譯方向",
                            onClick = onToggleDirection
                        )
                        .padding(horizontal = 8.dp, vertical = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.SwapHoriz,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = if (isEnglishToChinese) "英 ➔ 中" else "中 ➔ 英",
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                }
            }

            Text(
                text = if (isEnglishToChinese) englishSentence else chineseTranslation,
                fontSize = 16.sp,
                fontWeight = FontWeight.Medium,
                color = EnglishCoachColors.TextPrimary
            )

            HorizontalDivider(color = EnglishCoachColors.Border)

            Text(
                text = if (isEnglishToChinese) "🇹🇼 繁中翻譯" else "🇺🇸 英文譯文",
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                color = EnglishCoachColors.TextSecondary
            )

            Text(
                text = if (isEnglishToChinese) chineseTranslation else englishSentence,
                fontSize = 15.sp,
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}

@Composable
private fun ActionButtonsGrid(
    isExampleSpeaking: Boolean,
    isTranslating: Boolean,
    isRecording: Boolean = false,
    hasSpokenResult: Boolean = false,
    onListenExample: () -> Unit,
    onStartSpeakingPractice: () -> Unit,
    onTranslateSentence: () -> Unit,
    onToggleReviewWord: () -> Unit
) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            GridActionButton(
                label = if (isExampleSpeaking) "朗讀中..." else "聆聽例句",
                icon = if (isExampleSpeaking) EnglishCoachIcons.Volume else EnglishCoachIcons.Speaker,
                backgroundColor = EnglishCoachColors.Purple,
                contentColor = Color.White,
                onClick = onListenExample,
                modifier = Modifier
                    .weight(1f)
                    .testTag("word_example_listen_button")
            )

            GridActionButton(
                label = when {
                    isRecording -> "停止錄音"
                    hasSpokenResult -> "重新口說練習"
                    else -> "開始口說練習"
                },
                icon = if (isRecording) EnglishCoachIcons.Close else EnglishCoachIcons.Mic,
                backgroundColor = if (isRecording) EnglishCoachColors.Red else EnglishCoachColors.Indigo,
                contentColor = Color.White,
                onClick = onStartSpeakingPractice,
                modifier = Modifier
                    .weight(1f)
                    .testTag("word_example_speaking_button")
            )
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            GridActionButton(
                label = if (isTranslating) "翻譯中..." else "翻譯這句",
                icon = EnglishCoachIcons.SwapHoriz,
                backgroundColor = EnglishCoachColors.Purple.copy(alpha = 0.12f),
                contentColor = EnglishCoachColors.Purple,
                isLoading = isTranslating,
                enabled = !isTranslating,
                onClick = onTranslateSentence,
                modifier = Modifier
                    .weight(1f)
                    .testTag("word_example_translate_button")
            )

            GridActionButton(
                label = "複習這個單字",
                icon = EnglishCoachIcons.Book,
                backgroundColor = EnglishCoachColors.Orange.copy(alpha = 0.12f),
                contentColor = EnglishCoachColors.Orange,
                onClick = onToggleReviewWord,
                modifier = Modifier
                    .weight(1f)
                    .testTag("word_example_review_button")
            )
        }
    }
}

@Composable
private fun GridActionButton(
    label: String,
    icon: ImageVector,
    backgroundColor: Color,
    contentColor: Color,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    isLoading: Boolean = false,
    enabled: Boolean = true
) {
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.heightIn(min = 48.dp),
        shape = RoundedCornerShape(12.dp),
        colors = ButtonDefaults.buttonColors(
            containerColor = backgroundColor,
            contentColor = contentColor,
            disabledContainerColor = backgroundColor.copy(alpha = 0.7f),
            disabledContentColor = contentColor.copy(alpha = 0.7f)
        ),
        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 12.dp),
        elevation = ButtonDefaults.buttonElevation(defaultElevation = 0.dp, pressedElevation = 0.dp)
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            if (isLoading) {
                CircularProgressIndicator(
                    modifier = Modifier.size(14.dp),
                    strokeWidth = 2.dp,
                    color = contentColor
                )
            } else {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    modifier = Modifier.size(16.dp)
                )
            }
            Text(
                text = label,
                fontSize = 13.sp,
                fontWeight = FontWeight.Bold,
                maxLines = 1
            )
        }
    }
}

@Composable
private fun TranslationErrorCard(
    error: String,
    onRetry: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Orange.copy(alpha = 0.1f)),
        border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.3f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                verticalAlignment = Alignment.Top,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Warning,
                    contentDescription = null,
                    tint = EnglishCoachColors.Orange,
                    modifier = Modifier.size(18.dp)
                )
                Text(
                    text = error,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Medium,
                    color = EnglishCoachColors.TextPrimary
                )
            }

            Button(
                onClick = onRetry,
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(8.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = EnglishCoachColors.Orange,
                    contentColor = Color.White
                ),
                contentPadding = PaddingValues(vertical = 8.dp),
                elevation = ButtonDefaults.buttonElevation(defaultElevation = 0.dp)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Refresh,
                    contentDescription = null,
                    modifier = Modifier.size(14.dp)
                )
                Spacer(modifier = Modifier.size(6.dp))
                Text(
                    text = "重試翻譯",
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold
                )
            }
        }
    }
}

@Composable
private fun Sm2ReviewDetailsCard(
    state: WordExampleContextUiState,
    onNavigateToReview: (() -> Unit)?
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("word_example_sm2_card"),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Orange.copy(alpha = 0.08f)),
        border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.25f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Book,
                        contentDescription = null,
                        tint = EnglishCoachColors.Orange,
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        text = "SM-2 智慧記憶追蹤",
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.TextPrimary
                    )
                }

                Text(
                    text = "安全保護中",
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.Green,
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(EnglishCoachColors.Green.copy(alpha = 0.15f))
                        .padding(horizontal = 6.dp, vertical = 2.dp)
                )
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Sm2MetricItem(
                    label = "熟悉度 (EF)",
                    value = String.format(Locale.US, "%.2f", state.sm2EasinessFactor)
                )
                Sm2MetricItem(
                    label = "複習間隔",
                    value = "${state.sm2IntervalDays} 天"
                )
                Sm2MetricItem(
                    label = "連續正確",
                    value = "${state.sm2RepetitionCount} 次"
                )
                Sm2MetricItem(
                    label = "下次複習日",
                    value = state.sm2NextReviewDate.ifBlank { "尚未排程" }
                )
            }

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Info,
                    contentDescription = null,
                    tint = EnglishCoachColors.TextSecondary,
                    modifier = Modifier.size(13.dp)
                )
                Text(
                    text = "進入口說與情境翻譯練習不會重設或修改您的 SM-2 複習紀錄。",
                    fontSize = 11.sp,
                    color = EnglishCoachColors.TextSecondary
                )
            }

            if (onNavigateToReview != null) {
                OutlinedButton(
                    onClick = onNavigateToReview,
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(8.dp),
                    border = BorderStroke(1.dp, EnglishCoachColors.Orange)
                ) {
                    Text(
                        text = "前往智慧複習中心",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Orange
                    )
                }
            }
        }
    }
}

@Composable
private fun Sm2MetricItem(
    label: String,
    value: String
) {
    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Text(
            text = label,
            fontSize = 11.sp,
            color = EnglishCoachColors.TextSecondary
        )
        Text(
            text = value,
            fontSize = 14.sp,
            fontWeight = FontWeight.Bold,
            color = EnglishCoachColors.TextPrimary
        )
    }
}

@Composable
private fun LiveRecordingCard(
    transcript: String
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(EnglishCoachColors.Red.copy(alpha = 0.08f))
            .border(1.dp, EnglishCoachColors.Red.copy(alpha = 0.3f), RoundedCornerShape(14.dp))
            .padding(14.dp)
            .testTag("word_example_live_recording_card"),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(
            text = "正在聆聽您的發音...",
            fontSize = 13.sp,
            fontWeight = FontWeight.Bold,
            color = EnglishCoachColors.Red
        )
        Text(
            text = transcript.ifBlank { "請朗讀上方例句，系統正在即時辨識..." },
            fontSize = 14.sp,
            color = if (transcript.isBlank()) EnglishCoachColors.TextSecondary else EnglishCoachColors.TextPrimary
        )
    }
}

@Composable
private fun TranslationComparisonCard(
    spokenText: String = "",
    translatedResult: String,
    onCopy: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("word_example_translation_result_card"),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "對照與練習成果",
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.TextPrimary
                )

                Row(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .clickable(role = Role.Button, onClick = onCopy)
                        .padding(horizontal = 4.dp, vertical = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.ContentCopy,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(13.dp)
                    )
                    Text(
                        text = "複製",
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                }
            }

            if (spokenText.isNotBlank()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Indigo.copy(alpha = 0.08f))
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Mic,
                            contentDescription = null,
                            tint = EnglishCoachColors.Indigo,
                            modifier = Modifier.size(13.dp)
                        )
                        Text(
                            text = "使用者口說辨識結果：",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Indigo
                        )
                    }
                    Text(
                        text = spokenText,
                        fontSize = 14.sp,
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }

            if (translatedResult.isNotBlank()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.SwapHoriz,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(13.dp)
                        )
                        Text(
                            text = "翻譯成果：",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    }
                    Text(
                        text = translatedResult,
                        fontSize = 14.sp,
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }
        }
    }
}
