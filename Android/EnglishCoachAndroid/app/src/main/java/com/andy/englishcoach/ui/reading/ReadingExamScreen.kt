package com.andy.englishcoach.ui.reading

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
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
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
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import com.andy.englishcoach.reading.ReadingExamUiState
import com.andy.englishcoach.reading.ReadingPassage
import com.andy.englishcoach.reading.ReadingQuestion
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import kotlinx.coroutines.delay

/**
 * Stage M8-D: Android TOEIC Reading Timed Exam Mode UI.
 * Features:
 * - Countdown timer synced to absolute wall-clock deadline (survives rotation & backgrounding)
 * - No answers/explanations revealed during active exam
 * - Question navigator with Answered / Unanswered / Current states
 * - Submit confirmation dialog + Auto-Submit on timeout
 * - Unified Exam Result breakdown (Part 5 / Part 6 / Part 7) + Detailed Review with full passage context
 */
@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun ReadingExamContent(
    state: ReadingExamUiState,
    onTickTimer: () -> Unit,
    onForegroundResumed: () -> Unit,
    onSelectOption: (Int) -> Unit,
    onJumpToQuestion: (Int) -> Unit,
    onSelectPassage: (Int) -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onRequestSubmit: () -> Unit,
    onDismissSubmitDialog: () -> Unit,
    onConfirmSubmit: () -> Unit,
    onRequestExit: () -> Unit,
    onDismissExitDialog: () -> Unit,
    onConfirmAbandonExit: () -> Unit,
    onOpenDetailedReview: (Int) -> Unit,
    onCloseDetailedReview: () -> Unit,
    onToggleReviewTranslation: () -> Unit,
    onReturnToDashboard: () -> Unit,
    modifier: Modifier = Modifier
) {
    // 1-second active countdown ticker
    LaunchedEffect(state.startTimeMs, state.isSubmitted) {
        while (!state.isSubmitted) {
            delay(1000L)
            onTickTimer()
        }
    }

    // Lifecycle foreground recovery so backgrounding never freezes or resets timer
    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner, state.isSubmitted) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME && !state.isSubmitted) {
                onForegroundResumed()
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
        }
    }

    BackHandler {
        when {
            state.isSubmitted && state.isReviewingDetails -> onCloseDetailedReview()
            state.isSubmitted -> onReturnToDashboard()
            else -> onRequestExit()
        }
    }

    // Submit confirmation dialog
    if (state.showSubmitConfirmation) {
        AlertDialog(
            onDismissRequest = onDismissSubmitDialog,
            title = { Text("確認交卷？", fontWeight = FontWeight.Bold) },
            text = {
                val msg = if (state.unansweredCount > 0) {
                    "已作答 ${state.answeredCount} / ${state.questions.size} 題，尚有 ${state.unansweredCount} 題未作答。交卷後將立即統一計分並顯示完整解析。"
                } else {
                    "全部 ${state.questions.size} 題均已作答！確定要現在交卷並查看成績與完整解析嗎？"
                }
                Text(msg)
            },
            confirmButton = {
                Button(
                    onClick = onConfirmSubmit,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("確定交卷")
                }
            },
            dismissButton = {
                TextButton(onClick = onDismissSubmitDialog) {
                    Text("繼續作答", color = EnglishCoachColors.TextSecondary)
                }
            }
        )
    }

    // Exit confirmation dialog for unfinished exam
    if (state.showExitConfirmation) {
        AlertDialog(
            onDismissRequest = onDismissExitDialog,
            title = { Text("確定要離開測驗嗎？", fontWeight = FontWeight.Bold) },
            text = {
                Text("目前測驗尚未交卷，離開後將放棄本次作答且不會寫入完賽成績。")
            },
            confirmButton = {
                Button(
                    onClick = onConfirmAbandonExit,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Orange)
                ) {
                    Text("放棄並離開")
                }
            },
            dismissButton = {
                TextButton(onClick = onDismissExitDialog) {
                    Text("留在本頁繼續作答", color = EnglishCoachColors.Purple)
                }
            }
        )
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text(
                            text = when {
                                state.isSubmitted && state.isReviewingDetails -> "測驗詳解檢視"
                                state.isSubmitted -> "限時測驗成績"
                                else -> "限時測驗模式"
                            },
                            style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                            color = EnglishCoachColors.TextPrimary,
                            maxLines = 1
                        )
                        if (!state.isSubmitted) {
                            Text(
                                text = state.config.title,
                                style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                                color = EnglishCoachColors.TextSecondary,
                                maxLines = 1
                            )
                        }
                    }
                },
                navigationIcon = {
                    IconButton(
                        onClick = {
                            when {
                                state.isSubmitted && state.isReviewingDetails -> onCloseDetailedReview()
                                state.isSubmitted -> onReturnToDashboard()
                                else -> onRequestExit()
                            }
                        }
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.ArrowBack,
                            contentDescription = "返回",
                            tint = EnglishCoachColors.TextPrimary
                        )
                    }
                },
                actions = {
                    if (!state.isSubmitted) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            modifier = Modifier.padding(end = 10.dp)
                        ) {
                            // Countdown timer badge
                            Box(
                                modifier = Modifier
                                    .clip(EnglishCoachShapes.pill)
                                    .background(
                                        if (state.isLowTimeWarning) {
                                            EnglishCoachColors.Orange.copy(alpha = 0.16f)
                                        } else {
                                            EnglishCoachColors.Purple.copy(alpha = 0.14f)
                                        }
                                    )
                                    .padding(horizontal = 10.dp, vertical = 5.dp)
                            ) {
                                Text(
                                    text = "⏱ ${state.formattedRemainingTime}",
                                    style = EnglishCoachTypography.button.copy(
                                        fontSize = 13.sp,
                                        color = if (state.isLowTimeWarning) EnglishCoachColors.Orange else EnglishCoachColors.Purple
                                    )
                                )
                            }

                            Button(
                                onClick = onRequestSubmit,
                                shape = EnglishCoachShapes.pill,
                                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                            ) {
                                Text("交卷", fontSize = 13.sp)
                            }
                        }
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = EnglishCoachColors.Background)
            )
        }
    ) { innerPadding ->
        when {
            !state.isSubmitted -> {
                ActiveExamBody(
                    state = state,
                    onSelectOption = onSelectOption,
                    onJumpToQuestion = onJumpToQuestion,
                    onSelectPassage = onSelectPassage,
                    onNext = onNext,
                    onPrevious = onPrevious,
                    onRequestSubmit = onRequestSubmit,
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                )
            }
            !state.isReviewingDetails -> {
                ExamResultSummaryBody(
                    state = state,
                    onOpenDetailedReview = onOpenDetailedReview,
                    onReturnToDashboard = onReturnToDashboard,
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                )
            }
            else -> {
                ExamDetailedReviewBody(
                    state = state,
                    onJumpToQuestion = onJumpToQuestion,
                    onSelectPassage = onSelectPassage,
                    onToggleTranslation = onToggleReviewTranslation,
                    onNext = onNext,
                    onPrevious = onPrevious,
                    onBackToSummary = onCloseDetailedReview,
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                )
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ActiveExamBody(
    state: ReadingExamUiState,
    onSelectOption: (Int) -> Unit,
    onJumpToQuestion: (Int) -> Unit,
    onSelectPassage: (Int) -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onRequestSubmit: () -> Unit,
    modifier: Modifier = Modifier
) {
    val question = state.currentQuestion ?: return
    val scrollState = rememberScrollState()

    Column(
        modifier = modifier
            .verticalScroll(scrollState)
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.xs, bottom = EnglishCoachSpacing.xxxl),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
    ) {
        // Exam status strip (progress + unanswered indicator)
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = "第 ${state.currentQuestionIndex + 1} / ${state.questions.size} 題（${question.part.shortTitle}）",
                style = EnglishCoachTypography.button.copy(fontSize = 14.sp, color = EnglishCoachColors.Purple)
            )
            Text(
                text = "已答 ${state.answeredCount}・未答 ${state.unansweredCount}",
                style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                color = if (state.unansweredCount > 0) EnglishCoachColors.Orange else EnglishCoachColors.Green
            )
        }

        // Question Navigator (Answered / Unanswered / Current)
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
        ) {
            Column(
                modifier = Modifier.padding(EnglishCoachSpacing.md),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(
                    text = "題號導覽（紫底＝已答，外框＝未作答）",
                    style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                    color = EnglishCoachColors.TextSecondary
                )
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    state.questions.forEachIndexed { idx, q ->
                        val isCurrent = idx == state.currentQuestionIndex
                        val isAnswered = q.id in state.selectedOptions
                        val bg = when {
                            isCurrent -> EnglishCoachColors.Purple
                            isAnswered -> EnglishCoachColors.Purple.copy(alpha = 0.16f)
                            else -> EnglishCoachColors.Background
                        }
                        val fg = when {
                            isCurrent -> Color.White
                            isAnswered -> EnglishCoachColors.Purple
                            else -> EnglishCoachColors.TextSecondary
                        }
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(8.dp))
                                .background(bg)
                                .border(
                                    width = if (isCurrent) 2.dp else 1.dp,
                                    color = if (isCurrent || isAnswered) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary.copy(alpha = 0.35f),
                                    shape = RoundedCornerShape(8.dp)
                                )
                                .clickable(role = Role.Tab) { onJumpToQuestion(idx) }
                                .padding(horizontal = 10.dp, vertical = 6.dp)
                        ) {
                            Text(
                                text = "${idx + 1}",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = fg
                                )
                            )
                        }
                    }
                }
            }
        }

        // Full Passage Context (Part 6 & Part 7) — NO translation revealed during active exam!
        val passages = state.currentPassages
        if (passages.isNotEmpty()) {
            ExamPassagesCard(
                passages = passages,
                activeIndex = state.activePassageIndex,
                showTranslation = false,
                allowTranslationToggle = false,
                onSelectPassage = onSelectPassage,
                onToggleTranslation = {}
            )
        }

        // Question Prompt (no translation / no answer leak during active exam)
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
            border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.2f))
        ) {
            Column(
                modifier = Modifier.padding(EnglishCoachSpacing.lg),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(
                    text = question.questionNumber?.let { "Question #$it" } ?: "Question ${state.currentQuestionIndex + 1}",
                    style = EnglishCoachTypography.caption.copy(
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                )
                Text(
                    text = question.prompt,
                    style = EnglishCoachTypography.body.copy(fontSize = 16.sp, fontWeight = FontWeight.SemiBold),
                    color = EnglishCoachColors.TextPrimary
                )
            }
        }

        // 4 Options (Selection only — NO green/red answer reveal during exam!)
        question.options.forEachIndexed { idx, optText ->
            val isSelected = state.currentSelectedOption == idx
            com.andy.englishcoach.ui.components.ToeicOptionCard(
                index = idx,
                text = optText,
                isSelected = isSelected,
                isCorrect = false,
                isSubmitted = false,
                onClick = { onSelectOption(idx) }
            )
        }

        // Bottom Navigation Row
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            OutlinedButton(
                onClick = onPrevious,
                enabled = state.hasPrevious,
                modifier = Modifier.weight(1f),
                shape = EnglishCoachShapes.button
            ) {
                Text("上一題")
            }
            if (state.hasNext) {
                Button(
                    onClick = onNext,
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("下一題")
                }
            } else {
                Button(
                    onClick = onRequestSubmit,
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("交卷結算")
                }
            }
        }
    }
}

@Composable
private fun ExamResultSummaryBody(
    state: ReadingExamUiState,
    onOpenDetailedReview: (Int) -> Unit,
    onReturnToDashboard: () -> Unit,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .verticalScroll(rememberScrollState())
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.sm, bottom = EnglishCoachSpacing.xxxl),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
    ) {
        if (state.isAutoSubmitted) {
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.card,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Orange.copy(alpha = 0.14f)),
                border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.4f))
            ) {
                Text(
                    text = "⏱ 測驗時間已到，系統已自動為您交卷並結算成績。",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 13.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Orange
                    ),
                    modifier = Modifier.padding(EnglishCoachSpacing.md)
                )
            }
        }

        // Hero Score Card
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .clip(EnglishCoachShapes.card)
                .background(EnglishCoachGradients.purpleBlue)
                .padding(EnglishCoachSpacing.xl)
        ) {
            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(
                    text = state.config.title,
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                    color = Color.White.copy(alpha = 0.9f),
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "${state.scorePercentage}%",
                    style = EnglishCoachTypography.screenTitle.copy(fontSize = 42.sp, fontWeight = FontWeight.ExtraBold),
                    color = Color.White
                )
                Text(
                    text = "答對 ${state.correctCount} / ${state.questions.size} 題（已作答 ${state.answeredCount}・未作答 ${state.unansweredCount}）",
                    style = EnglishCoachTypography.body.copy(fontSize = 14.sp, fontWeight = FontWeight.SemiBold),
                    color = Color.White,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "作答用時：${state.formattedElapsedTime}",
                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                    color = Color.White.copy(alpha = 0.85f)
                )
            }
        }

        // Per-Part Breakdown (Part 5 / Part 6 / Part 7)
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
        ) {
            Column(
                modifier = Modifier.padding(EnglishCoachSpacing.lg),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text(
                    text = "各題型作答表現",
                    style = EnglishCoachTypography.sectionHeader.copy(fontSize = 16.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                state.partBreakdown.forEachIndexed { idx, partRes ->
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text(
                                text = partRes.part.title,
                                style = EnglishCoachTypography.body.copy(fontWeight = FontWeight.Bold),
                                color = EnglishCoachColors.TextPrimary
                            )
                            Text(
                                text = "答對 ${partRes.correctCount} / ${partRes.totalCount} 題（已作答 ${partRes.answeredCount} 題）",
                                style = EnglishCoachTypography.caption,
                                color = EnglishCoachColors.TextSecondary
                            )
                        }
                        Text(
                            text = "${partRes.accuracyPercentage}%",
                            style = EnglishCoachTypography.screenTitle.copy(
                                fontSize = 18.sp,
                                color = if (partRes.accuracyPercentage >= 75) EnglishCoachColors.Green else EnglishCoachColors.Orange
                            )
                        )
                    }
                    if (idx < state.partBreakdown.lastIndex) {
                        HorizontalDivider()
                    }
                }
            }
        }

        // Tap-to-review per question grid
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
        ) {
            Column(
                modifier = Modifier.padding(EnglishCoachSpacing.lg),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text(
                    text = "逐題作答結果（點擊題號查看完整解析）",
                    style = EnglishCoachTypography.sectionHeader.copy(fontSize = 15.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                state.questions.forEachIndexed { idx, q ->
                    val chosen = state.selectedOptions[q.id]
                    val statusText = when {
                        chosen == null -> "未作答"
                        chosen == q.correctAnswer -> "正確"
                        else -> "錯誤"
                    }
                    val statusColor = when {
                        chosen == null -> EnglishCoachColors.TextSecondary
                        chosen == q.correctAnswer -> EnglishCoachColors.Green
                        else -> EnglishCoachColors.Orange
                    }
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(10.dp))
                            .background(EnglishCoachColors.Background)
                            .clickable(role = Role.Button) { onOpenDetailedReview(idx) }
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "第 ${idx + 1} 題・${q.part.shortTitle}・${q.category.displayName}",
                            style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                            color = EnglishCoachColors.TextPrimary,
                            modifier = Modifier.weight(1f)
                        )
                        Text(
                            text = statusText,
                            style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, color = statusColor)
                        )
                    }
                }
            }
        }

        Button(
            onClick = { onOpenDetailedReview(0) },
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.button,
            colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
        ) {
            Text("檢視全部詳解與逐選項解析")
        }

        OutlinedButton(
            onClick = onReturnToDashboard,
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.button
        ) {
            Text("返回閱讀訓練主頁", color = EnglishCoachColors.Purple)
        }
    }
}

@Composable
private fun ExamDetailedReviewBody(
    state: ReadingExamUiState,
    onJumpToQuestion: (Int) -> Unit,
    onSelectPassage: (Int) -> Unit,
    onToggleTranslation: () -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onBackToSummary: () -> Unit,
    modifier: Modifier = Modifier
) {
    val question = state.currentQuestion ?: return
    val chosen = state.selectedOptions[question.id]
    val letters = listOf("A", "B", "C", "D")

    Column(
        modifier = modifier
            .verticalScroll(rememberScrollState())
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.xs, bottom = EnglishCoachSpacing.xxxl),
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = "詳解第 ${state.currentQuestionIndex + 1} / ${state.questions.size} 題（${question.part.shortTitle}）",
                style = EnglishCoachTypography.button.copy(fontSize = 14.sp, color = EnglishCoachColors.Purple)
            )
            TextButton(onClick = onBackToSummary) {
                Text("回成績總覽", color = EnglishCoachColors.Purple)
            }
        }

        // Full passage context with Chinese translation toggle unlocked in Review
        val passages = state.currentPassages
        if (passages.isNotEmpty()) {
            ExamPassagesCard(
                passages = passages,
                activeIndex = state.activePassageIndex,
                showTranslation = state.showTranslationInReview,
                allowTranslationToggle = true,
                onSelectPassage = onSelectPassage,
                onToggleTranslation = onToggleTranslation
            )
        }

        // Question & Translation
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
        ) {
            Column(
                modifier = Modifier.padding(EnglishCoachSpacing.lg),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                val resultBadge = when {
                    chosen == null -> "本題未作答・正確答案 (${letters[question.correctAnswer]})"
                    chosen == question.correctAnswer -> "答對！您的選擇：(${letters[chosen]})"
                    else -> "答錯・您的選擇 (${letters[chosen]})，正確答案 (${letters[question.correctAnswer]})"
                }
                val badgeColor = if (chosen == question.correctAnswer) EnglishCoachColors.Green else EnglishCoachColors.Orange
                Text(
                    text = resultBadge,
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, color = badgeColor)
                )
                Text(
                    text = question.prompt,
                    style = EnglishCoachTypography.body.copy(fontSize = 16.sp, fontWeight = FontWeight.SemiBold),
                    color = EnglishCoachColors.TextPrimary
                )
                HorizontalDivider()
                Text(
                    text = "中文題意：${question.promptTranslation}",
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }

        // Detailed Explanation + 4 Option Explanations
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
        ) {
            Column(
                modifier = Modifier.padding(EnglishCoachSpacing.lg),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text(
                    text = "💡 詳細解析",
                    style = EnglishCoachTypography.sectionHeader.copy(fontSize = 15.sp, color = EnglishCoachColors.Purple)
                )
                Text(
                    text = question.explanation,
                    style = EnglishCoachTypography.body.copy(fontSize = 14.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                HorizontalDivider()
                Text(
                    text = "🔍 各選項解析",
                    style = EnglishCoachTypography.sectionHeader.copy(fontSize = 14.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                question.optionExplanations.forEach { exp ->
                    Text(
                        text = exp,
                        style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            OutlinedButton(
                onClick = onPrevious,
                enabled = state.hasPrevious,
                modifier = Modifier.weight(1f),
                shape = EnglishCoachShapes.button
            ) {
                Text("上一題")
            }
            Button(
                onClick = { if (state.hasNext) onNext() else onBackToSummary() },
                modifier = Modifier.weight(1f),
                shape = EnglishCoachShapes.button,
                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
            ) {
                Text(if (state.hasNext) "下一題" else "返回成績總覽")
            }
        }
    }
}

@Composable
private fun ExamPassagesCard(
    passages: List<ReadingPassage>,
    activeIndex: Int,
    showTranslation: Boolean,
    allowTranslationToggle: Boolean,
    onSelectPassage: (Int) -> Unit,
    onToggleTranslation: () -> Unit
) {
    val safeIndex = activeIndex.coerceIn(0, passages.lastIndex)
    val passage = passages[safeIndex]

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.25f))
    ) {
        Column(
            modifier = Modifier.padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (passages.size > 1) "測驗文章（共 ${passages.size} 篇）" else "測驗文章・${passage.typeDisplayName}",
                    style = EnglishCoachTypography.caption.copy(
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                )
                if (allowTranslationToggle) {
                    TextButton(onClick = onToggleTranslation) {
                        Text(
                            text = if (showTranslation) "隱藏中文翻譯" else "顯示全文翻譯",
                            color = EnglishCoachColors.Purple,
                            fontSize = 12.sp
                        )
                    }
                }
            }

            if (passages.size > 1) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    passages.forEachIndexed { idx, p ->
                        val selected = idx == safeIndex
                        Box(
                            modifier = Modifier
                                .clip(EnglishCoachShapes.pill)
                                .background(if (selected) EnglishCoachColors.Purple else EnglishCoachColors.Background)
                                .border(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.35f), EnglishCoachShapes.pill)
                                .clickable(role = Role.Tab) { onSelectPassage(idx) }
                                .padding(horizontal = 10.dp, vertical = 5.dp)
                        ) {
                            Text(
                                text = "文章 ${idx + 1}・${p.typeDisplayName}",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (selected) Color.White else EnglishCoachColors.TextPrimary
                                )
                            )
                        }
                    }
                }
            }

            Text(
                text = passage.title,
                style = EnglishCoachTypography.body.copy(fontSize = 15.sp, fontWeight = FontWeight.Bold),
                color = EnglishCoachColors.TextPrimary
            )
            Text(
                text = passage.body,
                style = EnglishCoachTypography.body.copy(fontSize = 14.sp, lineHeight = 22.sp),
                color = EnglishCoachColors.TextPrimary
            )

            if (allowTranslationToggle && showTranslation && passage.translationZh.isNotBlank()) {
                HorizontalDivider()
                Text(
                    text = "繁體中文翻譯",
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, color = EnglishCoachColors.Purple)
                )
                Text(
                    text = passage.translationZh,
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp, lineHeight = 20.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }
    }
}
