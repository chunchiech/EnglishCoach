package com.andy.englishcoach.ui.learning

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import com.andy.englishcoach.data.model.VocabularyAutoPlayState
import com.andy.englishcoach.data.model.VocabularyPlaybackPhase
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.andy.englishcoach.data.model.DailyLearningUiState
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Daily Learning screen following the EnglishCoach iOS implementation.
 * Polished to match the EnglishCoach Design System.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DailyLearningScreen(
    viewModel: DailyLearningViewModel,
    onComplete: () -> Unit = {},
    onStartQuiz: (() -> Unit)? = null,
    onNavigateToReview: (() -> Unit)? = null,
    onWatchRewardedAd: (() -> Unit)? = null,
    hasSeenLearningGuide: Boolean = true,
    onMarkLearningGuideSeen: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    val uiState by viewModel.uiState.collectAsState()
    val speakingState by viewModel.speakingState.collectAsState()
    val wordExampleState by viewModel.wordExampleState.collectAsState()
    val currentlySpeakingText by viewModel.currentlySpeakingText.collectAsState()
    var showLearningGuide by androidx.compose.runtime.remember(hasSeenLearningGuide) {
        androidx.compose.runtime.mutableStateOf(!hasSeenLearningGuide)
    }

    androidx.compose.runtime.DisposableEffect(viewModel) {
        viewModel.onScreenEntered()
        onDispose {
            viewModel.onScreenExited()
        }
    }
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current

    // Release SpeechRecognizer & stop TTS on screen disposal (never shuts down shared TtsManager)
    DisposableEffect(Unit) {
        onDispose {
            viewModel.onScreenDisposed()
        }
    }

    // Never record in background when app goes to ON_STOP, restore authorization on ON_START
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_STOP -> {
                    viewModel.onBackgrounded()
                }
                Lifecycle.Event.ON_START -> {
                    viewModel.onForegrounded()
                }
                else -> {}
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
        }
    }

    BackHandler(enabled = speakingState.isPracticeOpen) {
        viewModel.closeSpeakingPractice()
    }

    val micPermissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { isGranted ->
        if (isGranted) {
            viewModel.onMicrophonePermissionGranted()
        } else {
            viewModel.onMicrophonePermissionDenied()
        }
    }

    val requestStartSpeaking: () -> Unit = {
        val granted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            viewModel.startSpeakingRecording()
        } else {
            micPermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
        }
    }

    val openAppSettings: () -> Unit = {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", context.packageName, null)
        )
        runCatching { context.startActivity(intent) }
    }

    if (wordExampleState.isOpen && !speakingState.isPracticeOpen && uiState.currentWord != null) {
        WordContextPracticeScreen(
            word = uiState.currentWord!!,
            state = wordExampleState,
            currentlySpeakingText = currentlySpeakingText,
            onDone = { viewModel.closeWordExampleSheet() },
            onSpeakWord = { viewModel.speakCurrentWord() },
            onToggleDirection = { viewModel.toggleWordExampleDirection() },
            onListenExample = { viewModel.toggleSpeakWordExampleSentence() },
            onStartSpeakingPractice = { viewModel.openSpeakingFromWordExample() },
            onTranslateSentence = { viewModel.translateExampleSentence() },
            onToggleReviewWord = { viewModel.toggleWordExampleReviewDetails() },
            onNavigateToReview = if (onNavigateToReview != null) {
                {
                    viewModel.closeWordExampleSheet()
                    viewModel.onScreenDisposed()
                    onNavigateToReview()
                }
            } else {
                null
            },
            modifier = modifier
        )
        return
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = if (speakingState.isPracticeOpen) "情境口說練習" else "今日單字",
                        style = EnglishCoachTypography.screenTitle.copy(
                            fontSize = 18.sp
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    TextButton(
                        onClick = {
                            if (speakingState.isPracticeOpen) {
                                viewModel.closeSpeakingPractice()
                            } else {
                                viewModel.onScreenDisposed()
                                onComplete()
                            }
                        }
                    ) {
                        Text(
                            text = if (speakingState.isPracticeOpen) "返回單字卡" else "離開",
                            style = EnglishCoachTypography.bodyMedium.copy(
                                fontWeight = FontWeight.SemiBold
                            ),
                            color = EnglishCoachColors.Purple
                        )
                    }
                },
                actions = {
                    if (!speakingState.isPracticeOpen) {
                        TextButton(onClick = { showLearningGuide = true }) {
                            Text(
                                text = "?",
                                style = EnglishCoachTypography.bodyMedium.copy(
                                    fontSize = 16.sp,
                                    fontWeight = FontWeight.Bold
                                ),
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                    if (!speakingState.isPracticeOpen && onNavigateToReview != null) {
                        TextButton(
                            onClick = {
                                viewModel.onScreenDisposed()
                                onNavigateToReview()
                            }
                        ) {
                            Text(
                                text = "智慧複習",
                                style = EnglishCoachTypography.bodyMedium.copy(
                                    fontSize = 15.sp,
                                    fontWeight = FontWeight.SemiBold
                                ),
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = EnglishCoachColors.Background
                )
            )
        },
        containerColor = EnglishCoachColors.Background
    ) { innerPadding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
        ) {
            when {
                uiState.isLoading -> {
                    LoadingView()
                }
                uiState.isTierCompleted -> {
                    TierCompletedScreen(
                        target = uiState.target,
                        onNavigateToReview = onNavigateToReview,
                        onBackToHome = onComplete
                    )
                }
                uiState.isCompleted -> {
                    CompletionScreen(
                        isExtraWords = viewModel.rewardedWordGrantsCount > 0,
                        isPremium = uiState.isPremium,
                        canClaimRewardedCombo = viewModel.canClaimRewardedWords(),
                        hasClaimedRewardedCombo = viewModel.rewardedWordGrantsCount > 0,
                        onWatchRewardedAd = onWatchRewardedAd,
                        onStartQuiz = onStartQuiz,
                        onBackToHome = onComplete
                    )
                }
                uiState.errorMessage != null || uiState.words.isEmpty() -> {
                    DailyLearningRetryScreen(
                        message = uiState.errorMessage ?: "暫無可學習的單字，請重試",
                        onRetry = { viewModel.retryLoad() },
                        onBackToHome = onComplete
                    )
                }
                speakingState.isPracticeOpen && uiState.currentWord != null -> {
                    ContextualSpeakingPracticeContent(
                        word = uiState.currentWord!!,
                        speakingState = speakingState,
                        cardIndex = uiState.currentIndex,
                        totalWords = uiState.totalWords,
                        isLastCard = uiState.isLastCard,
                        onSpeakWord = { viewModel.speakCurrentWord() },
                        onSpeakSentence = { viewModel.speakSentence(it) },
                        onStartRecordingClick = requestStartSpeaking,
                        onStopRecordingClick = { viewModel.stopSpeakingRecording() },
                        onRetryPractice = { viewModel.retrySpeakingPractice() },
                        onNextWord = {
                            viewModel.onNextCard()
                        },
                        onBackToCard = { viewModel.closeSpeakingPractice() },
                        onOpenAppSettings = openAppSettings,
                        onToggleDirection = { viewModel.toggleSpeakingDirection() },
                        onToggleTranslation = { viewModel.toggleSpeakingTranslation() },
                        onToggleSm2Details = { viewModel.toggleSpeakingSm2Details() }
                    )
                }
                else -> {
                    LearningContent(
                        uiState = uiState,
                        onCardClick = { viewModel.onCardClicked() },
                        onSpeakWord = { viewModel.speakCurrentWord() },
                        onSpeakSentence = { viewModel.speakSentence(it) },
                        onStartSpeakingPractice = { viewModel.openWordExampleSheet() },
                        onPrevious = { viewModel.onPreviousCard() },
                        onFlip = { viewModel.onFlipToMeaning() },
                        onNext = {
                            viewModel.onNextCard()
                        },
                        onToggleAutoPlayPause = { viewModel.toggleAutoPlayPause() },
                        onReplay = { viewModel.replayCurrentCard() },
                        onAutoPlayEnabledChange = { viewModel.setAutoPlayEnabled(it) }
                    )
                }
            }
        }
        if (showLearningGuide) {
            androidx.compose.material3.AlertDialog(
                onDismissRequest = {
                    showLearningGuide = false
                    onMarkLearningGuideSeen()
                },
                title = {
                    Text(
                        text = "每日單字學習指南",
                        style = EnglishCoachTypography.sectionHeader.copy(fontWeight = FontWeight.Bold)
                    )
                },
                text = {
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("1. 點擊單字卡可翻面查看中文解釋與實用多益例句。", style = EnglishCoachTypography.caption)
                        Text("2. 點擊喇叭圖示可聆聽單字或慢速例句發音，也可開啟上方自動連續發音。", style = EnglishCoachTypography.caption)
                        Text("3. 點擊「情境翻譯・口說練習」可跟讀例句並獲得即時比對回饋。", style = EnglishCoachTypography.caption)
                        Text("4. 看完今日單字卡後，接著完成每日測驗，SM-2 演算法會自動安排複習。", style = EnglishCoachTypography.caption)
                    }
                },
                confirmButton = {
                    Button(
                        onClick = {
                            showLearningGuide = false
                            onMarkLearningGuideSeen()
                        },
                        colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                    ) {
                        Text("開始學習", color = Color.White)
                    }
                }
            )
        }
    }
}

@Composable
private fun LearningContent(
    uiState: DailyLearningUiState,
    onCardClick: () -> Unit,
    onSpeakWord: () -> Unit,
    onSpeakSentence: (String) -> Unit,
    onStartSpeakingPractice: () -> Unit,
    onPrevious: () -> Unit,
    onFlip: () -> Unit,
    onNext: () -> Unit,
    onToggleAutoPlayPause: () -> Unit = {},
    onReplay: () -> Unit = {},
    onAutoPlayEnabledChange: (Boolean) -> Unit = {}
) {
    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
    val viewportHeight = maxHeight
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .heightIn(min = viewportHeight)
    ) {
        // Progress Header (iOS: padding horizontal 24, top 10, spacing 8)
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 24.dp)
                .padding(top = 10.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(
                text = "🎯 ${uiState.target.displayName}",
                fontSize = 12.sp,
                fontWeight = FontWeight.Medium,
                color = EnglishCoachColors.TextSecondary,
                maxLines = 1,
                modifier = Modifier.padding(bottom = 2.dp)
            )

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "卡片 ${uiState.currentIndex + 1} / ${uiState.totalWords}",
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.Purple
                )
                Text(
                    text = "已完成 ${uiState.completedPercentage}%",
                    fontSize = 14.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.TextSecondary
                )
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(6.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Border)
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth(uiState.progressFraction)
                        .height(6.dp)
                        .clip(CircleShape)
                        .background(EnglishCoachGradients.purpleBlue)
                )
            }
        }

        Spacer(modifier = Modifier.height(20.dp))

        // Continuous auto-play controls (Android M10 addition, iOS visual language)
        VocabularyAutoPlayBar(
            uiState = uiState,
            onToggleAutoPlayPause = onToggleAutoPlayPause,
            onReplay = onReplay,
            onAutoPlayEnabledChange = onAutoPlayEnabledChange,
            modifier = Modifier.padding(horizontal = 24.dp)
        )

        Spacer(modifier = Modifier.height(20.dp))

        uiState.currentWord?.let { word ->
            WordCardView(
                word = word,
                isFlipped = uiState.isCardFlipped,
                onCardClick = onCardClick,
                onSpeakWord = onSpeakWord,
                onSpeakSentence = onSpeakSentence,
                onStartSpeakingPractice = onStartSpeakingPractice,
                isWordSpeaking = uiState.isWordSpeaking,
                isExampleSpeaking = uiState.isExampleSpeaking,
                modifier = Modifier.padding(horizontal = 24.dp)
            )
        }

        Spacer(modifier = Modifier.height(20.dp))
        Spacer(modifier = Modifier.weight(1f))

        // Control Buttons (iOS: HStack spacing 16, padding horizontal 24, bottom 20, vertical 16)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 24.dp)
                .padding(bottom = 20.dp),
            horizontalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            val prevEnabled = !uiState.isFirstCard
            Row(
                modifier = Modifier
                    .weight(1f)
                    .heightIn(min = 54.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(
                        if (prevEnabled) EnglishCoachColors.Purple.copy(alpha = 0.1f)
                        else EnglishCoachColors.Border
                    )
                    .clickable(enabled = prevEnabled, role = Role.Button, onClickLabel = "上一個", onClick = onPrevious)
                    .padding(vertical = 16.dp),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically
            ) {
                val tint = if (prevEnabled) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary
                Icon(
                    imageVector = EnglishCoachIcons.ChevronLeft,
                    contentDescription = null,
                    tint = tint,
                    modifier = Modifier.size(14.dp)
                )
                Spacer(modifier = Modifier.size(4.dp))
                Text(text = "上一個", fontSize = 16.sp, fontWeight = FontWeight.SemiBold, color = tint)
            }

            if (!uiState.isCardFlipped) {
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .heightIn(min = 54.dp)
                        .shadow(8.dp, EnglishCoachShapes.button, spotColor = EnglishCoachColors.Purple.copy(alpha = 0.3f))
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleIndigo)
                        .clickable(role = Role.Button, onClick = onFlip)
                        .padding(vertical = 16.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "查看中文意思 👆",
                        fontSize = 16.sp,
                        fontWeight = FontWeight.Bold,
                        color = Color.White
                    )
                }
            } else {
                Row(
                    modifier = Modifier
                        .weight(1f)
                        .heightIn(min = 54.dp)
                        .shadow(8.dp, EnglishCoachShapes.button, spotColor = EnglishCoachColors.Purple.copy(alpha = 0.3f))
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleBlue)
                        .clickable(role = Role.Button, onClick = onNext)
                        .padding(vertical = 16.dp),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = if (uiState.isLastCard) "完成" else "下一題 →",
                        fontSize = 16.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = Color.White
                    )
                    if (uiState.isLastCard) {
                        Spacer(modifier = Modifier.size(6.dp))
                        Icon(
                            imageVector = EnglishCoachIcons.CheckCircle,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }
            }
        }
    }
}
}

/**
 * Continuous pronunciation control bar: Play/Pause/Resume, Replay, and an Auto-play ON/OFF switch.
 * All transitions are driven by TTS callbacks inside [DailyLearningViewModel]; this composable is
 * purely presentational.
 */
@Composable
internal fun VocabularyAutoPlayBar(
    uiState: DailyLearningUiState,
    onToggleAutoPlayPause: () -> Unit,
    onReplay: () -> Unit,
    onAutoPlayEnabledChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier
) {
    val state = uiState.autoPlayState
    val statusText = when {
        uiState.autoPlayMessage != null -> uiState.autoPlayMessage
        state == VocabularyAutoPlayState.PLAYING && uiState.playbackPhase == VocabularyPlaybackPhase.EXAMPLE -> "朗讀例句中…完成後自動換下一張"
        state == VocabularyAutoPlayState.PLAYING -> "朗讀單字中…將自動接續例句"
        state == VocabularyAutoPlayState.PAUSED -> "已暫停，點擊「繼續」接續播放"
        else -> "開啟後自動朗讀單字與例句並接續下一張"
    }
    Column(
        modifier = modifier
            .fillMaxWidth()
            .testTag("auto_play_bar")
            .clip(EnglishCoachShapes.button)
            .background(EnglishCoachColors.Surface)
            .border(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.15f), EnglishCoachShapes.button)
            .padding(horizontal = 14.dp, vertical = 10.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                text = "連續發音",
                fontSize = 14.sp,
                fontWeight = FontWeight.Bold,
                color = EnglishCoachColors.TextPrimary
            )
            Spacer(modifier = Modifier.weight(1f))
            // Replay
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                    .testTag("auto_play_replay")
                    .clickable(role = Role.Button, onClickLabel = "重播", onClick = onReplay),
                contentAlignment = Alignment.Center
            ) {
                Icon(EnglishCoachIcons.Replay, contentDescription = "重播", tint = EnglishCoachColors.Purple, modifier = Modifier.size(20.dp))
            }
            Spacer(modifier = Modifier.size(10.dp))
            // Play / Pause / Resume
            val isPlaying = state == VocabularyAutoPlayState.PLAYING
            val playLabel = when (state) {
                VocabularyAutoPlayState.PLAYING -> "暫停"
                VocabularyAutoPlayState.PAUSED -> "繼續"
                VocabularyAutoPlayState.OFF -> "播放"
            }
            Row(
                modifier = Modifier
                    .heightIn(min = 40.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachGradients.purpleBlue)
                    .testTag("auto_play_toggle")
                    .clickable(role = Role.Button, onClickLabel = playLabel, onClick = onToggleAutoPlayPause)
                    .padding(horizontal = 14.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = if (isPlaying) EnglishCoachIcons.Pause else EnglishCoachIcons.PlayArrow,
                    contentDescription = null,
                    tint = Color.White,
                    modifier = Modifier.size(18.dp)
                )
                Spacer(modifier = Modifier.size(4.dp))
                Text(text = playLabel, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = Color.White)
            }
            Spacer(modifier = Modifier.size(10.dp))
            Switch(
                checked = state != VocabularyAutoPlayState.OFF,
                onCheckedChange = onAutoPlayEnabledChange,
                modifier = Modifier
                    .testTag("auto_play_switch")
                    .semantics { contentDescription = "自動播放開關" },
                colors = SwitchDefaults.colors(
                    checkedThumbColor = Color.White,
                    checkedTrackColor = EnglishCoachColors.Purple
                )
            )
        }
        Text(
            text = statusText,
            fontSize = 12.sp,
            color = EnglishCoachColors.TextSecondary
        )
    }
}


@Composable
private fun LoadingView() {
    Column(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        CircularProgressIndicator(
            color = EnglishCoachColors.Purple,
            strokeWidth = 4.dp
        )
        Spacer(modifier = Modifier.height(EnglishCoachSpacing.lg))
        Text(
            text = "載入今日單字中...",
            style = EnglishCoachTypography.body,
            color = EnglishCoachColors.TextSecondary
        )
    }
}

@Composable
private fun CompletionScreen(
    isExtraWords: Boolean = false,
    isPremium: Boolean = false,
    canClaimRewardedCombo: Boolean = false,
    hasClaimedRewardedCombo: Boolean = false,
    onWatchRewardedAd: (() -> Unit)? = null,
    onStartQuiz: (() -> Unit)?,
    onBackToHome: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(EnglishCoachSpacing.screenHorizontal),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Spacer(modifier = Modifier.height(EnglishCoachSpacing.md))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // Signature Animated Purple Parrot Hero
            com.andy.englishcoach.ui.celebration.AnimatedPurpleParrotHero(
                size = 96.dp,
                containerHeight = 140.dp
            )

            Text(
                text = if (isExtraWords) "太棒了！額外單字已學完 🎉" else "太棒了！",
                style = EnglishCoachTypography.hero,
                color = EnglishCoachColors.TextPrimary
            )

            val explanationText = when {
                isExtraWords -> "恭喜完成今日解鎖的額外 5 個單字卡！立即進行額外 5 題單字測驗正式驗收成果！"
                isPremium -> "你已完成今日單字學習。立即進行單字測驗以正式驗收成果！"
                else -> "你已完成今日免費 10 個單字卡學習！立即進行今日單字測驗（10 題），驗收成果！"
            }

            Text(
                text = explanationText,
                style = EnglishCoachTypography.body,
                color = EnglishCoachColors.TextSecondary,
                textAlign = TextAlign.Center,
                modifier = Modifier.padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            )
        }

        Spacer(modifier = Modifier.height(EnglishCoachSpacing.xl))

        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            // 1. Primary Action: Start Quiz
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(EnglishCoachGradients.purpleBlue)
                    .clickable(
                        role = Role.Button,
                        onClick = { onStartQuiz?.invoke() ?: onBackToHome() }
                    ),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = if (isExtraWords) "開始額外 5 題測驗 ➜" else "開始今日單字測驗 (10 題) ➜",
                    style = EnglishCoachTypography.button,
                    color = Color.White
                )
            }

            // 2. Rewarded Combo Ad Unlock Button or Claimed Status
            if (!isPremium && canClaimRewardedCombo && onWatchRewardedAd != null) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleOrange)
                        .clickable(
                            role = Role.Button,
                            onClick = onWatchRewardedAd
                        ),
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
                            text = "觀看廣告解鎖額外 5 個單字＋5 題測驗",
                            style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                            color = Color.White
                        )
                    }
                }
            } else if (!isPremium && hasClaimedRewardedCombo) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp)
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

            TextButton(
                onClick = onBackToHome,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
            ) {
                Text(
                    text = "返回首頁",
                    style = EnglishCoachTypography.bodyMedium.copy(
                        fontWeight = FontWeight.SemiBold
                    ),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }
    }
}

@Composable
private fun TierCompletedScreen(
    target: ToeicTarget,
    onNavigateToReview: (() -> Unit)? = null,
    onBackToHome: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(EnglishCoachSpacing.screenHorizontal),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Spacer(modifier = Modifier.height(EnglishCoachSpacing.xxxl))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            Box(
                modifier = Modifier
                    .size(100.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Orange.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Trophy,
                    contentDescription = "目標完成",
                    tint = EnglishCoachColors.Orange,
                    modifier = Modifier.size(52.dp)
                )
            }

            Text(
                text = "本目標單字已全部學完！",
                style = EnglishCoachTypography.screenTitle,
                color = EnglishCoachColors.TextPrimary,
                textAlign = TextAlign.Center
            )

            Text(
                text = "恭喜您！${target.displayName} 的單字已全部學習完畢。\n建議前往「智慧複習中心」鞏固記憶，或切換至其他目標等級繼續挑戰！",
                style = EnglishCoachTypography.body,
                color = EnglishCoachColors.TextSecondary,
                textAlign = TextAlign.Center,
                modifier = Modifier.padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            )
        }

        Spacer(modifier = Modifier.height(EnglishCoachSpacing.xxxl))

        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            if (onNavigateToReview != null) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(54.dp)
                        .clip(EnglishCoachShapes.button)
                        .background(EnglishCoachGradients.purpleBlue)
                        .clickable(
                            role = Role.Button,
                            onClick = onNavigateToReview
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "前往智慧複習中心",
                        style = EnglishCoachTypography.button,
                        color = Color.White
                    )
                }
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                    .clickable(
                        role = Role.Button,
                        onClick = onBackToHome
                    ),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "返回首頁",
                    style = EnglishCoachTypography.button,
                    color = EnglishCoachColors.Purple
                )
            }
        }
    }
}

@Composable
private fun DailyLearningRetryScreen(
    message: String,
    onRetry: () -> Unit,
    onBackToHome: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(EnglishCoachSpacing.screenHorizontal),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Spacer(modifier = Modifier.height(EnglishCoachSpacing.xxxl))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            Box(
                modifier = Modifier
                    .size(100.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Orange.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Refresh,
                    contentDescription = "重試",
                    tint = EnglishCoachColors.Orange,
                    modifier = Modifier.size(52.dp)
                )
            }

            Text(
                text = "單字載入未完成",
                style = EnglishCoachTypography.screenTitle,
                color = EnglishCoachColors.TextPrimary,
                textAlign = TextAlign.Center
            )

            Text(
                text = message,
                style = EnglishCoachTypography.body,
                color = EnglishCoachColors.TextSecondary,
                textAlign = TextAlign.Center,
                modifier = Modifier.padding(horizontal = EnglishCoachSpacing.screenHorizontal)
            )
        }

        Spacer(modifier = Modifier.height(EnglishCoachSpacing.xxxl))

        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
        ) {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(EnglishCoachGradients.purpleBlue)
                    .clickable(
                        role = Role.Button,
                        onClick = onRetry
                    ),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "重新載入單字 ➜",
                    style = EnglishCoachTypography.button,
                    color = Color.White
                )
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                    .clickable(
                        role = Role.Button,
                        onClick = onBackToHome
                    ),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "返回首頁",
                    style = EnglishCoachTypography.button,
                    color = EnglishCoachColors.Purple
                )
            }
        }
    }
}
