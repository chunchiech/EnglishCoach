package com.andy.englishcoach.ui.reading

import androidx.compose.foundation.BorderStroke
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Surface
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import com.andy.englishcoach.ui.components.ParrotCompanionContext
import com.andy.englishcoach.ui.components.PurpleParrotCompanion
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TextButton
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.reading.ReadingPassage
import com.andy.englishcoach.reading.ReadingPracticeUiState
import com.andy.englishcoach.reading.ReadingQuestion
import com.andy.englishcoach.reading.ToeicReadingPart
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Unified practice surface for Part 5 (Incomplete Sentences), Part 6 (Text Completion),
 * Part 7 (Single / Double / Triple Passages), and Wrong-Answer Review.
 * Preserves passage display and per-question answer states cleanly across switching and recomposition.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ReadingPracticeContent(
    state: ReadingPracticeUiState,
    onNavigateBack: () -> Unit,
    onSelectPassage: (Int) -> Unit,
    onToggleTranslation: () -> Unit,
    onJumpToQuestion: (Int) -> Unit,
    onSelectOption: (Int) -> Unit,
    onSubmitAnswer: () -> Unit,
    onAddToWrongReview: () -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onFinish: () -> Unit,
    onReturnToDashboard: () -> Unit,
    modifier: Modifier = Modifier
) {
    val scrollState = rememberScrollState()

    // Scroll back to top smoothly whenever user moves to another question
    LaunchedEffect(state.currentQuestionIndex) {
        scrollState.animateScrollTo(0)
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            CenterAlignedTopAppBar(
                title = {
                    Text(
                        text = state.modeTitle.ifBlank { state.part.title },
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.TextPrimary,
                        maxLines = 1
                    )
                },
                navigationIcon = {
                    TextButton(
                        onClick = onNavigateBack,
                        modifier = Modifier.semantics { contentDescription = "返回" }
                    ) {
                        Text(
                            text = "關閉",
                            style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                            color = EnglishCoachColors.Purple
                        )
                    }
                },
                actions = {
                    if (!state.isSessionCompleted && state.questions.isNotEmpty()) {
                        TextButton(onClick = { onJumpToQuestion(0) }) {
                            Text(
                                text = "重新開始",
                                style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(containerColor = EnglishCoachColors.Background)
            )
        },
        bottomBar = {
            if (!state.isSessionCompleted && state.currentQuestion != null) {
                Surface(
                    color = EnglishCoachColors.Surface,
                    shadowElevation = 6.dp
                ) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = EnglishCoachSpacing.screenHorizontal, vertical = 10.dp)
                    ) {
                        if (!state.isCurrentSubmitted) {
                            val canSubmit = state.currentSelectedOption != null
                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(48.dp)
                                    .clip(EnglishCoachShapes.button)
                                    .background(
                                        if (canSubmit) EnglishCoachGradients.purpleBlue
                                        else androidx.compose.ui.graphics.Brush.linearGradient(
                                            listOf(Color.Gray.copy(alpha = 0.35f), Color.Gray.copy(alpha = 0.35f))
                                        )
                                    )
                                    .clickable(enabled = canSubmit, role = Role.Button, onClick = onSubmitAnswer),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = "確認送出答案",
                                    style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                                    color = Color.White
                                )
                            }
                        } else {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                OutlinedButton(
                                    onClick = onPrevious,
                                    enabled = state.hasPrevious,
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(48.dp),
                                    shape = EnglishCoachShapes.button
                                ) {
                                    Text(
                                        text = "上一題",
                                        color = if (state.hasPrevious) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary.copy(alpha = 0.5f),
                                        fontWeight = FontWeight.Bold
                                    )
                                }

                                Box(
                                    modifier = Modifier
                                        .weight(1.4f)
                                        .height(48.dp)
                                        .clip(EnglishCoachShapes.button)
                                        .background(EnglishCoachGradients.purpleBlue)
                                        .clickable(role = Role.Button) {
                                            if (state.hasNext) onNext() else onFinish()
                                        },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = if (state.hasNext) "下一題" else "查看本次成績",
                                        style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                                        color = Color.White
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    ) { innerPadding ->
        if (state.isSessionCompleted) {
            ReadingSessionCompletionCard(
                state = state,
                onReturnToDashboard = onReturnToDashboard,
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
            )
            return@Scaffold
        }

        val question = state.currentQuestion
        if (question == null) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentAlignment = Alignment.Center
            ) {
                Text("沒有可練習的題目", color = EnglishCoachColors.TextSecondary)
            }
            return@Scaffold
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(scrollState)
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                .padding(top = EnglishCoachSpacing.xs, bottom = EnglishCoachSpacing.xxxl),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // 1. Progress & Question Switcher Row
            val progressFraction = if (state.questions.isNotEmpty()) {
                (state.currentQuestionIndex + 1).toFloat() / state.questions.size.toFloat()
            } else 0f
            val accuracyPct = if (state.answeredCount > 0) {
                (state.correctCount * 100) / state.answeredCount
            } else 0
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "${state.currentQuestionIndex + 1} / ${state.questions.size}",
                        style = EnglishCoachTypography.button.copy(fontSize = 14.sp, color = EnglishCoachColors.Purple)
                    )
                    Text(
                        text = "已作答 ${state.answeredCount}・答對 ${state.correctCount}（正確率 ${accuracyPct}%）",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
                LinearProgressIndicator(
                    progress = { progressFraction },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(6.dp)
                        .clip(EnglishCoachShapes.pill),
                    color = EnglishCoachColors.Purple,
                    trackColor = EnglishCoachColors.Purple.copy(alpha = 0.14f)
                )
            }

            if (state.questions.size in 2..6) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    state.questions.forEachIndexed { idx, q ->
                        val isCurrent = idx == state.currentQuestionIndex
                        val isSubmitted = q.id in state.submittedQuestionIds
                        val isCorrect = isSubmitted && state.selectedOptions[q.id] == q.correctAnswer
                        val chipBg = when {
                            isCurrent -> EnglishCoachColors.Purple
                            isSubmitted && isCorrect -> EnglishCoachColors.Green.copy(alpha = 0.16f)
                            isSubmitted && !isCorrect -> EnglishCoachColors.Orange.copy(alpha = 0.16f)
                            else -> EnglishCoachColors.Surface
                        }
                        val chipText = when {
                            isCurrent -> Color.White
                            isSubmitted && isCorrect -> EnglishCoachColors.Green
                            isSubmitted && !isCorrect -> EnglishCoachColors.Orange
                            else -> EnglishCoachColors.TextPrimary
                        }
                        Box(
                            modifier = Modifier
                                .clip(EnglishCoachShapes.pill)
                                .background(chipBg)
                                .border(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.25f), EnglishCoachShapes.pill)
                                .clickable(role = Role.Tab) { onJumpToQuestion(idx) }
                                .padding(horizontal = 12.dp, vertical = 6.dp)
                        ) {
                            Text(
                                text = q.questionNumber?.let { "Q$it" } ?: "第${idx + 1}題",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = chipText
                                )
                            )
                        }
                    }
                }
            }

            // 2. Passage Section (for Part 6 & Part 7 & Part 6/7 Wrong Review)
            val passages = state.currentPassages
            if (passages.isNotEmpty()) {
                ReadingPassagesCard(
                    passages = passages,
                    activeIndex = state.activePassageIndex.coerceIn(0, passages.lastIndex),
                    showTranslation = state.showTranslation,
                    activeQuestionNumber = if (question.part == ToeicReadingPart.PART6) question.questionNumber else null,
                    onSelectPassage = onSelectPassage,
                    onToggleTranslation = onToggleTranslation
                )
            }

            // 3. Question Card
            ReadingQuestionCard(
                question = question,
                selectedOption = state.currentSelectedOption,
                isSubmitted = state.isCurrentSubmitted,
                onSelectOption = onSelectOption
            )

            // 4. Explanation Card (shown immediately after submission)
            if (state.isCurrentSubmitted) {
                ReadingExplanationCard(
                    question = question,
                    selectedOption = state.currentSelectedOption ?: -1,
                    onAddToWrongReview = onAddToWrongReview
                )
            }
        }
    }
}

@Composable
private fun ReadingPassagesCard(
    passages: List<ReadingPassage>,
    activeIndex: Int,
    showTranslation: Boolean,
    activeQuestionNumber: Int? = null,
    onSelectPassage: (Int) -> Unit,
    onToggleTranslation: () -> Unit
) {
    val activePassage = passages[activeIndex]
    var isPassageExpanded by remember { mutableStateOf(true) }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.25f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            // Multi-passage switcher tabs for Double / Triple Passages
            if (passages.size > 1) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    passages.forEachIndexed { idx, passage ->
                        val selected = idx == activeIndex
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(EnglishCoachShapes.pill)
                                .background(
                                    if (selected) EnglishCoachColors.Purple
                                    else EnglishCoachColors.Purple.copy(alpha = 0.1f)
                                )
                                .clickable(role = Role.Tab) { onSelectPassage(idx) }
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = "文章 ${idx + 1}・${passage.typeDisplayName}",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (selected) Color.White else EnglishCoachColors.Purple
                                ),
                                maxLines = 1
                            )
                        }
                    }
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .padding(horizontal = 8.dp, vertical = 3.dp)
                ) {
                    Text(
                        text = activePassage.typeDisplayName,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    TextButton(onClick = { isPassageExpanded = !isPassageExpanded }) {
                        Text(
                            text = if (isPassageExpanded) "收合文章" else "展開文章",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.TextSecondary
                            )
                        )
                    }
                    OutlinedButton(
                        onClick = onToggleTranslation,
                        shape = EnglishCoachShapes.pill
                    ) {
                        Text(
                            text = if (showTranslation) "隱藏中文翻譯" else "顯示中文翻譯",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }
            }

            Text(
                text = activePassage.title,
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 15.sp),
                color = EnglishCoachColors.TextPrimary
            )

            if (isPassageExpanded) {
                HorizontalDivider(color = EnglishCoachColors.CardBorder.copy(alpha = 0.5f))

                val highlightedBody = remember(activePassage.body, activeQuestionNumber) {
                    buildHighlightedPassageBody(activePassage.body, activeQuestionNumber)
                }

                Text(
                    text = highlightedBody,
                    style = EnglishCoachTypography.body.copy(
                        fontSize = 14.sp,
                        lineHeight = 22.sp
                    ),
                    color = EnglishCoachColors.TextPrimary
                )

                if (showTranslation && activePassage.translationZh.isNotBlank()) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(10.dp))
                            .background(EnglishCoachColors.Background)
                            .padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Text(
                            text = "繁體中文翻譯",
                            style = EnglishCoachTypography.caption.copy(
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                        Text(
                            text = activePassage.translationZh,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 13.sp,
                                lineHeight = 20.sp
                            ),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun ReadingQuestionCard(
    question: ReadingQuestion,
    selectedOption: Int?,
    isSubmitted: Boolean,
    onSelectOption: (Int) -> Unit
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
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .padding(horizontal = 8.dp, vertical = 3.dp)
                ) {
                    Text(
                        text = question.category.displayName,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(EnglishCoachColors.Border.copy(alpha = 0.35f))
                        .padding(horizontal = 8.dp, vertical = 3.dp)
                ) {
                    Text(
                        text = question.difficultyLabel,
                        style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
                if (question.isSentenceInsertion) {
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(EnglishCoachColors.Orange.copy(alpha = 0.14f))
                            .padding(horizontal = 8.dp, vertical = 3.dp)
                    ) {
                        Text(
                            text = "句子插入題",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Orange
                            )
                        )
                    }
                }
            }

            Text(
                text = question.prompt,
                style = EnglishCoachTypography.bodyMedium.copy(
                    fontSize = 15.sp,
                    fontWeight = FontWeight.SemiBold,
                    lineHeight = 22.sp
                ),
                color = EnglishCoachColors.TextPrimary
            )

            // Options A-D
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                question.options.forEachIndexed { idx, optText ->
                    val isSelected = selectedOption == idx
                    val isCorrect = idx == question.correctAnswer
                    com.andy.englishcoach.ui.components.ToeicOptionCard(
                        index = idx,
                        text = optText,
                        isSelected = isSelected,
                        isCorrect = isCorrect,
                        isSubmitted = isSubmitted,
                        onClick = { onSelectOption(idx) },
                        translation = question.optionsTranslation.getOrNull(idx)
                    )
                }
            }
        }
    }
}

@Composable
private fun ReadingExplanationCard(
    question: ReadingQuestion,
    selectedOption: Int,
    onAddToWrongReview: () -> Unit
) {
    val isCorrect = question.isCorrectSelection(selectedOption)
    val correctLetter = listOf("A", "B", "C", "D").getOrElse(question.correctAnswer) { "" }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(
            1.2.dp,
            if (isCorrect) EnglishCoachColors.Green.copy(alpha = 0.4f)
            else EnglishCoachColors.Orange.copy(alpha = 0.4f)
        )
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // Purple Parrot Companion feedback (iOS PurpleParrotCompanionView parity)
            PurpleParrotCompanion(
                context = ParrotCompanionContext.TOEIC_READING,
                customMessage = if (isCorrect) {
                    "答對了！這題的文法與語意掌握得很好，繼續保持！"
                } else {
                    "沒關係，我們一起看看解題關鍵策略，複習一遍印象更深！"
                },
                compact = true
            )

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (isCorrect) "回答正確！" else "回答錯誤，正確答案是 $correctLetter",
                    style = EnglishCoachTypography.button.copy(
                        fontSize = 15.sp,
                        color = if (isCorrect) EnglishCoachColors.Green else EnglishCoachColors.Orange
                    )
                )
                OutlinedButton(
                    onClick = onAddToWrongReview,
                    shape = EnglishCoachShapes.pill
                ) {
                    Text("加入錯題複習", fontSize = 11.sp, color = EnglishCoachColors.Purple)
                }
            }

            if (question.promptTranslation.isNotBlank()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Background)
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(3.dp)
                ) {
                    Text(
                        text = "中文題意",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, color = EnglishCoachColors.Purple)
                    )
                    Text(
                        text = question.promptTranslation,
                        style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(10.dp))
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                    .padding(10.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = if (question.part == ToeicReadingPart.PART7) "📖 答案依據與詳細解析" else "💡 解題關鍵策略：",
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, color = EnglishCoachColors.Purple)
                )
                Text(
                    text = question.explanation,
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp, lineHeight = 20.sp),
                    color = EnglishCoachColors.TextPrimary
                )
            }

            if (question.optionExplanations.isNotEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Background)
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = "選項逐項剖析：",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.TextPrimary
                    )
                    question.optionExplanations.forEachIndexed { idx, exp ->
                        val right = idx == question.correctAnswer
                        Text(
                            text = exp,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 12.sp,
                                fontWeight = if (right) FontWeight.SemiBold else FontWeight.Normal,
                                color = if (right) EnglishCoachColors.Green else EnglishCoachColors.TextSecondary
                            )
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun ReadingSessionCompletionCard(
    state: ReadingPracticeUiState,
    onReturnToDashboard: () -> Unit,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier.padding(EnglishCoachSpacing.xl),
        contentAlignment = Alignment.Center
    ) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
            elevation = CardDefaults.cardElevation(defaultElevation = 3.dp)
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(EnglishCoachSpacing.xl),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(64.dp)
                        .clip(CircleShape)
                        .background(EnglishCoachColors.Green.copy(alpha = 0.14f)),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.CheckCircle,
                        contentDescription = null,
                        tint = EnglishCoachColors.Green,
                        modifier = Modifier.size(36.dp)
                    )
                }
                Text(
                    text = "完成本次閱讀練習！",
                    style = EnglishCoachTypography.screenTitle.copy(fontSize = 20.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                Text(
                    text = state.modeTitle,
                    style = EnglishCoachTypography.caption,
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "答對 ${state.correctCount} / ${state.answeredCount} 題（${state.answeredAccuracyPercentage}%）",
                    style = EnglishCoachTypography.screenTitle.copy(
                        fontSize = 22.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                )
                Text(
                    text = "成績、錯題與考點統計已自動儲存至閱讀統計。",
                    style = EnglishCoachTypography.caption,
                    color = EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
                Spacer(modifier = Modifier.height(6.dp))
                Button(
                    onClick = onReturnToDashboard,
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("返回閱讀首頁")
                }
            }
        }
    }
}

private fun buildHighlightedPassageBody(body: String, activeQuestionNumber: Int?) = buildAnnotatedString {
    if (activeQuestionNumber == null) {
        append(body)
        return@buildAnnotatedString
    }
    val marker = "[$activeQuestionNumber]"
    val idx = body.indexOf(marker)
    if (idx < 0) {
        append(body)
        return@buildAnnotatedString
    }
    append(body.substring(0, idx))
    withStyle(
        SpanStyle(
            color = EnglishCoachColors.Purple,
            background = EnglishCoachColors.Purple.copy(alpha = 0.16f),
            fontWeight = FontWeight.ExtraBold,
            fontFamily = FontFamily.Monospace
        )
    ) {
        append(marker)
    }
    append(body.substring(idx + marker.length))
}
