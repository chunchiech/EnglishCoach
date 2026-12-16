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
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.TextButton
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.reading.ReadingDashboardStats
import com.andy.englishcoach.reading.ReadingExamConfig
import com.andy.englishcoach.reading.ReadingHubUiState
import com.andy.englishcoach.reading.ReadingPassageKind
import com.andy.englishcoach.reading.ReadingScreenDestination
import com.andy.englishcoach.reading.ReadingStudyMode
import com.andy.englishcoach.reading.ReadingUnit
import com.andy.englishcoach.reading.ToeicReadingCategory
import com.andy.englishcoach.reading.ToeicReadingViewModel
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Root host for Stage M6 TOEIC Reading Part 5–7 flow:
 * Reading Dashboard -> Part 5 / Part 6 / Part 7 / Wrong Answer Review / Reading Statistics.
 */
@Composable
fun ToeicReadingFlowScreen(
    viewModel: ToeicReadingViewModel,
    onNavigateBackToMain: () -> Unit,
    isPremium: Boolean = false,
    isChristmasSeason: Boolean = false,
    isReadingUnlockedPermanently: Boolean = false,
    onOpenPaywall: (() -> Unit)? = null,
    onOpenChristmasShare: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val destination by viewModel.destination.collectAsState()
    val hubState by viewModel.hubState.collectAsState()
    val practiceState by viewModel.practiceState.collectAsState()
    val examState by viewModel.examState.collectAsState()
    val context = androidx.compose.ui.platform.LocalContext.current
    val tutorialPrefs = androidx.compose.runtime.remember(context) {
        context.getSharedPreferences("englishcoach_reading_tutorial", android.content.Context.MODE_PRIVATE)
    }
    var showTutorial by androidx.compose.runtime.remember {
        androidx.compose.runtime.mutableStateOf(!tutorialPrefs.getBoolean("toeic_reading_tutorial_completed_v1", false))
    }

    LaunchedEffect(Unit) {
        viewModel.refreshDashboard()
    }

    BackHandler(enabled = destination != ReadingScreenDestination.DASHBOARD && destination != ReadingScreenDestination.EXAM_SESSION) {
        viewModel.returnToDashboard()
    }

    when (destination) {
        ReadingScreenDestination.DASHBOARD -> {
            ReadingDashboardContent(
                state = hubState,
                onNavigateBack = onNavigateBackToMain,
                onRetryLoad = { viewModel.refreshDashboard() },
                onStartPart5 = { category ->
                    if (hubState.selectedStudyMode == ReadingStudyMode.EXAM && category == null) {
                        viewModel.startTimedExam(ReadingExamConfig.PART5_TIMED)
                    } else {
                        viewModel.startPart5Practice(categoryFilter = category)
                    }
                },
                onStartPart6Unit = { unitId ->
                    if (hubState.selectedStudyMode == ReadingStudyMode.EXAM) {
                        viewModel.startUnitTimedExam(unitId)
                    } else {
                        viewModel.startPart6Unit(unitId)
                    }
                },
                onStartPart7Unit = { unitId ->
                    if (hubState.selectedStudyMode == ReadingStudyMode.EXAM) {
                        viewModel.startUnitTimedExam(unitId)
                    } else {
                        viewModel.startPart7Unit(unitId)
                    }
                },
                onSelectPart7Filter = { filter -> viewModel.setPart7Filter(filter) },
                onSelectStudyMode = { mode -> viewModel.setStudyMode(mode) },
                onStartTimedExam = { config -> viewModel.startTimedExam(config) },
                onOpenWrongReview = { viewModel.startWrongAnswerReview() },
                onOpenStatistics = { viewModel.openStatistics() },
                onOpenTutorial = { showTutorial = true },
                isPremium = isPremium,
                isChristmasSeason = isChristmasSeason,
                isReadingUnlockedPermanently = isReadingUnlockedPermanently,
                onOpenPaywall = onOpenPaywall,
                onOpenChristmasShare = onOpenChristmasShare,
                modifier = modifier
            )
        }
        ReadingScreenDestination.EXAM_SESSION -> {
            val activeExam = examState
            if (activeExam != null) {
                ReadingExamContent(
                    state = activeExam,
                    onTickTimer = { viewModel.tickExamTimer() },
                    onForegroundResumed = { viewModel.onExamForegroundResumed() },
                    onSelectOption = { viewModel.selectExamOption(it) },
                    onJumpToQuestion = { viewModel.jumpToExamQuestion(it) },
                    onSelectPassage = { viewModel.selectExamPassageTab(it) },
                    onNext = { viewModel.nextExamQuestion() },
                    onPrevious = { viewModel.previousExamQuestion() },
                    onRequestSubmit = { viewModel.requestExamSubmitConfirmation() },
                    onDismissSubmitDialog = { viewModel.dismissExamSubmitConfirmation() },
                    onConfirmSubmit = { viewModel.submitExam(autoSubmitted = false) },
                    onRequestExit = { viewModel.requestExamExitConfirmation() },
                    onDismissExitDialog = { viewModel.dismissExamExitConfirmation() },
                    onConfirmAbandonExit = { viewModel.abandonExamAndReturnToDashboard() },
                    onOpenDetailedReview = { viewModel.openExamDetailedReview(it) },
                    onCloseDetailedReview = { viewModel.closeExamDetailedReview() },
                    onToggleReviewTranslation = { viewModel.toggleExamReviewTranslation() },
                    onReturnToDashboard = { viewModel.returnToDashboard() },
                    modifier = modifier
                )
            }
        }
        ReadingScreenDestination.STATISTICS -> {
            ReadingStatisticsContent(
                stats = hubState.stats,
                onNavigateBack = { viewModel.returnToDashboard() },
                onStartWrongReview = { viewModel.startWrongAnswerReview() },
                modifier = modifier
            )
        }
        ReadingScreenDestination.PART5_PRACTICE,
        ReadingScreenDestination.PART6_PRACTICE,
        ReadingScreenDestination.PART7_PRACTICE,
        ReadingScreenDestination.WRONG_REVIEW -> {
            ReadingPracticeContent(
                state = practiceState,
                onNavigateBack = { viewModel.returnToDashboard() },
                onSelectPassage = { viewModel.selectPassageTab(it) },
                onToggleTranslation = { viewModel.toggleTranslation() },
                onJumpToQuestion = { viewModel.jumpToQuestion(it) },
                onSelectOption = { viewModel.selectOption(it) },
                onSubmitAnswer = { viewModel.submitCurrentAnswer() },
                onAddToWrongReview = { viewModel.addCurrentQuestionToWrongReview() },
                onNext = { viewModel.nextQuestion() },
                onPrevious = { viewModel.previousQuestion() },
                onFinish = { viewModel.completePracticeSession() },
                onReturnToDashboard = { viewModel.returnToDashboard() },
                modifier = modifier
            )
        }
    }

    if (showTutorial) {
        ToeicReadingTutorialDialog(
            onDismiss = {
                tutorialPrefs.edit().putBoolean("toeic_reading_tutorial_completed_v1", true).apply()
                showTutorial = false
            }
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun ReadingDashboardContent(
    state: ReadingHubUiState,
    onNavigateBack: () -> Unit,
    onRetryLoad: () -> Unit,
    onStartPart5: (ToeicReadingCategory?) -> Unit,
    onStartPart6Unit: (String) -> Unit,
    onStartPart7Unit: (String) -> Unit,
    onSelectPart7Filter: (ReadingPassageKind?) -> Unit,
    onOpenWrongReview: () -> Unit,
    onOpenStatistics: () -> Unit,
    onOpenTutorial: () -> Unit = {},
    onSelectStudyMode: (ReadingStudyMode) -> Unit = {},
    onStartTimedExam: (ReadingExamConfig) -> Unit = {},
    isPremium: Boolean = false,
    isChristmasSeason: Boolean = false,
    isReadingUnlockedPermanently: Boolean = false,
    onOpenPaywall: (() -> Unit)? = null,
    onOpenChristmasShare: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            CenterAlignedTopAppBar(
                title = {
                    Text(
                        text = "英文閱讀測驗",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        TextButton(
                            onClick = onNavigateBack,
                            modifier = Modifier.semantics { contentDescription = "返回" }
                        ) {
                            Text("關閉", color = EnglishCoachColors.Purple, fontWeight = FontWeight.SemiBold)
                        }
                        if (!state.isLoading && !state.isEmpty && state.errorMessage == null) {
                            TextButton(onClick = onOpenTutorial) {
                                Text(
                                    text = "導讀",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 13.sp,
                                        fontWeight = FontWeight.SemiBold,
                                        color = EnglishCoachColors.Purple
                                    )
                                )
                            }
                        }
                    }
                },
                actions = {
                    if (!state.isLoading && !state.isEmpty && state.errorMessage == null) {
                        if (!isPremium && onOpenPaywall != null) {
                            TextButton(onClick = onOpenPaywall) {
                                Text(
                                    text = "PRO",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 13.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = EnglishCoachColors.Purple
                                    )
                                )
                            }
                        }
                        OutlinedButton(
                            onClick = onOpenStatistics,
                            modifier = Modifier.padding(end = 8.dp),
                            shape = EnglishCoachShapes.pill,
                            border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.5f))
                        ) {
                            Text(
                                text = "統計",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = EnglishCoachColors.Purple
                                )
                            )
                        }
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(containerColor = EnglishCoachColors.Background)
            )
        }
    ) { innerPadding ->
        when {
            state.isLoading -> {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding),
                    contentAlignment = Alignment.Center
                ) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        CircularProgressIndicator(color = EnglishCoachColors.Purple)
                        Text(
                            text = "載入閱讀題庫中…",
                            style = EnglishCoachTypography.caption,
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }
            }
            state.errorMessage != null -> {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .padding(EnglishCoachSpacing.xl),
                    contentAlignment = Alignment.Center
                ) {
                    Card(
                        shape = EnglishCoachShapes.card,
                        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                        border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.4f))
                    ) {
                        Column(
                            modifier = Modifier.padding(EnglishCoachSpacing.xl),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Text(
                                text = "閱讀題庫載入失敗",
                                style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
                                color = EnglishCoachColors.Orange
                            )
                            Text(
                                text = state.errorMessage,
                                style = EnglishCoachTypography.caption,
                                color = EnglishCoachColors.TextSecondary,
                                textAlign = TextAlign.Center
                            )
                            Button(
                                onClick = onRetryLoad,
                                shape = EnglishCoachShapes.button,
                                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                            ) {
                                Text("重新載入")
                            }
                        }
                    }
                }
            }
            state.isEmpty -> {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .padding(EnglishCoachSpacing.xl),
                    contentAlignment = Alignment.Center
                ) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Text(
                            text = "目前尚無可用的閱讀題庫",
                            style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
                            color = EnglishCoachColors.TextPrimary
                        )
                        Text(
                            text = "請確認題庫檔案完整或稍後重試。",
                            style = EnglishCoachTypography.caption,
                            color = EnglishCoachColors.TextSecondary
                        )
                        OutlinedButton(onClick = onRetryLoad, shape = EnglishCoachShapes.button) {
                            Text("重新整理", color = EnglishCoachColors.Purple)
                        }
                    }
                }
            }
            else -> {
                val stats = state.stats
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .verticalScroll(rememberScrollState())
                        .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                        .padding(top = EnglishCoachSpacing.sm, bottom = EnglishCoachSpacing.xxxl),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
                ) {
                    // Hero Banner (iOS TOEICReadingHomeView headerBanner parity)
                    val totalBankQuestions = state.bank.part5Questions.size +
                        state.bank.part6Units.sumOf { it.questions.size } +
                        state.bank.part7Units.sumOf { it.questions.size }
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(EnglishCoachShapes.card)
                            .background(EnglishCoachGradients.purpleBlue)
                            .padding(EnglishCoachSpacing.lg)
                    ) {
                        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(Color.White.copy(alpha = 0.2f))
                                        .padding(horizontal = 10.dp, vertical = 4.dp)
                                ) {
                                    Text(
                                        text = "TOEIC Reading",
                                        style = EnglishCoachTypography.caption.copy(
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold
                                        ),
                                        color = Color.White
                                    )
                                }
                                Text(
                                    text = "共 $totalBankQuestions 題完整架構",
                                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                                    color = Color.White.copy(alpha = 0.9f)
                                )
                            }
                            Text(
                                text = "全真閱讀題庫訓練",
                                style = EnglishCoachTypography.screenTitle.copy(
                                    fontSize = 20.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = Color.White
                            )
                            Text(
                                text = "涵蓋句子填空、段落克漏字與單／雙／三篇商務閱讀理解，所有題目均為原創 TOEIC 風格練習題（非 ETS 官方考題）。",
                                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                                color = Color.White.copy(alpha = 0.9f)
                            )
                        }
                    }

                    // Version Information Card (iOS TOEICVersionHeaderBadgeView parity)
                    ToeicVersionHeaderBadgeCard(isPremium = isPremium)

                    // Christmas Campaign Card (iOS ChristmasGiftHeroCardView parity)
                    if (isChristmasSeason) {
                        ChristmasReadingCampaignCard(
                            isUnlockedPermanently = isReadingUnlockedPermanently,
                            onTapShareUnlock = { onOpenChristmasShare?.invoke() },
                            onStartPractice = { onStartPart5(null) }
                        )
                    }

                    // Live Reading Stats & Wrong Review Shortcut
                    if (stats != null) {
                        ReadingOverviewStatsCard(
                            stats = stats,
                            onOpenStatistics = onOpenStatistics,
                            onOpenWrongReview = onOpenWrongReview
                        )
                    }

                    // Stage M8-D: Study Mode Switcher (Practice vs Timed Exam) + Quick Timed Exam Card
                    ReadingModeAndExamCard(
                        selectedMode = state.selectedStudyMode,
                        onSelectMode = onSelectStudyMode,
                        onStartTimedExam = onStartTimedExam
                    )

                    // 1. Part 5 Section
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
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = "Part 5 句子填空",
                                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
                                        color = EnglishCoachColors.TextPrimary
                                    )
                                    Text(
                                        text = "共 ${state.bank.part5Questions.size} 題・已練習 ${stats?.part5Stats?.practicedQuestionCount ?: 0} 題",
                                        style = EnglishCoachTypography.caption,
                                        color = EnglishCoachColors.TextSecondary
                                    )
                                }
                                Button(
                                    onClick = { onStartPart5(null) },
                                    shape = EnglishCoachShapes.pill,
                                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                                ) {
                                    Text("開始 Part 5", fontSize = 13.sp)
                                }
                            }

                            FlowRow(
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                                verticalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                val quickCategories = listOf(
                                    ToeicReadingCategory.PART_OF_SPEECH,
                                    ToeicReadingCategory.VERB_TENSE_VOICE,
                                    ToeicReadingCategory.SUBJECT_VERB_AGREEMENT,
                                    ToeicReadingCategory.PREP_CONJ,
                                    ToeicReadingCategory.PRONOUNS,
                                    ToeicReadingCategory.BUSINESS_VOCAB
                                )
                                quickCategories.forEach { cat ->
                                    val count = state.bank.part5Questions.count { it.category == cat }
                                    if (count > 0) {
                                        Box(
                                            modifier = Modifier
                                                .clip(EnglishCoachShapes.pill)
                                                .background(EnglishCoachColors.Purple.copy(alpha = 0.09f))
                                                .clickable(role = Role.Button) { onStartPart5(cat) }
                                                .padding(horizontal = 10.dp, vertical = 5.dp)
                                        ) {
                                            Text(
                                                text = "${cat.displayName} ($count)",
                                                style = EnglishCoachTypography.caption.copy(
                                                    fontSize = 11.sp,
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

                    // 2. Part 6 Section
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text(
                            text = "Part 6 段落填空（${state.bank.part6Units.size} 篇・共 ${state.bank.part6Units.sumOf { it.questions.size }} 題）",
                            style = EnglishCoachTypography.sectionHeader.copy(fontSize = 16.sp),
                            color = EnglishCoachColors.TextPrimary
                        )
                        state.bank.part6Units.forEachIndexed { idx, unit ->
                            ReadingUnitEntryCard(
                                indexLabel = "Part 6 #${idx + 1}",
                                unit = unit,
                                onClick = { onStartPart6Unit(unit.id) }
                            )
                        }
                    }

                    // 3. Part 7 Section
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text(
                            text = "Part 7 閱讀理解（${state.bank.part7Units.size} 組・共 ${state.bank.part7Units.sumOf { it.questions.size }} 題）",
                            style = EnglishCoachTypography.sectionHeader.copy(fontSize = 16.sp),
                            color = EnglishCoachColors.TextPrimary
                        )

                        // Single / Double / Triple Filter Chips
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Part7FilterChip(
                                label = "全部 (${state.bank.part7Units.size})",
                                selected = state.selectedPart7Filter == null,
                                onClick = { onSelectPart7Filter(null) }
                            )
                            Part7FilterChip(
                                label = "單篇 (${state.bank.part7Units.count { it.passageKind == ReadingPassageKind.SINGLE }})",
                                selected = state.selectedPart7Filter == ReadingPassageKind.SINGLE,
                                onClick = { onSelectPart7Filter(ReadingPassageKind.SINGLE) }
                            )
                            Part7FilterChip(
                                label = "雙篇 (${state.bank.part7Units.count { it.passageKind == ReadingPassageKind.DOUBLE }})",
                                selected = state.selectedPart7Filter == ReadingPassageKind.DOUBLE,
                                onClick = { onSelectPart7Filter(ReadingPassageKind.DOUBLE) }
                            )
                            Part7FilterChip(
                                label = "三篇 (${state.bank.part7Units.count { it.passageKind == ReadingPassageKind.TRIPLE }})",
                                selected = state.selectedPart7Filter == ReadingPassageKind.TRIPLE,
                                onClick = { onSelectPart7Filter(ReadingPassageKind.TRIPLE) }
                            )
                        }

                        state.filteredPart7Units.forEachIndexed { idx, unit ->
                            ReadingUnitEntryCard(
                                indexLabel = "${unit.passageKind.displayLabel} #${idx + 1}",
                                unit = unit,
                                onClick = { onStartPart7Unit(unit.id) }
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun ReadingOverviewStatsCard(
    stats: ReadingDashboardStats,
    onOpenStatistics: () -> Unit,
    onOpenWrongReview: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                StatMetricItem("總答題", "${stats.totalAnsweredCount} 題", Modifier.weight(1f))
                StatMetricItem(
                    "整體正確率",
                    if (stats.totalAnsweredCount > 0) "${stats.overallAccuracyPercentage}%" else "--",
                    Modifier.weight(1f)
                )
                StatMetricItem("待複習錯題", "${stats.wrongQuestionIds.size} 題", Modifier.weight(1f))
            }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                StatMetricItem("Part 5 完成", "${stats.part5Stats.practicedQuestionCount} 題", Modifier.weight(1f))
                StatMetricItem("Part 6 完成", "${stats.part6Stats.practicedQuestionCount} 題", Modifier.weight(1f))
                StatMetricItem("Part 7 完成", "${stats.part7Stats.practicedQuestionCount} 題", Modifier.weight(1f))
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                OutlinedButton(
                    onClick = onOpenWrongReview,
                    enabled = stats.wrongQuestionIds.isNotEmpty(),
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button,
                    border = BorderStroke(
                        1.dp,
                        if (stats.wrongQuestionIds.isNotEmpty()) EnglishCoachColors.Orange else EnglishCoachColors.CardBorder
                    )
                ) {
                    Text(
                        text = if (stats.wrongQuestionIds.isNotEmpty()) "錯題複習 (${stats.wrongQuestionIds.size})" else "尚無錯題",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = if (stats.wrongQuestionIds.isNotEmpty()) EnglishCoachColors.Orange else EnglishCoachColors.TextSecondary
                        )
                    )
                }

                OutlinedButton(
                    onClick = onOpenStatistics,
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button,
                    border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.6f))
                ) {
                    Text(
                        text = "完整統計與弱點",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }
        }
    }
}

@Composable
private fun StatMetricItem(label: String, value: String, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(2.dp)
    ) {
        Text(
            text = value,
            style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp, color = EnglishCoachColors.Purple)
        )
        Text(
            text = label,
            style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
            color = EnglishCoachColors.TextSecondary
        )
    }
}

@Composable
private fun Part7FilterChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .clip(EnglishCoachShapes.pill)
            .background(if (selected) EnglishCoachColors.Purple else EnglishCoachColors.Surface)
            .border(
                1.dp,
                if (selected) EnglishCoachColors.Purple else EnglishCoachColors.CardBorder,
                EnglishCoachShapes.pill
            )
            .clickable(role = Role.Tab, onClick = onClick)
            .padding(horizontal = 10.dp, vertical = 6.dp)
    ) {
        Text(
            text = label,
            style = EnglishCoachTypography.caption.copy(
                fontSize = 11.sp,
                fontWeight = FontWeight.Bold,
                color = if (selected) Color.White else EnglishCoachColors.TextPrimary
            )
        )
    }
}

@Composable
private fun ReadingUnitEntryCard(
    indexLabel: String,
    unit: ReadingUnit,
    onClick: () -> Unit
) {
    val typeSummary = unit.passages.joinToString(" + ") { it.typeDisplayName }
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onClick),
        shape = EnglishCoachShapes.secondaryCard,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(1.dp, EnglishCoachColors.Border.copy(alpha = 0.5f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Description,
                    contentDescription = null,
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(20.dp)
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
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(4.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.14f))
                            .padding(horizontal = 6.dp, vertical = 2.dp)
                    ) {
                        Text(
                            text = indexLabel,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                    Text(
                        text = "${unit.questions.size} 題",
                        style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
                Text(
                    text = unit.title,
                    style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.SemiBold, fontSize = 14.sp),
                    color = EnglishCoachColors.TextPrimary,
                    maxLines = 2
                )
                Text(
                    text = typeSummary,
                    style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }

            Icon(
                imageVector = EnglishCoachIcons.ChevronRight,
                contentDescription = null,
                tint = EnglishCoachColors.TextSecondary,
                modifier = Modifier.size(16.dp)
            )
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ReadingStatisticsContent(
    stats: ReadingDashboardStats?,
    onNavigateBack: () -> Unit,
    onStartWrongReview: () -> Unit,
    modifier: Modifier = Modifier
) {
    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = "閱讀學習統計",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(
                            imageVector = EnglishCoachIcons.ArrowBack,
                            contentDescription = "返回",
                            tint = EnglishCoachColors.TextPrimary
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = EnglishCoachColors.Background)
            )
        }
    ) { innerPadding ->
        if (stats == null) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentAlignment = Alignment.Center
            ) {
                Text("尚無統計資料", color = EnglishCoachColors.TextSecondary)
            }
            return@Scaffold
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                .padding(top = EnglishCoachSpacing.sm, bottom = EnglishCoachSpacing.xxxl),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            // Overall card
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
                        text = "整體閱讀表現",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.Purple
                    )
                    Row(modifier = Modifier.fillMaxWidth()) {
                        StatMetricItem("總答題數", "${stats.totalAnsweredCount}", Modifier.weight(1f))
                        StatMetricItem("答對題數", "${stats.totalCorrectCount}", Modifier.weight(1f))
                        StatMetricItem(
                            "整體正確率",
                            if (stats.totalAnsweredCount > 0) "${stats.overallAccuracyPercentage}%" else "--",
                            Modifier.weight(1f)
                        )
                    }
                }
            }

            // Per-Part Breakdown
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
                        text = "各 Part 練習進度與正確率",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                    PartStatRow(
                        title = "Part 5 句子填空",
                        progress = "已練習 ${stats.part5Stats.practicedQuestionCount} / ${stats.part5Stats.totalQuestionCount} 題",
                        accuracy = if (stats.part5Stats.practicedQuestionCount > 0) "${stats.part5Stats.accuracyPercentage}%" else "--"
                    )
                    HorizontalDivider(color = EnglishCoachColors.CardBorder.copy(alpha = 0.5f))
                    PartStatRow(
                        title = "Part 6 段落填空",
                        progress = "已完成 ${stats.part6Stats.completedUnitCount} / ${stats.part6Stats.totalUnitCount} 篇文章",
                        accuracy = if (stats.part6Stats.practicedQuestionCount > 0) "${stats.part6Stats.accuracyPercentage}%" else "--"
                    )
                    HorizontalDivider(color = EnglishCoachColors.CardBorder.copy(alpha = 0.5f))
                    PartStatRow(
                        title = "Part 7 閱讀理解",
                        progress = "已完成 ${stats.part7Stats.completedUnitCount} / ${stats.part7Stats.totalUnitCount} 組閱讀",
                        accuracy = if (stats.part7Stats.practicedQuestionCount > 0) "${stats.part7Stats.accuracyPercentage}%" else "--"
                    )
                }
            }

            // Part 7 Single / Double / Triple Breakdown (iOS TOEICReadingStatisticsView parity)
            if (stats.part7SetStats.isNotEmpty()) {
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
                            text = "Part 7 題組類型表現",
                            style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                            color = EnglishCoachColors.TextPrimary
                        )
                        Row(modifier = Modifier.fillMaxWidth()) {
                            stats.part7SetStats.forEach { setStat ->
                                StatMetricItem(
                                    label = "${setStat.kind.displayLabel} (${setStat.practicedCount}/${setStat.totalCount})",
                                    value = if (setStat.practicedCount > 0) "${setStat.accuracyPercentage}%" else "--",
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }
            }

            // Weak Categories
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.card,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
            ) {
                Column(
                    modifier = Modifier.padding(EnglishCoachSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = "常錯考點分析",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                    if (stats.weakCategories.isEmpty()) {
                        Text(
                            text = "目前尚無常錯考點紀錄，完成練習後將自動分析弱點。",
                            style = EnglishCoachTypography.caption,
                            color = EnglishCoachColors.TextSecondary
                        )
                    } else {
                        stats.weakCategories.forEachIndexed { idx, weak ->
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = "#${idx + 1}  ${weak.category.displayName}",
                                    style = EnglishCoachTypography.bodyMedium.copy(fontSize = 14.sp),
                                    color = EnglishCoachColors.TextPrimary
                                )
                                Text(
                                    text = "錯 ${weak.wrongCount} 次・正確率 ${weak.accuracyPercentage}%",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontWeight = FontWeight.Bold,
                                        color = EnglishCoachColors.Orange
                                    )
                                )
                            }
                        }
                    }

                    if (stats.wrongQuestionIds.isNotEmpty()) {
                        Spacer(modifier = Modifier.height(4.dp))
                        Button(
                            onClick = onStartWrongReview,
                            modifier = Modifier.fillMaxWidth(),
                            shape = EnglishCoachShapes.button,
                            colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                        ) {
                            Text("立即複習 ${stats.wrongQuestionIds.size} 題待加強錯題")
                        }
                    }
                }
            }

            // Recent Practice History
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.card,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface)
            ) {
                Column(
                    modifier = Modifier.padding(EnglishCoachSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = "最近練習紀錄",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                    if (stats.recentSessions.isEmpty()) {
                        Text(
                            text = "尚無已完成之閱讀練習紀錄。",
                            style = EnglishCoachTypography.caption,
                            color = EnglishCoachColors.TextSecondary
                        )
                    } else {
                        val dateFormatter = java.text.SimpleDateFormat("MM/dd HH:mm", java.util.Locale.US)
                        stats.recentSessions.forEach { session ->
                            val timeLabel = if (session.timestampMs > 0L) {
                                dateFormatter.format(java.util.Date(session.timestampMs))
                            } else ""
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = session.unitTitle,
                                        style = EnglishCoachTypography.bodyMedium.copy(fontSize = 13.sp),
                                        color = EnglishCoachColors.TextPrimary,
                                        maxLines = 1
                                    )
                                    Text(
                                        text = listOfNotNull(
                                            session.modeDisplayLabel,
                                            "${session.part.shortTitle}・答對 ${session.correctCount}/${session.totalCount}",
                                            timeLabel.ifBlank { null }
                                        ).joinToString(" · "),
                                        style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                                        color = EnglishCoachColors.TextSecondary
                                    )
                                }
                                Text(
                                    text = "${session.accuracyPercentage}%",
                                    style = EnglishCoachTypography.button.copy(color = EnglishCoachColors.Purple)
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun PartStatRow(title: String, progress: String, accuracy: String) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column {
            Text(
                text = title,
                style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.SemiBold, fontSize = 14.sp),
                color = EnglishCoachColors.TextPrimary
            )
            Text(
                text = progress,
                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                color = EnglishCoachColors.TextSecondary
            )
        }
        Text(
            text = accuracy,
            style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp, color = EnglishCoachColors.Purple)
        )
    }
}

@Composable
private fun ReadingModeAndExamCard(
    selectedMode: ReadingStudyMode,
    onSelectMode: (ReadingStudyMode) -> Unit,
    onStartTimedExam: (ReadingExamConfig) -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(
            width = 1.dp,
            color = if (selectedMode == ReadingStudyMode.EXAM) {
                EnglishCoachColors.Purple.copy(alpha = 0.55f)
            } else {
                EnglishCoachColors.Purple.copy(alpha = 0.2f)
            }
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(
                text = "作答模式切換",
                style = EnglishCoachTypography.sectionHeader.copy(fontSize = 15.sp),
                color = EnglishCoachColors.TextPrimary
            )
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                ReadingStudyMode.entries.forEach { mode ->
                    val isSelected = mode == selectedMode
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(
                                if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.Background
                            )
                            .border(
                                width = 1.dp,
                                color = if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary.copy(alpha = 0.3f),
                                shape = RoundedCornerShape(12.dp)
                            )
                            .clickable(role = Role.Tab) { onSelectMode(mode) }
                            .padding(horizontal = 10.dp, vertical = 10.dp)
                    ) {
                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                text = mode.displayLabel,
                                style = EnglishCoachTypography.button.copy(
                                    fontSize = 14.sp,
                                    color = if (isSelected) Color.White else EnglishCoachColors.TextPrimary
                                )
                            )
                            Text(
                                text = mode.subtitle,
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 11.sp,
                                    color = if (isSelected) Color.White.copy(alpha = 0.9f) else EnglishCoachColors.TextSecondary
                                ),
                                textAlign = TextAlign.Center
                            )
                        }
                    }
                }
            }

            if (selectedMode == ReadingStudyMode.EXAM) {
                Button(
                    onClick = { onStartTimedExam(ReadingExamConfig.QUICK_MIXED) },
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("開始綜合限時模擬測驗（Part 5–7・15 分鐘）")
                }
            }
        }
    }
}

@Composable
private fun ToeicReadingTutorialDialog(
    onDismiss: () -> Unit
) {
    val steps = listOf(
        "1. 100 題擬真閱讀題庫" to "涵蓋 TOEIC Part 5 句子填空、Part 6 段落克漏字與 Part 7 單/雙/三篇閱讀理解，完全免費開放。",
        "2. Part 5 文法分類" to "可依詞性、時態語態、主謂一致、介系詞/連接詞、代名詞與商務字彙針對弱點加強。",
        "3. Part 6 空格定位" to "閱讀文章時會自動標示目前作答的空格位置，並支援句子插入題型練習。",
        "4. Part 7 多篇閱讀" to "雙篇與三篇文章提供獨立分頁切換，可隨時展開或收合全文繁體中文翻譯。",
        "5. 雙模式切換" to "支援「練習模式（即時詳解）」與「限時模擬測驗（倒數計時與自動交卷）」。",
        "6. 錯題自動追蹤" to "答錯或手動標記的題目會進入專屬閱讀錯題佇列，答對後自動移出。",
        "7. 閱讀弱點統計" to "右上角「閱讀統計」會整理各 Part 正確率、前 8 大弱點分類與近期測驗紀錄。"
    )
    var stepIndex by androidx.compose.runtime.remember { androidx.compose.runtime.mutableIntStateOf(0) }
    val (title, body) = steps[stepIndex]

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Text(
                text = "TOEIC 閱讀導讀 (${stepIndex + 1}/7)",
                style = EnglishCoachTypography.sectionHeader.copy(fontWeight = FontWeight.Bold)
            )
        },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(title, style = EnglishCoachTypography.button.copy(color = EnglishCoachColors.Purple))
                Text(body, style = EnglishCoachTypography.body)
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    if (stepIndex < steps.lastIndex) stepIndex++ else onDismiss()
                },
                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
            ) {
                Text(if (stepIndex < steps.lastIndex) "下一步" else "開始閱讀練習", color = Color.White)
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("略過")
            }
        }
    )
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ToeicVersionHeaderBadgeCard(
    isPremium: Boolean
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.18f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .padding(horizontal = 10.dp, vertical = 4.dp)
                ) {
                    Text(
                        text = "2026 年 12 月版本",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Green.copy(alpha = 0.12f))
                        .padding(horizontal = 8.dp, vertical = 4.dp)
                ) {
                    Text(
                        text = "● 持續更新中",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.Green
                    )
                }
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Indigo.copy(alpha = 0.12f))
                        .padding(horizontal = 8.dp, vertical = 4.dp)
                ) {
                    Text(
                        text = "內容持續擴充",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.Indigo
                    )
                }
            }

            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                listOf("TOEIC Vocabulary", "TOEIC Listening", "TOEIC Reading").forEach { pillar ->
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(EnglishCoachColors.Background)
                            .padding(horizontal = 8.dp, vertical = 3.dp)
                    ) {
                        Text(
                            text = pillar,
                            style = EnglishCoachTypography.caption.copy(fontSize = 11.sp, fontWeight = FontWeight.Bold),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }
            }

            Text(
                text = "我們持續擴充原創多益單字、聽力與閱讀題庫，確保每次更新都帶來更貼近實戰的練習體驗。",
                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                color = EnglishCoachColors.TextSecondary
            )

            Text(
                text = if (isPremium) "✨ PRO 會員已解鎖全站持續更新內容" else "✨ PRO 不只是解鎖現在，更是享受持續更新",
                style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                color = EnglishCoachColors.Orange
            )
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ChristmasReadingCampaignCard(
    isUnlockedPermanently: Boolean,
    onTapShareUnlock: () -> Unit,
    onStartPractice: () -> Unit
) {
    val christmasRed = Color(0xFFDB2933)
    val pineGreen = Color(0xFF1A803D)
    val champagneGold = Color(0xFFF2C747)
    val deepHolidayPurple = Color(0xFF471A75)

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(22.dp),
        border = BorderStroke(1.5.dp, champagneGold.copy(alpha = 0.85f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 4.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(
                    Brush.linearGradient(
                        listOf(deepHolidayPurple, Color(0xFF2E1459), Color(0xFF1F3829))
                    )
                )
                .padding(18.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(if (isUnlockedPermanently) pineGreen else christmasRed)
                        .padding(horizontal = 10.dp, vertical = 4.dp)
                ) {
                    Text(
                        text = if (isUnlockedPermanently) "🎉 聖誕禮物已解鎖" else com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_BADGE,
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.ExtraBold),
                        color = Color.White
                    )
                }
                Text(
                    text = com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_PERIOD,
                    style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                    color = champagneGold
                )
            }

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                androidx.compose.foundation.Image(
                    painter = androidx.compose.ui.res.painterResource(id = com.andy.englishcoach.R.drawable.purple_parrot),
                    contentDescription = "聖誕波波",
                    modifier = Modifier
                        .size(64.dp)
                        .clip(CircleShape)
                )
                Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        text = if (isUnlockedPermanently) "100 題多益擬真閱讀永久開放！" else com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_MAIN_TITLE,
                        style = EnglishCoachTypography.button.copy(fontSize = 16.sp, fontWeight = FontWeight.Bold),
                        color = Color.White
                    )
                    Text(
                        text = if (isUnlockedPermanently) "Part 5～7 擬真閱讀測驗・全程零廣告" else com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_SUBTITLE,
                        style = EnglishCoachTypography.caption,
                        color = Color.White.copy(alpha = 0.88f)
                    )
                }
            }

            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                listOf(
                    com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_HIGHLIGHT_QUESTIONS,
                    com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_HIGHLIGHT_INSTANT_UNLOCK,
                    com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_HIGHLIGHT_PERMANENT,
                    com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_HIGHLIGHT_AD_FREE
                ).forEach { badge ->
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(8.dp))
                            .background(Color.White.copy(alpha = 0.14f))
                            .padding(horizontal = 8.dp, vertical = 4.dp)
                    ) {
                        Text(
                            text = "✓ $badge",
                            style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                            color = Color.White
                        )
                    }
                }
            }

            Button(
                onClick = if (isUnlockedPermanently) onStartPractice else onTapShareUnlock,
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.button,
                colors = ButtonDefaults.buttonColors(
                    containerColor = champagneGold,
                    contentColor = Color(0xFF1C1C1E)
                )
            ) {
                Text(
                    text = if (isUnlockedPermanently) "繼續閱讀練習" else com.andy.englishcoach.christmas.ChristmasThemeManager.HERO_CAMPAIGN_CTA,
                    style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.ExtraBold)
                )
            }

            Text(
                text = "※ 聖誕分享禮遇為永久解鎖 100 題擬真閱讀題庫；符合 PRO 權益之未來新增內容屬 PRO 會員權益。",
                style = EnglishCoachTypography.caption.copy(fontSize = 10.5.sp),
                color = Color.White.copy(alpha = 0.72f)
            )
        }
    }
}
