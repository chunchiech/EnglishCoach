package com.andy.englishcoach.ui.translation

import com.andy.englishcoach.BuildConfig
import android.Manifest
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * VoiceTranslationScreen providing real-time bi-directional voice translation
 * between English (US) and Traditional Chinese (zh-TW).
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VoiceTranslationScreen(
    viewModel: VoiceTranslationViewModel,
    onNavigateBack: () -> Unit,
    onOpenPaywall: () -> Unit,
    onWatchRewardedAd: (() -> Unit)? = null,
    onNavigateToCelebration: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val direction by viewModel.direction.collectAsState()
    val recognizedText by viewModel.recognizedText.collectAsState()
    val translatedText by viewModel.translatedText.collectAsState()
    val isRecording by viewModel.isRecording.collectAsState()
    val soundLevel by viewModel.soundLevel.collectAsState()
    val isTranslating by viewModel.isTranslating.collectAsState()
    val isSpeaking by viewModel.isSpeaking.collectAsState()
    val isMockResult by viewModel.isMockResult.collectAsState()
    val errorMessage by viewModel.errorMessage.collectAsState()
    val statusMessage by viewModel.statusMessage.collectAsState()
    val showPaywall by viewModel.showPaywall.collectAsState()
    val showQuotaFinishedDialog by viewModel.showQuotaFinishedDialog.collectAsState()
    val todayCount by viewModel.usageManager.todayCompletedCount.collectAsState()
    val rewardedGrants by viewModel.usageManager.todayRewardedGrantsCount.collectAsState()

    val isPremiumUser by viewModel.isPremium.collectAsState()
    val isAdLoading by viewModel.isAdLoading.collectAsState()
    val showRewardedUnlockSuccess by viewModel.showRewardedUnlockSuccess.collectAsState()
    val remainingFree = if (isPremiumUser) Int.MAX_VALUE else viewModel.usageManager.remainingFreeTranslations

    // Ensure audio recording and TTS are stopped when navigating away from this screen
    androidx.compose.runtime.DisposableEffect(Unit) {
        onDispose {
            viewModel.onScreenDisposed()
        }
    }

    // Let user enter and view quota; paywall blocks on 4th usage (mic/translate/retry)

    // Handle paywall opening requested by ViewModel via LaunchedEffect (safe side effect)
    androidx.compose.runtime.LaunchedEffect(showPaywall) {
        if (showPaywall) {
            viewModel.dismissPaywall()
            onOpenPaywall()
        }
    }

    // Permission launcher for microphone access
    val micPermissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { isGranted ->
        if (isGranted) {
            viewModel.setPermissionDenied(false)
            viewModel.startRecording()
        } else {
            viewModel.setPermissionDenied(true)
        }
    }

    val sharedPrefs = remember(context) {
        context.getSharedPreferences("voice_translation_prefs", Context.MODE_PRIVATE)
    }
    var hasSeenTutorial by remember {
        mutableStateOf(sharedPrefs.getBoolean("hasSeenVoiceTutorial", false))
    }
    var showTutorialSheet by remember {
        mutableStateOf(!hasSeenTutorial)
    }

    if (showTutorialSheet) {
        VoiceTranslationTutorialSheet(
            onDismissRequest = {
                sharedPrefs.edit().putBoolean("hasSeenVoiceTutorial", true).apply()
                hasSeenTutorial = true
                showTutorialSheet = false
            },
            onStartPractice = {
                sharedPrefs.edit().putBoolean("hasSeenVoiceTutorial", true).apply()
                hasSeenTutorial = true
                showTutorialSheet = false
            },
            onPlaySampleAudio = {
                viewModel.speakSampleSentence()
            }
        )
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = "即時語音翻譯",
                        style = EnglishCoachTypography.screenTitle,
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(
                            imageVector = EnglishCoachIcons.ArrowBack,
                            contentDescription = "返回",
                            tint = EnglishCoachColors.Purple
                        )
                    }
                },
                actions = {
                    IconButton(onClick = { showTutorialSheet = true }) {
                        Icon(
                            imageVector = EnglishCoachIcons.Info,
                            contentDescription = "教學介紹",
                            tint = EnglishCoachColors.Purple
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = EnglishCoachColors.Surface
                )
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal, vertical = EnglishCoachSpacing.md),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            // 1. Quota / Premium Status Banner
            QuotaStatusBanner(
                isPremiumUser = isPremiumUser,
                remainingFree = remainingFree,
                effectiveDailyLimit = viewModel.usageManager.effectiveDailyFreeLimit,
                canClaimRewardedTranslations = viewModel.usageManager.canClaimRewardedTranslations,
                hasClaimedRewardedToday = viewModel.usageManager.hasClaimedRewardedToday,
                isAdLoading = isAdLoading,
                onWatchRewardedAd = onWatchRewardedAd,
                onUpgradeClicked = onOpenPaywall
            )

            // One-time Reward Unlock Success Notification
            if (showRewardedUnlockSuccess) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.secondaryCard,
                    colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                    border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Green.copy(alpha = 0.5f))
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = EnglishCoachSpacing.md, vertical = EnglishCoachSpacing.sm),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.CheckCircle,
                                contentDescription = null,
                                tint = EnglishCoachColors.Green,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = "🎉 已解鎖額外 10 句翻譯！",
                                style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                                color = EnglishCoachColors.TextPrimary
                            )
                        }
                        TextButton(onClick = { viewModel.dismissRewardedSuccessPrompt() }) {
                            Text(text = "好的", style = EnglishCoachTypography.caption, color = EnglishCoachColors.Purple)
                        }
                    }
                }
            }

            // 2. Translation Direction Selector (Pill Card)
            DirectionSelectorCard(
                direction = direction,
                onToggle = { viewModel.toggleDirection() }
            )

            // 3. Recognized Speech Original Text Card
            OriginalTextCard(
                direction = direction,
                text = recognizedText,
                isRecording = isRecording,
                soundLevel = soundLevel,
                onSpeak = { viewModel.speakOriginal() },
                onClear = { viewModel.clearAll() },
                onCopy = {
                    copyToClipboard(context, recognizedText)
                    Toast.makeText(context, "已複製原文", Toast.LENGTH_SHORT).show()
                }
            )

            // 4. Translation Result Card
            TranslationResultCard(
                direction = direction,
                text = translatedText,
                isTranslating = isTranslating,
                isSpeaking = isSpeaking,
                isMockResult = isMockResult,
                onSpeak = { viewModel.speakTranslation() },
                onCopy = {
                    copyToClipboard(context, translatedText)
                    Toast.makeText(context, "已複製翻譯結果", Toast.LENGTH_SHORT).show()
                }
            )

            // 5. Error & Status Messages
            AnimatedVisibility(visible = errorMessage != null, enter = fadeIn(), exit = fadeOut()) {
                errorMessage?.let { err ->
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = EnglishCoachShapes.card,
                        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Red.copy(alpha = 0.1f)),
                        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Red.copy(alpha = 0.3f))
                    ) {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(EnglishCoachSpacing.md)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(
                                    imageVector = EnglishCoachIcons.Warning,
                                    contentDescription = "錯誤",
                                    tint = EnglishCoachColors.Red,
                                    modifier = Modifier.size(20.dp)
                                )
                                Spacer(modifier = Modifier.width(EnglishCoachSpacing.sm))
                                Text(
                                    text = err,
                                    style = EnglishCoachTypography.secondary,
                                    color = EnglishCoachColors.Red,
                                    modifier = Modifier.weight(1f)
                                )
                            }

                            if (err.contains("麥克風權限")) {
                                Spacer(modifier = Modifier.height(EnglishCoachSpacing.sm))
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.End
                                ) {
                                    OutlinedButton(
                                        onClick = {
                                            val intent = android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                                data = android.net.Uri.fromParts("package", context.packageName, null)
                                            }
                                            context.startActivity(intent)
                                        },
                                        colors = ButtonDefaults.outlinedButtonColors(
                                            contentColor = EnglishCoachColors.Purple
                                        )
                                    ) {
                                        Icon(
                                            imageVector = EnglishCoachIcons.Settings,
                                            contentDescription = "前往系統設定",
                                            modifier = Modifier.size(16.dp)
                                        )
                                        Spacer(modifier = Modifier.width(EnglishCoachSpacing.xs))
                                        Text(
                                            text = "前往系統設定",
                                            style = EnglishCoachTypography.secondary
                                        )
                                    }
                                }
                            }

                            if (recognizedText.isNotBlank() && !isTranslating) {
                                Spacer(modifier = Modifier.height(EnglishCoachSpacing.sm))
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.End
                                ) {
                                    OutlinedButton(
                                        onClick = { viewModel.retryTranslation() },
                                        colors = ButtonDefaults.outlinedButtonColors(
                                            contentColor = EnglishCoachColors.Purple
                                        )
                                    ) {
                                        Icon(
                                            imageVector = EnglishCoachIcons.Refresh,
                                            contentDescription = "重試翻譯",
                                            modifier = Modifier.size(16.dp)
                                        )
                                        Spacer(modifier = Modifier.width(EnglishCoachSpacing.xs))
                                        Text(
                                            text = "重試翻譯",
                                            style = EnglishCoachTypography.secondary
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }

            AnimatedVisibility(visible = statusMessage != null && errorMessage == null, enter = fadeIn(), exit = fadeOut()) {
                statusMessage?.let { status ->
                    Text(
                        text = status,
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }

            Spacer(modifier = Modifier.height(EnglishCoachSpacing.md))

            // 6. Microphone Controls Section
            MicrophoneControlSection(
                isRecording = isRecording,
                isTranslating = isTranslating,
                onMicClicked = {
                    if (!viewModel.canTranslate) {
                        viewModel.startRecording()
                    } else if (isRecording) {
                        viewModel.stopRecordingAndTranslate()
                    } else {
                        val hasMicPermission = ContextCompat.checkSelfPermission(
                            context,
                            Manifest.permission.RECORD_AUDIO
                        ) == PackageManager.PERMISSION_GRANTED

                        if (hasMicPermission) {
                            viewModel.startRecording()
                        } else {
                            micPermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
                        }
                    }
                }
            )

            Spacer(modifier = Modifier.height(EnglishCoachSpacing.xxl))
        }

        if (showQuotaFinishedDialog) {
            androidx.compose.material3.AlertDialog(
                onDismissRequest = { viewModel.dismissQuotaFinishedDialog() },
                title = {
                    Text(
                        text = "今天的免費翻譯額度已使用完畢",
                        style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp),
                        color = EnglishCoachColors.TextPrimary,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth()
                    )
                },
                text = {
                    Column(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
                    ) {
                        com.andy.englishcoach.ui.celebration.AnimatedPurpleParrotHero(
                            size = 72.dp,
                            containerHeight = 100.dp
                        )

                        Text(
                            text = "你今天已經練習了不少英文！可以先結束今天的課程，也可以了解更多進階學習功能。",
                            style = EnglishCoachTypography.body,
                            color = EnglishCoachColors.TextSecondary,
                            textAlign = TextAlign.Center
                        )
                    }
                },
                confirmButton = {
                    Column(
                        modifier = Modifier.fillMaxWidth(),
                        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                    ) {
                        // Button 1: "今天就完成 🎉" -> goes to Purple Parrot celebration screen
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(46.dp)
                                .clip(EnglishCoachShapes.button)
                                .background(EnglishCoachGradients.greenBlue)
                                .clickable(role = Role.Button) {
                                    viewModel.dismissQuotaFinishedDialog()
                                    onNavigateToCelebration?.invoke() ?: onNavigateBack()
                                },
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = "今天就完成 🎉",
                                style = EnglishCoachTypography.button,
                                color = Color.White
                            )
                        }

                        // Button 2: Voluntary Rewarded Ad if eligible
                        if (viewModel.usageManager.canClaimRewardedTranslations && onWatchRewardedAd != null) {
                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(46.dp)
                                    .clip(EnglishCoachShapes.button)
                                    .then(
                                        if (isAdLoading) {
                                            Modifier.background(EnglishCoachColors.CardBorder.copy(alpha = 0.35f))
                                        } else {
                                            Modifier.background(EnglishCoachGradients.purpleOrange)
                                        }
                                    )
                                    .clickable(role = Role.Button, enabled = !isAdLoading) {
                                        viewModel.dismissQuotaFinishedDialog()
                                        onWatchRewardedAd()
                                    },
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = if (isAdLoading) "廣告載入中..." else "觀看廣告解鎖額外 10 句 ➜",
                                    style = EnglishCoachTypography.button.copy(fontSize = 13.sp),
                                    color = Color.White
                                )
                            }
                        }

                        // Button 3: "了解 Premium"
                        TextButton(
                            onClick = {
                                viewModel.openPaywallFromQuota()
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                text = "了解 Premium",
                                style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                                color = EnglishCoachColors.Purple
                            )
                        }

                        // Button 4: "返回首頁"
                        TextButton(
                            onClick = {
                                viewModel.dismissQuotaFinishedDialog()
                                onNavigateBack()
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                text = "返回首頁",
                                style = EnglishCoachTypography.caption,
                                color = EnglishCoachColors.TextSecondary
                            )
                        }
                    }
                },
                containerColor = EnglishCoachColors.Surface,
                shape = EnglishCoachShapes.card
            )
        }
    }
}

@Composable
private fun QuotaStatusBanner(
    isPremiumUser: Boolean,
    remainingFree: Int,
    effectiveDailyLimit: Int = com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager.MAX_DAILY_FREE_COUNT,
    canClaimRewardedTranslations: Boolean = false,
    hasClaimedRewardedToday: Boolean = false,
    isAdLoading: Boolean = false,
    onWatchRewardedAd: (() -> Unit)? = null,
    onUpgradeClicked: () -> Unit
) {
    if (isPremiumUser) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Purple.copy(alpha = 0.12f)),
            border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.3f))
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = EnglishCoachSpacing.lg, vertical = EnglishCoachSpacing.md),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Crown,
                    contentDescription = "Premium",
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(24.dp)
                )
                Spacer(modifier = Modifier.width(EnglishCoachSpacing.md))
                Column {
                    Text(
                        text = "尊榮會員尊享",
                        style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.Purple
                    )
                    Text(
                        text = "無限次雙向即時語音翻譯與專屬語音朗讀",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    } else {
        val isExhausted = remainingFree <= 0
        Card(
            modifier = Modifier
                .fillMaxWidth(),
            shape = EnglishCoachShapes.card,
            colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
            border = androidx.compose.foundation.BorderStroke(
                1.dp,
                if (isExhausted) EnglishCoachColors.Red.copy(alpha = 0.4f)
                else EnglishCoachColors.Purple.copy(alpha = 0.3f)
            )
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = EnglishCoachSpacing.lg, vertical = EnglishCoachSpacing.md),
                verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.weight(1f)
                    ) {
                        Icon(
                            imageVector = if (isExhausted) EnglishCoachIcons.Warning else EnglishCoachIcons.Crown,
                            contentDescription = "免費額度",
                            tint = if (isExhausted) EnglishCoachColors.Red else EnglishCoachColors.Purple,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(modifier = Modifier.width(EnglishCoachSpacing.sm))
                        Column {
                            Text(
                                text = if (isExhausted) "今日免費翻譯已用完 (0/$effectiveDailyLimit 句)"
                                else "今日免費翻譯剩餘 $remainingFree 句 (今日上限 $effectiveDailyLimit 句)",
                                style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                                color = if (isExhausted) EnglishCoachColors.Red else EnglishCoachColors.TextPrimary
                            )
                            Text(
                                text = if (isExhausted) {
                                    "今日翻譯額度已用完，可看廣告解鎖 +10 句，或升級解鎖無限次"
                                } else {
                                    "每日基礎 10 句，看廣告每次可 +10 句"
                                },
                                style = EnglishCoachTypography.caption,
                                color = EnglishCoachColors.TextSecondary
                            )
                        }
                    }

                    TextButton(onClick = onUpgradeClicked) {
                        Text(
                            text = if (isExhausted) "升級方案" else "升級解鎖",
                            style = EnglishCoachTypography.secondary.copy(fontWeight = FontWeight.Bold),
                            color = EnglishCoachColors.Purple
                        )
                    }
                }

                if (canClaimRewardedTranslations && onWatchRewardedAd != null) {
                    Spacer(modifier = Modifier.height(EnglishCoachSpacing.xs))
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(44.dp)
                            .clip(EnglishCoachShapes.button)
                            .background(if (isAdLoading) EnglishCoachColors.CardBorder.copy(alpha = 0.35f) else EnglishCoachColors.Orange.copy(alpha = 0.15f))
                            .clickable(
                                role = Role.Button,
                                enabled = !isAdLoading,
                                onClick = onWatchRewardedAd
                            ),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
                        ) {
                            if (isAdLoading) {
                                CircularProgressIndicator(
                                    modifier = Modifier.size(16.dp),
                                    strokeWidth = 2.dp,
                                    color = EnglishCoachColors.Purple
                                )
                                Text(
                                    text = "廣告載入中...",
                                    style = EnglishCoachTypography.button.copy(fontSize = 13.sp),
                                    color = EnglishCoachColors.TextSecondary
                                )
                            } else {
                                Icon(
                                    imageVector = EnglishCoachIcons.PlayArrow,
                                    contentDescription = null,
                                    tint = EnglishCoachColors.Orange,
                                    modifier = Modifier.size(18.dp)
                                )
                                Text(
                                    text = "觀看廣告解鎖 +10 句",
                                    style = EnglishCoachTypography.button.copy(fontSize = 13.sp),
                                    color = EnglishCoachColors.Orange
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
private fun DirectionSelectorCard(
    direction: com.andy.englishcoach.translation.model.TranslationDirection,
    onToggle: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable { onToggle() },
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.CardBorder),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = EnglishCoachSpacing.lg, vertical = EnglishCoachSpacing.md),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            // Source Language
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier.weight(1f)
            ) {
                Text(text = direction.sourceFlag, fontSize = 22.sp)
                Spacer(modifier = Modifier.width(EnglishCoachSpacing.sm))
                Column {
                    Text(
                        text = "輸入語言",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                    Text(
                        text = direction.sourceTitle,
                        style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }

            // Swap Button
            IconButton(
                onClick = onToggle,
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.SwapHoriz,
                    contentDescription = "切換翻譯方向",
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(22.dp)
                )
            }

            // Target Language
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.End,
                modifier = Modifier.weight(1f)
            ) {
                Column(horizontalAlignment = Alignment.End) {
                    Text(
                        text = "翻譯目標",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                    Text(
                        text = direction.targetTitle,
                        style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.Bold),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
                Spacer(modifier = Modifier.width(EnglishCoachSpacing.sm))
                Text(text = direction.targetFlag, fontSize = 22.sp)
            }
        }
    }
}

@Composable
private fun OriginalTextCard(
    direction: com.andy.englishcoach.translation.model.TranslationDirection,
    text: String,
    isRecording: Boolean,
    soundLevel: Float = 0f,
    onSpeak: () -> Unit = {},
    onClear: () -> Unit,
    onCopy: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = androidx.compose.foundation.BorderStroke(1.dp, EnglishCoachColors.CardBorder)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = "語音辨識原文 (${direction.sourceTitle})",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                        color = EnglishCoachColors.TextSecondary
                    )
                }

                if (text.isNotBlank()) {
                    Row {
                        IconButton(onClick = onSpeak, modifier = Modifier.size(32.dp)) {
                            Icon(
                                imageVector = EnglishCoachIcons.Volume,
                                contentDescription = "朗讀原文",
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(18.dp)
                            )
                        }
                        IconButton(onClick = onCopy, modifier = Modifier.size(32.dp)) {
                            Icon(
                                imageVector = EnglishCoachIcons.ContentCopy,
                                contentDescription = "複製",
                                tint = EnglishCoachColors.TextSecondary,
                                modifier = Modifier.size(16.dp)
                            )
                        }
                        IconButton(onClick = onClear, modifier = Modifier.size(32.dp)) {
                            Icon(
                                imageVector = EnglishCoachIcons.Close,
                                contentDescription = "清除",
                                tint = EnglishCoachColors.TextSecondary,
                                modifier = Modifier.size(16.dp)
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(EnglishCoachSpacing.sm))

            if (isRecording) {
                Column(verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(10.dp)
                                .clip(CircleShape)
                                .background(EnglishCoachColors.Red)
                        )
                        Spacer(modifier = Modifier.width(EnglishCoachSpacing.xs))
                        Text(
                            text = text.ifBlank { "正在聆聽語音中，請對麥克風說話…" },
                            style = EnglishCoachTypography.bodyMedium.copy(
                                color = if (text.isBlank()) EnglishCoachColors.TextSecondary else EnglishCoachColors.TextPrimary,
                                fontWeight = if (text.isBlank()) FontWeight.Normal else FontWeight.Medium
                            )
                        )
                    }
                    // Live audio RMS bar visualizer (iOS VoiceTranslationView parity)
                    val level = soundLevel.coerceIn(0f, 1f)
                    val weights = listOf(0.45f, 0.7f, 0.9f, 1.0f, 0.9f, 0.7f, 0.45f)
                    Row(
                        modifier = Modifier.height(22.dp),
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        weights.forEach { mult ->
                            val barHeight = (5f + (16f * level * mult)).dp
                            Box(
                                modifier = Modifier
                                    .width(4.dp)
                                    .height(barHeight)
                                    .clip(RoundedCornerShape(2.dp))
                                    .background(EnglishCoachColors.Purple.copy(alpha = 0.85f))
                            )
                        }
                    }
                }
            } else {
                Text(
                    text = text.ifBlank { "點擊下方麥克風，即可開始語音輸入辨識…" },
                    style = EnglishCoachTypography.bodyLarge.copy(
                        fontSize = 17.sp,
                        color = if (text.isBlank()) EnglishCoachColors.TextSecondary.copy(alpha = 0.6f) else EnglishCoachColors.TextPrimary,
                        lineHeight = 24.sp
                    )
                )
            }
        }
    }
}

@Composable
private fun TranslationResultCard(
    direction: com.andy.englishcoach.translation.model.TranslationDirection,
    text: String,
    isTranslating: Boolean,
    isSpeaking: Boolean = false,
    isMockResult: Boolean,
    onSpeak: () -> Unit,
    onCopy: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(
            containerColor = if (text.isNotBlank()) EnglishCoachColors.Purple.copy(alpha = 0.05f)
            else EnglishCoachColors.Surface
        ),
        border = androidx.compose.foundation.BorderStroke(
            1.dp,
            if (text.isNotBlank()) EnglishCoachColors.Purple.copy(alpha = 0.3f)
            else EnglishCoachColors.CardBorder
        )
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = "即時翻譯結果 (${direction.targetTitle})",
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                        color = if (text.isNotBlank()) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary
                    )
                    if (BuildConfig.DEBUG && isMockResult) {
                        Spacer(modifier = Modifier.width(EnglishCoachSpacing.xs))
                        Box(
                            modifier = Modifier
                                .clip(EnglishCoachShapes.chip)
                                .background(EnglishCoachColors.Orange.copy(alpha = 0.15f))
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = "模擬翻譯",
                                style = EnglishCoachTypography.caption.copy(fontSize = 10.sp),
                                color = EnglishCoachColors.Orange
                            )
                        }
                    }
                }

                if (text.isNotBlank()) {
                    Row {
                        IconButton(onClick = onSpeak, modifier = Modifier.size(32.dp)) {
                            Icon(
                                imageVector = EnglishCoachIcons.Volume,
                                contentDescription = if (isSpeaking) "停止朗讀" else "朗讀發音",
                                tint = if (isSpeaking) EnglishCoachColors.Orange else EnglishCoachColors.Purple,
                                modifier = Modifier.size(18.dp)
                            )
                        }
                        IconButton(onClick = onCopy, modifier = Modifier.size(32.dp)) {
                            Icon(
                                imageVector = EnglishCoachIcons.ContentCopy,
                                contentDescription = "複製翻譯",
                                tint = EnglishCoachColors.TextSecondary,
                                modifier = Modifier.size(16.dp)
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(EnglishCoachSpacing.sm))

            if (isTranslating) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.sm)
                ) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(18.dp),
                        strokeWidth = 2.5.dp,
                        color = EnglishCoachColors.Purple
                    )
                    Text(
                        text = "正在進行即時翻譯中…",
                        style = EnglishCoachTypography.bodyMedium,
                        color = EnglishCoachColors.Purple
                    )
                }
            } else {
                Text(
                    text = text.ifBlank { "翻譯結果將自動呈現於此處…" },
                    style = EnglishCoachTypography.bodyLarge.copy(
                        fontSize = 18.sp,
                        fontWeight = if (text.isNotBlank()) FontWeight.SemiBold else FontWeight.Normal,
                        color = if (text.isBlank()) EnglishCoachColors.TextSecondary.copy(alpha = 0.6f) else EnglishCoachColors.TextPrimary,
                        lineHeight = 26.sp
                    )
                )
            }
        }
    }
}

@Composable
private fun MicrophoneControlSection(
    isRecording: Boolean,
    isTranslating: Boolean,
    onMicClicked: () -> Unit
) {
    val infiniteTransition = rememberInfiniteTransition(label = "MicPulse")
    val pulseScale by infiniteTransition.animateFloat(
        initialValue = 1f,
        targetValue = 1.25f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 800, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "PulseScale"
    )

    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            modifier = Modifier.size(96.dp),
            contentAlignment = Alignment.Center
        ) {
            // Animated outer pulsing halo when recording
            if (isRecording) {
                Box(
                    modifier = Modifier
                        .size(88.dp)
                        .scale(pulseScale)
                        .clip(CircleShape)
                        .background(EnglishCoachColors.Red.copy(alpha = 0.25f))
                )
            }

            // Core circular microphone button
            Box(
                modifier = Modifier
                    .size(72.dp)
                    .clip(CircleShape)
                    .background(
                        if (isRecording) EnglishCoachColors.Red
                        else EnglishCoachColors.Purple
                    )
                    .clickable(enabled = !isTranslating) { onMicClicked() },
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = if (isRecording) EnglishCoachIcons.Close else EnglishCoachIcons.Mic,
                    contentDescription = if (isRecording) "停止錄音並翻譯" else "開始錄音",
                    tint = Color.White,
                    modifier = Modifier.size(34.dp)
                )
            }
        }

        Spacer(modifier = Modifier.height(EnglishCoachSpacing.sm))

        Text(
            text = when {
                isTranslating -> "正在翻譯中，請稍候…"
                isRecording -> "正在聆聽中 · 點擊停止並立即翻譯"
                else -> "點擊麥克風開始說話"
            },
            style = EnglishCoachTypography.bodyMedium.copy(
                fontWeight = if (isRecording) FontWeight.Bold else FontWeight.Normal
            ),
            color = if (isRecording) EnglishCoachColors.Red else EnglishCoachColors.TextSecondary,
            textAlign = TextAlign.Center
        )
    }
}

private fun copyToClipboard(context: Context, text: String) {
    if (text.isBlank()) return
    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    val clip = ClipData.newPlainText("EnglishCoach Translation", text)
    clipboard.setPrimaryClip(clip)
}
