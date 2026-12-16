package com.andy.englishcoach.ui.toeic

import android.app.Activity
import com.andy.englishcoach.R
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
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
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.andy.englishcoach.audio.ToeicAudioPlaybackState
import com.andy.englishcoach.audio.ToeicPlaybackStatus
import com.andy.englishcoach.audio.ToeicScriptSentence
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * TOEIC Listening Practice Screen.
 *
 * Implements interactive practice for Part 1 ~ Part 4:
 * - Part 1: Photograph rendering with drawable fallback, audio playback, 4 options.
 * - Part 2: Question audio playback, 3 options (A, B, C).
 * - Part 3 & 4: Shared conversation/talk context & audio, sub-question navigation without quota deduction, 4 options.
 * - Audio controls: Play/pause, speed toggle (0.8x / 1.0x / 1.2x), TTS fallback indication.
 * - Verification: answer validation, clue, script translation, option-by-option explanation.
 * - Quota management & paywall interception.
 */
@Composable
fun ToeicPracticeScreen(
    viewModel: ToeicPracticeViewModel,
    onNavigateBack: () -> Unit,
    onOpenPaywall: () -> Unit,
    modifier: Modifier = Modifier
) {
    val state by viewModel.uiState.collectAsState()
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val scrollState = rememberScrollState()

    androidx.compose.runtime.LaunchedEffect(viewModel) {
        viewModel.authorizeToeic()
    }

    DisposableEffect(viewModel) {
        onDispose {
            viewModel.revokeToeic()
            viewModel.stopAudio()
        }
    }

    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_START -> viewModel.authorizeToeic()
                Lifecycle.Event.ON_STOP -> {
                    viewModel.revokeToeic()
                    viewModel.stopAudio()
                }
                else -> Unit
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
        }
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            PracticeTopBar(
                part = state.part,
                isPremium = state.isPremium,
                remainingQuota = state.remainingQuota,
                onNavigateBack = {
                    viewModel.stopAudio()
                    onNavigateBack()
                },
                onOpenPaywall = onOpenPaywall
            )
        }
    ) { innerPadding ->
        if (state.isLoading) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator(color = EnglishCoachColors.Purple)
            }
        } else if (state.items.isEmpty()) {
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
                    Text(
                        text = "目前尚無此題型題目",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                    Button(onClick = onNavigateBack) {
                        Text("返回聽力練習")
                    }
                }
            }
        } else {
            val item = state.currentItem
            val question = state.currentQuestion
            val currentSentences = remember(state.part, item?.material?.id, question?.id) {
                state.currentSentences
            }

            if (item != null && question != null) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .verticalScroll(scrollState)
                        .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                        .padding(bottom = EnglishCoachSpacing.xxxl),
                    verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
                ) {
                    // 1. Status & Progress bar
                    StatusBar(
                        currentIndex = state.currentIndex,
                        totalCount = state.totalCount,
                        groupCurrentIndex = item.questionIndexInGroup,
                        groupTotal = item.totalInGroup,
                        isGrouped = state.part == ToeicPart.PART3 || state.part == ToeicPart.PART4,
                        scoreCorrect = state.scoreCorrectCount,
                        scoreAnswered = state.scoreTotalAnswered
                    )

                    // 2. Question Presentation Card
                    QuestionPresentationCard(
                        part = state.part,
                        item = item,
                        question = question,
                        sentences = currentSentences,
                        playbackState = state.playbackState,
                        onToggleSentence = { viewModel.toggleSentencePlayback(it) },
                        onReplaySentence = { viewModel.replaySentence(it) }
                    )

                    // 3. Audio Player Bar
                    AudioPlayerBar(
                        playbackState = state.playbackState,
                        onTogglePlay = { viewModel.toggleAudioPlayback() },
                        onReplayFromStart = { viewModel.replayFromStart() },
                        onSpeedSelected = { viewModel.setPlaybackSpeed(it) }
                    )

                    // 4. Options List
                    OptionsSection(
                        part = state.part,
                        question = question,
                        selectedOption = state.selectedOption,
                        isSubmitted = state.isAnswerSubmitted,
                        onOptionSelected = { viewModel.selectOption(it) }
                    )

                    // 5. Post-submission Detailed Explanation Card
                    if (state.isAnswerSubmitted) {
                        ExplanationCard(
                            part = state.part,
                            question = question,
                            materialScriptTranslation = item.material?.scriptTranslation,
                            sentences = currentSentences,
                            playbackState = state.playbackState,
                            onToggleSentence = { viewModel.toggleSentencePlayback(it) },
                            onReplaySentence = { viewModel.replaySentence(it) }
                        )
                    }

                    // 6. Action Button Bar
                    ActionBar(
                        isSubmitted = state.isAnswerSubmitted,
                        selectedOption = state.selectedOption,
                        hasNext = state.hasNext,
                        hasPrevious = state.hasPrevious,
                        onSubmit = { viewModel.submitAnswer() },
                        onNext = { viewModel.nextQuestion() },
                        onPrevious = { viewModel.previousQuestion() },
                        onFinish = { viewModel.finishPracticeSession() }
                    )
                }
            }
        }

        // Quota Dialog
        if (state.showQuotaExhaustedDialog) {
            ToeicQuotaExhaustedDialog(
                part = state.part,
                onWatchAd = {
                    val activity = context as? Activity
                    if (activity != null) {
                        viewModel.watchRewardedAd(activity)
                    } else {
                        viewModel.dismissQuotaDialog()
                    }
                },
                onOpenPaywall = {
                    viewModel.dismissQuotaDialog()
                    onOpenPaywall()
                },
                onDismiss = {
                    viewModel.dismissQuotaDialog()
                }
            )
        }

        // Completion Dialog
        if (state.isCompleted) {
            SessionCompletedDialog(
                part = state.part,
                scoreCorrect = state.scoreCorrectCount,
                scoreTotal = state.scoreTotalAnswered,
                onDismiss = {
                    viewModel.stopAudio()
                    onNavigateBack()
                }
            )
        }
    }
}

// MARK: - Subviews

@Composable
private fun PracticeTopBar(
    part: ToeicPart,
    isPremium: Boolean,
    remainingQuota: Int,
    onNavigateBack: () -> Unit,
    onOpenPaywall: () -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            .padding(top = EnglishCoachSpacing.lg, bottom = EnglishCoachSpacing.sm),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            modifier = Modifier.weight(1f, fill = false)
        ) {
            IconButton(onClick = onNavigateBack) {
                Icon(
                    imageVector = EnglishCoachIcons.ArrowBack,
                    contentDescription = "返回",
                    tint = EnglishCoachColors.TextPrimary
                )
            }
            Text(
                text = "${part.title}・學習模式",
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
                color = EnglishCoachColors.TextPrimary,
                maxLines = 1
            )
        }

        Spacer(modifier = Modifier.width(8.dp))

        if (isPremium) {
            Box(
                modifier = Modifier
                    .clip(EnglishCoachShapes.pill)
                    .background(EnglishCoachColors.Green.copy(alpha = 0.12f))
                    .padding(horizontal = 8.dp, vertical = 4.dp)
            ) {
                Text(
                    text = "PRO 無限制",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Green
                    ),
                    maxLines = 1,
                    softWrap = false
                )
            }
        } else {
            Box(
                modifier = Modifier
                    .clip(EnglishCoachShapes.pill)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                    .clickable(role = Role.Button) { onOpenPaywall() }
                    .padding(horizontal = 8.dp, vertical = 4.dp)
            ) {
                Text(
                    text = "今日剩餘：$remainingQuota 題",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    ),
                    maxLines = 1,
                    softWrap = false
                )
            }
        }
    }
}

@Composable
private fun StatusBar(
    currentIndex: Int,
    totalCount: Int,
    groupCurrentIndex: Int,
    groupTotal: Int,
    isGrouped: Boolean,
    scoreCorrect: Int,
    scoreAnswered: Int
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Text(
                text = "題目 ${currentIndex + 1} / $totalCount",
                style = EnglishCoachTypography.button.copy(
                    fontSize = 14.sp,
                    color = EnglishCoachColors.Purple
                )
            )
            if (isGrouped && groupTotal > 1) {
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                        .padding(horizontal = 6.dp, vertical = 2.dp)
                ) {
                    Text(
                        text = "題組第 $groupCurrentIndex / $groupTotal 題",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }
        }

        if (scoreAnswered > 0) {
            Text(
                text = "答對 $scoreCorrect / $scoreAnswered",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 12.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.TextSecondary
                )
            )
        }
    }
}

@Composable
private fun QuestionPresentationCard(
    part: ToeicPart,
    item: ToeicPracticeItem,
    question: ToeicQuestionEntity,
    sentences: List<ToeicScriptSentence>,
    playbackState: ToeicAudioPlaybackState,
    onToggleSentence: (Int) -> Unit,
    onReplaySentence: (Int) -> Unit
) {
    val context = LocalContext.current
    var isTranslationExpanded by remember(question.id) { mutableStateOf(false) }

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
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // Category & Topic Title Header
            val categoryTitle = when (part) {
                ToeicPart.PART1 -> "照片描述 #${item.groupIndex + 1}・${question.tags.firstOrNull() ?: "日常商務"}"
                ToeicPart.PART2 -> "應答問題 #${item.groupIndex + 1}・${question.tags.firstOrNull() ?: "職場問答"}"
                ToeicPart.PART3 -> item.material?.title ?: "對話組 ${item.groupIndex + 1}"
                ToeicPart.PART4 -> item.material?.title ?: "獨白組 ${item.groupIndex + 1}"
            }
            val topicBadge = when (part) {
                ToeicPart.PART1 -> question.tags.firstOrNull() ?: "日常商務"
                ToeicPart.PART2 -> question.tags.firstOrNull() ?: "職場問答"
                ToeicPart.PART3 -> "商務對話 #${item.groupIndex + 1}"
                ToeicPart.PART4 -> "短篇獨白 #${item.groupIndex + 1}"
            }

            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = categoryTitle,
                        style = EnglishCoachTypography.screenTitle.copy(
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary,
                        modifier = Modifier.weight(1f)
                    )
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                            .padding(horizontal = 8.dp, vertical = 3.dp)
                    ) {
                        Text(
                            text = topicBadge,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }

                if (question.tags.isNotEmpty()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        question.tags.forEach { tag ->
                            Box(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(4.dp))
                                    .background(EnglishCoachColors.Border.copy(alpha = 0.25f))
                                    .padding(horizontal = 6.dp, vertical = 2.dp)
                            ) {
                                Text(
                                    text = tag,
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 11.sp,
                                        color = EnglishCoachColors.TextSecondary
                                    )
                                )
                            }
                        }
                    }
                }
            }

            // Part 1: Photograph rendering & scene hint
            if (part == ToeicPart.PART1) {
                val imageName = question.imageName
                val resId = remember(imageName) {
                    val staticRes = getPart1DrawableRes(imageName)
                    if (staticRes != 0) staticRes
                    else if (imageName.isNullOrBlank()) 0
                    else context.resources.getIdentifier(imageName, "drawable", context.packageName)
                }

                if (resId != 0) {
                    Image(
                        painter = painterResource(id = resId),
                        contentDescription = "Part 1 Photograph",
                        modifier = Modifier
                            .fillMaxWidth()
                            .aspectRatio(1.6f)
                            .clip(RoundedCornerShape(16.dp))
                            .border(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.2f), RoundedCornerShape(16.dp)),
                        contentScale = ContentScale.Crop
                    )
                } else {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(180.dp)
                            .clip(RoundedCornerShape(16.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.08f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Speaker,
                                contentDescription = null,
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(36.dp)
                            )
                            Text(
                                text = "【照片場景】請仔細聆聽四個選項並選出最符合之描述",
                                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                                color = EnglishCoachColors.TextSecondary
                            )
                        }
                    }
                }

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                        .padding(horizontal = 10.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Description,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = "【照片描述場景・${question.tags.firstOrNull() ?: "日常商務"}】觀察圖片中人物、動作、位置、物件與場景細節",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            } else if (part == ToeicPart.PART2) {
                val p2Topic = question.tags.firstOrNull() ?: "職場問答"
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                        .padding(horizontal = 10.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Speaker,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = "【應答問題・$p2Topic】聆聽英文問句，從三個應答中選出最適當的回應",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }

            // Part 3 & 4: Shared Material Context description, Dialogue Transcript & Full Translation
            if (item.material != null) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.05f))
                        .padding(12.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    item.material.contextDescription?.let { desc ->
                        Text(
                            text = desc,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                    }

                    // Interactive sentence-by-sentence intensive listening list
                    InteractiveSentenceList(
                        sentences = sentences,
                        playbackState = playbackState,
                        onToggleSentence = onToggleSentence,
                        onReplaySentence = onReplaySentence
                    )

                    // Collapsible "繁體中文完整翻譯"
                    val trans = item.material.scriptTranslation
                    if (trans.isNotBlank()) {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(8.dp))
                                .background(EnglishCoachColors.Surface)
                                .clickable { isTranslationExpanded = !isTranslationExpanded }
                                .padding(10.dp),
                            verticalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    Icon(
                                        imageVector = EnglishCoachIcons.Book,
                                        contentDescription = null,
                                        tint = EnglishCoachColors.Purple,
                                        modifier = Modifier.size(14.dp)
                                    )
                                    Text(
                                        text = "繁體中文完整翻譯",
                                        style = EnglishCoachTypography.button.copy(
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = EnglishCoachColors.Purple
                                        )
                                    )
                                }
                                Icon(
                                    imageVector = if (isTranslationExpanded) EnglishCoachIcons.ArrowUp else EnglishCoachIcons.ArrowDown,
                                    contentDescription = null,
                                    tint = EnglishCoachColors.TextSecondary,
                                    modifier = Modifier.size(16.dp)
                                )
                            }

                            if (isTranslationExpanded) {
                                Text(
                                    text = trans,
                                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                                    color = EnglishCoachColors.TextSecondary,
                                    modifier = Modifier.padding(top = 4.dp)
                                )
                            }
                        }
                    }
                }
            }

            // Question Prompt
            Text(
                text = question.prompt,
                style = EnglishCoachTypography.screenTitle.copy(
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.TextPrimary
            )
        }
    }
}

@Composable
private fun AudioPlayerBar(
    playbackState: ToeicAudioPlaybackState,
    onTogglePlay: () -> Unit,
    onReplayFromStart: () -> Unit = {},
    onSpeedSelected: (Float) -> Unit
) {
    val isPlaying = playbackState.status == ToeicPlaybackStatus.PLAYING
    val isPaused = playbackState.status == ToeicPlaybackStatus.PAUSED
    var speedMenuExpanded by remember { mutableStateOf(false) }

    val formattedSpeed = when (playbackState.speed) {
        0.75f -> "0.75x"
        1.25f -> "1.25x"
        else -> String.format(java.util.Locale.US, "%.1fx", playbackState.speed)
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.secondaryCard,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 10.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    // Play / Pause button
                    Button(
                        onClick = onTogglePlay,
                        shape = EnglishCoachShapes.button,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = if (isPlaying) EnglishCoachColors.Orange else EnglishCoachColors.Purple
                        )
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(
                                imageVector = if (isPlaying) EnglishCoachIcons.Pause else EnglishCoachIcons.PlayArrow,
                                contentDescription = null,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = when {
                                    isPlaying -> "暫停播放"
                                    isPaused -> "繼續播放"
                                    else -> "播放聽力"
                                },
                                style = EnglishCoachTypography.button.copy(fontSize = 14.sp)
                            )
                        }
                    }

                    // Dedicated Replay-from-start button (iOS parity)
                    IconButton(onClick = onReplayFromStart) {
                        Icon(
                            imageVector = EnglishCoachIcons.Replay,
                            contentDescription = "從頭重播",
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(20.dp)
                        )
                    }
                }

                // Speed Selector Menu (iOS-aligned ascending 5 speeds)
                Box {
                    OutlinedButton(
                        onClick = { speedMenuExpanded = true },
                        shape = EnglishCoachShapes.button
                    ) {
                        Text(
                            text = "$formattedSpeed 語速",
                            style = EnglishCoachTypography.caption.copy(
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }

                    DropdownMenu(
                        expanded = speedMenuExpanded,
                        onDismissRequest = { speedMenuExpanded = false }
                    ) {
                        val speedOptions = listOf(
                            0.5f to "0.5x 極慢",
                            0.75f to "0.75x 慢速",
                            1.0f to "1.0x 原速",
                            1.25f to "1.25x 稍快",
                            1.5f to "1.5x 快速"
                        )
                        speedOptions.forEach { (speedVal, label) ->
                            DropdownMenuItem(
                                text = { Text(label) },
                                onClick = {
                                    onSpeedSelected(speedVal)
                                    speedMenuExpanded = false
                                }
                            )
                        }
                    }
                }
            }

            val activeSentence = playbackState.currentSentenceIndex
            if (activeSentence != null && playbackState.totalSentences > 0 && (isPlaying || isPaused)) {
                val statusLabel = if (isPlaying) "播放中" else "已暫停"
                val modePrefix = if (playbackState.isSingleSentenceMode) "單句精聽" else "逐句同步"
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(8.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                        .padding(horizontal = 10.dp, vertical = 5.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = "$modePrefix・第 ${activeSentence + 1} / ${playbackState.totalSentences} 句",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                    Text(
                        text = statusLabel,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = if (isPlaying) EnglishCoachColors.Purple else EnglishCoachColors.Orange
                        )
                    )
                }
            }

            playbackState.errorMessage?.takeIf { it.isNotBlank() }?.let { errMsg ->
                Text(
                    text = errMsg,
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 11.sp,
                        color = EnglishCoachColors.Orange
                    )
                )
            }
        }
    }
}

@Composable
private fun InteractiveSentenceList(
    sentences: List<ToeicScriptSentence>,
    playbackState: ToeicAudioPlaybackState,
    onToggleSentence: (Int) -> Unit,
    onReplaySentence: (Int) -> Unit
) {
    if (sentences.isEmpty()) return

    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                text = "🎧 逐句精聽",
                style = EnglishCoachTypography.button.copy(
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.Purple
                )
            )
            Text(
                text = "點擊任一句播放／暫停",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 11.sp,
                    color = EnglishCoachColors.TextSecondary
                )
            )
        }

        sentences.forEach { sentence ->
            val isActive = playbackState.isSentenceActive(sentence.index)
            val isPlaying = playbackState.isSentencePlaying(sentence.index)
            val isPaused = isActive && !isPlaying

            val rowBackground = if (isActive) {
                EnglishCoachColors.Purple.copy(alpha = 0.14f)
            } else {
                EnglishCoachColors.Surface
            }
            val rowBorder = if (isActive) {
                EnglishCoachColors.Purple
            } else {
                EnglishCoachColors.Border.copy(alpha = 0.35f)
            }

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(10.dp))
                    .background(rowBackground)
                    .border(
                        width = if (isActive) 1.5.dp else 1.dp,
                        color = rowBorder,
                        shape = RoundedCornerShape(10.dp)
                    )
                    .clickable(role = Role.Button) { onToggleSentence(sentence.index) }
                    .padding(horizontal = 10.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.Top
            ) {
                // Independent sentence Play / Pause indicator
                Box(
                    modifier = Modifier
                        .size(28.dp)
                        .clip(CircleShape)
                        .background(
                            if (isActive) EnglishCoachColors.Purple
                            else EnglishCoachColors.Purple.copy(alpha = 0.12f)
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = if (isPlaying) EnglishCoachIcons.Pause else EnglishCoachIcons.PlayArrow,
                        contentDescription = if (isPlaying) "暫停此句" else "播放此句",
                        tint = if (isActive) Color.White else EnglishCoachColors.Purple,
                        modifier = Modifier.size(16.dp)
                    )
                }

                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    if (sentence.speakerLabel != null || isActive) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            sentence.speakerLabel?.let { speakerBadge ->
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(4.dp))
                                        .background(
                                            if (speakerBadge == "女聲") Color(0xFF9333EA)
                                            else EnglishCoachColors.Purple
                                        )
                                        .padding(horizontal = 6.dp, vertical = 2.dp)
                                ) {
                                    Text(
                                        text = speakerBadge,
                                        style = EnglishCoachTypography.caption.copy(
                                            fontSize = 10.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = Color.White
                                        )
                                    )
                                }
                            }
                            if (isPlaying || isPaused) {
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(4.dp))
                                        .background(
                                            if (isPlaying) EnglishCoachColors.Purple.copy(alpha = 0.16f)
                                            else EnglishCoachColors.Orange.copy(alpha = 0.18f)
                                        )
                                        .padding(horizontal = 6.dp, vertical = 2.dp)
                                ) {
                                    Text(
                                        text = if (isPlaying) "播放中" else "已暫停",
                                        style = EnglishCoachTypography.caption.copy(
                                            fontSize = 10.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = if (isPlaying) EnglishCoachColors.Purple else EnglishCoachColors.Orange
                                        )
                                    )
                                }
                            }
                        }
                    }

                    Text(
                        text = sentence.displayText,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 13.sp,
                            fontWeight = if (isActive) FontWeight.SemiBold else FontWeight.Normal
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                }

                // Explicit replay control for the active/paused sentence
                if (isActive) {
                    Box(
                        modifier = Modifier
                            .size(28.dp)
                            .clip(CircleShape)
                            .background(EnglishCoachColors.Surface)
                            .clickable(role = Role.Button) { onReplaySentence(sentence.index) },
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Replay,
                            contentDescription = "重播此句",
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(16.dp)
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun OptionsSection(
    part: ToeicPart,
    question: ToeicQuestionEntity,
    selectedOption: Int?,
    isSubmitted: Boolean,
    onOptionSelected: (Int) -> Unit
) {
    // Part 2 has 3 options (A, B, C); Part 1, 3, 4 have 4 options
    val count = question.options.size.coerceAtMost(part.optionCount)

    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        for (i in 0 until count) {
            val optionText = question.options[i]
            val optionTranslation = question.optionsTranslation.getOrNull(i)
            val isSelected = (selectedOption == i)
            val isCorrect = (i == question.correctAnswer)

            OptionCard(
                index = i,
                text = optionText,
                translation = optionTranslation,
                isSelected = isSelected,
                isCorrect = isCorrect,
                isSubmitted = isSubmitted,
                onClick = { onOptionSelected(i) }
            )
        }
    }
}

@Composable
private fun OptionCard(
    index: Int,
    text: String,
    translation: String? = null,
    isSelected: Boolean,
    isCorrect: Boolean,
    isSubmitted: Boolean,
    onClick: () -> Unit
) {
    com.andy.englishcoach.ui.components.ToeicOptionCard(
        index = index,
        text = text,
        isSelected = isSelected,
        isCorrect = isCorrect,
        isSubmitted = isSubmitted,
        onClick = onClick,
        translation = translation
    )
}

@Composable
private fun ExplanationCard(
    part: ToeicPart,
    question: ToeicQuestionEntity,
    materialScriptTranslation: String?,
    sentences: List<ToeicScriptSentence>,
    playbackState: ToeicAudioPlaybackState,
    onToggleSentence: (Int) -> Unit,
    onReplaySentence: (Int) -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.3f)),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // Header
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Description,
                    contentDescription = null,
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(20.dp)
                )
                Text(
                    text = "題目完整解析與策略",
                    style = EnglishCoachTypography.screenTitle.copy(fontSize = 17.sp),
                    color = EnglishCoachColors.TextPrimary
                )
            }

            // Part 1 & Part 2 post-submission sentence-by-sentence intensive listening
            if ((part == ToeicPart.PART1 || part == ToeicPart.PART2) && sentences.isNotEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.05f))
                        .padding(12.dp)
                ) {
                    InteractiveSentenceList(
                        sentences = sentences,
                        playbackState = playbackState,
                        onToggleSentence = onToggleSentence,
                        onReplaySentence = onReplaySentence
                    )
                }
            }

            // Key Clue & Strategy
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                    .padding(12.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = "💡 關鍵線索與解題策略",
                    style = EnglishCoachTypography.button.copy(
                        fontSize = 13.sp,
                        color = EnglishCoachColors.Purple
                    )
                )
                Text(
                    text = question.keyClue,
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextPrimary
                )
            }

            // Translation Section
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(EnglishCoachColors.Background)
                    .padding(12.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Text(
                    text = "🀄️ 繁體中文翻譯",
                    style = EnglishCoachTypography.button.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextPrimary
                )

                // Shared Material or question script translation
                val script = materialScriptTranslation ?: question.scriptTranslation
                if (script.isNotBlank() && part != ToeicPart.PART1) {
                    Text(
                        text = "【聽力原文】\n$script",
                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }

                if (question.promptTranslation.isNotBlank()) {
                    Text(
                        text = "【題目】${question.promptTranslation}",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                }

                question.optionsTranslation.forEachIndexed { i, trans ->
                    Text(
                        text = trans,
                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }

            // Option Explanations
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(EnglishCoachColors.Background)
                    .padding(12.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Text(
                    text = "🔍 選項逐項解析",
                    style = EnglishCoachTypography.button.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextPrimary
                )

                question.optionExplanations.forEachIndexed { idx, exp ->
                    val isCorrect = (idx == question.correctAnswer)
                    Text(
                        text = exp,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = if (isCorrect) FontWeight.SemiBold else FontWeight.Normal,
                            color = if (isCorrect) EnglishCoachColors.Green else EnglishCoachColors.TextSecondary
                        )
                    )
                }
            }
        }
    }
}

@Composable
private fun ActionBar(
    isSubmitted: Boolean,
    selectedOption: Int?,
    hasNext: Boolean,
    hasPrevious: Boolean,
    onSubmit: () -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onFinish: () -> Unit
) {
    if (!isSubmitted) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(50.dp)
                .clip(EnglishCoachShapes.button)
                .background(
                    if (selectedOption != null) EnglishCoachGradients.purpleBlue
                    else androidx.compose.ui.graphics.Brush.linearGradient(
                        listOf(Color.Gray.copy(alpha = 0.4f), Color.Gray.copy(alpha = 0.4f))
                    )
                )
                .clickable(enabled = selectedOption != null, role = Role.Button) { onSubmit() },
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = "確認送出答案",
                style = EnglishCoachTypography.button.copy(fontSize = 16.sp),
                color = Color.White
            )
        }
    } else {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            if (hasPrevious) {
                OutlinedButton(
                    onClick = onPrevious,
                    modifier = Modifier
                        .weight(1f)
                        .height(50.dp),
                    shape = EnglishCoachShapes.button
                ) {
                    Text(
                        text = "上一題",
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 14.sp,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }

            Box(
                modifier = Modifier
                    .weight(if (hasPrevious) 1.5f else 1f)
                    .height(50.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(EnglishCoachGradients.purpleBlue)
                    .clickable(role = Role.Button) {
                        if (hasNext) onNext() else onFinish()
                    },
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = if (hasNext) "下一題" else "完成本單元學習",
                    style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                    color = Color.White
                )
            }
        }
    }
}

@Composable
private fun SessionCompletedDialog(
    part: ToeicPart,
    scoreCorrect: Int,
    scoreTotal: Int,
    onDismiss: () -> Unit
) {
    val percentage = if (scoreTotal > 0) ((scoreCorrect.toDouble() / scoreTotal) * 100).toInt() else 0

    AlertDialog(
        onDismissRequest = onDismiss,
        icon = {
            Box(
                modifier = Modifier
                    .size(56.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Green.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.CheckCircle,
                    contentDescription = null,
                    tint = EnglishCoachColors.Green,
                    modifier = Modifier.size(32.dp)
                )
            }
        },
        title = {
            Text(
                text = "恭喜完成學習！",
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp),
                color = EnglishCoachColors.TextPrimary
            )
        },
        text = {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                Text(
                    text = "${part.title} 練習成績",
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextSecondary
                )
                Text(
                    text = "$scoreCorrect / $scoreTotal 題正確 ($percentage%)",
                    style = EnglishCoachTypography.screenTitle.copy(
                        fontSize = 20.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                )
                Text(
                    text = "成績與解鎖進度已自動儲存至智慧複習紀錄中。",
                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        },
        confirmButton = {
            Button(
                onClick = onDismiss,
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.button,
                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
            ) {
                Text("返回聽力練習")
            }
        },
        shape = EnglishCoachShapes.card,
        containerColor = EnglishCoachColors.Surface
    )
}

internal fun getPart1DrawableRes(imageName: String?): Int {
    return when (imageName) {
        "part1_01" -> R.drawable.part1_01
        "part1_02" -> R.drawable.part1_02
        "part1_03" -> R.drawable.part1_03
        "part1_04" -> R.drawable.part1_04
        "part1_05" -> R.drawable.part1_05
        "part1_06" -> R.drawable.part1_06
        "part1_07" -> R.drawable.part1_07
        "part1_08" -> R.drawable.part1_08
        "part1_09" -> R.drawable.part1_09
        "part1_10" -> R.drawable.part1_10
        "part1_11" -> R.drawable.part1_11
        "part1_12" -> R.drawable.part1_12
        "part1_13" -> R.drawable.part1_13
        "part1_14" -> R.drawable.part1_14
        "part1_15" -> R.drawable.part1_15
        "part1_16" -> R.drawable.part1_16
        "part1_17" -> R.drawable.part1_17
        "part1_18" -> R.drawable.part1_18
        "part1_19" -> R.drawable.part1_19
        "part1_20" -> R.drawable.part1_20
        "part1_21" -> R.drawable.part1_21
        "part1_22" -> R.drawable.part1_22
        "part1_23" -> R.drawable.part1_23
        "part1_24" -> R.drawable.part1_24
        "part1_25" -> R.drawable.part1_25
        else -> 0
    }
}
