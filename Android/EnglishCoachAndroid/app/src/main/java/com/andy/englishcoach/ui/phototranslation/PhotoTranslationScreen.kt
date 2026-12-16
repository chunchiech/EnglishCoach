package com.andy.englishcoach.ui.phototranslation

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTransformGestures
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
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
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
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
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.andy.englishcoach.phototranslation.OcrTextBlock
import com.andy.englishcoach.phototranslation.PhotoTranslationHistoryItem
import com.andy.englishcoach.phototranslation.PhotoTranslationPhase
import com.andy.englishcoach.phototranslation.PhotoTranslationUiState
import com.andy.englishcoach.phototranslation.PhotoTranslationViewModel
import com.andy.englishcoach.phototranslation.TranslatedTextBlock
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Photo & Screenshot OCR + English -> Traditional Chinese Translation Screen.
 * - Uses Android Photo Picker (no gallery permission required) and TakePicture + FileProvider.
 * - Executes OCR (ML Kit Text Recognition v2) and translation (ML Kit Translate) strictly on device.
 * - Cleans up temporary files and cancels active work on screen disposal.
 */
@Composable
fun PhotoTranslationScreen(
    viewModel: PhotoTranslationViewModel,
    onNavigateBack: () -> Unit,
    isPremium: Boolean = false,
    onSaveWord: ((String) -> Unit)? = null,
    onWatchRewardedAd: ((() -> Unit) -> Unit)? = null,
    onOpenPaywall: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val state by viewModel.uiState.collectAsState()
    val historyItems by viewModel.historyItems.collectAsState()
    val context = LocalContext.current
    val privacyManager = remember(context) {
        com.andy.englishcoach.translation.usage.TranslationPrivacyManager.create(context)
    }
    var showPrivacyConsent by remember { mutableStateOf(false) }
    var pendingActionAfterConsent by remember { mutableStateOf<(() -> Unit)?>(null) }

    // Cancel running OCR/translation and clear ephemeral cache files when leaving screen
    DisposableEffect(Unit) {
        onDispose {
            viewModel.onScreenDisposed()
        }
    }

    LaunchedEffect(state.phase, state.fullTranslatedText, state.errorMessage) {
        if (state.phase == PhotoTranslationPhase.SUCCESS || state.phase == PhotoTranslationPhase.ERROR) {
            android.util.Log.i(
                "M17PhotoDiag",
                "stage=ui_result_rendered phase=${state.phase} translated_length=${state.fullTranslatedText.length} error=${state.errorMessage?.take(80)}"
            )
        }
    }

    // Android Photo Picker (supports JPG/JPEG/PNG without requiring storage permissions)
    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia()
    ) { uri ->
        viewModel.onGalleryImageSelected(uri)
    }

    // Native TakePicture contract backed by private cache FileProvider URI
    val takePictureLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.TakePicture()
    ) { success ->
        viewModel.onCameraCaptureResult(success)
    }

    val launchCameraDirect: () -> Unit = {
        val tempUri = viewModel.prepareCameraCaptureUri()
        if (tempUri != null) {
            try {
                takePictureLauncher.launch(tempUri)
            } catch (_: ActivityNotFoundException) {
                viewModel.onCameraCaptureResult(false)
                Toast.makeText(context, "目前裝置找不到可用的相機應用程式", Toast.LENGTH_SHORT).show()
            }
        }
    }

    val launchGallery: () -> Unit = {
        val action = {
            try {
                photoPickerLauncher.launch(
                    PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                )
            } catch (_: ActivityNotFoundException) {
                Toast.makeText(context, "目前裝置無法開啟相簿選擇器", Toast.LENGTH_SHORT).show()
            }
        }
        if (privacyManager.isConsentGranted) {
            action()
        } else {
            pendingActionAfterConsent = action
            showPrivacyConsent = true
        }
    }

    val launchCamera: () -> Unit = {
        if (privacyManager.isConsentGranted) {
            launchCameraDirect()
        } else {
            pendingActionAfterConsent = launchCameraDirect
            showPrivacyConsent = true
        }
    }

    if (showPrivacyConsent) {
        com.andy.englishcoach.ui.translation.TranslationPrivacyConsentDialog(
            onAccept = {
                privacyManager.grantConsent()
                showPrivacyConsent = false
                pendingActionAfterConsent?.invoke()
                pendingActionAfterConsent = null
            },
            onDecline = {
                showPrivacyConsent = false
                pendingActionAfterConsent = null
            }
        )
    }

    val copyToClipboard: (String, String) -> Unit = { label, text ->
        if (text.isNotBlank()) {
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
            clipboard?.setPrimaryClip(ClipData.newPlainText(label, text))
            Toast.makeText(context, "已複製$label", Toast.LENGTH_SHORT).show()
        }
    }

    PhotoTranslationContent(
        state = state,
        historyItems = historyItems,
        onNavigateBack = {
            viewModel.onScreenDisposed()
            onNavigateBack()
        },
        onPickGallery = launchGallery,
        onTakePhoto = launchCamera,
        onReRecognize = { viewModel.reRecognizeCurrentImage() },
        onRetry = { viewModel.retryCurrentImage() },
        onCopyOriginal = { copyToClipboard("英文原文", state.fullOriginalText) },
        onCopyTranslation = { copyToClipboard("繁體中文翻譯", state.fullTranslatedText) },
        onCopyBilingual = {
            val paired = state.translatedBlocks.joinToString("\n\n") { block ->
                "${block.originalText}\n${block.translatedText}"
            }
            copyToClipboard("雙語對照", paired)
        },
        onSpeakOriginal = { viewModel.speakOriginal(it) },
        onSpeakTranslation = { viewModel.speakTranslation(it) },
        onApplyEditedOriginal = { viewModel.applyEditedTextAndRetranslate(it) },
        onDeleteHistoryItem = { viewModel.deleteHistoryItem(it) },
        onClearHistory = { viewModel.clearHistory() },
        onCopyHistoryText = { label, text -> copyToClipboard(label, text) },
        onToggleDirection = { viewModel.toggleDirection() },
        onToggleDisplayMode = { viewModel.toggleDisplayMode() },
        onSaveWord = onSaveWord,
        isPremium = isPremium,
        onWatchRewardedAd = onWatchRewardedAd?.let { trigger ->
            {
                trigger {
                    viewModel.grantRewardedQuota(java.util.UUID.randomUUID().toString())
                }
            }
        },
        onOpenPaywall = onOpenPaywall,
        modifier = modifier
    )
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun PhotoTranslationContent(
    state: PhotoTranslationUiState,
    onNavigateBack: () -> Unit,
    onPickGallery: () -> Unit,
    onTakePhoto: () -> Unit,
    onReRecognize: () -> Unit,
    onRetry: () -> Unit,
    onCopyOriginal: () -> Unit,
    onCopyTranslation: () -> Unit,
    modifier: Modifier = Modifier,
    historyItems: List<PhotoTranslationHistoryItem> = emptyList(),
    onCopyBilingual: () -> Unit = onCopyTranslation,
    onSpeakOriginal: (String) -> Unit = {},
    onSpeakTranslation: (String) -> Unit = {},
    onApplyEditedOriginal: (String) -> Unit = {},
    onDeleteHistoryItem: (String) -> Unit = {},
    onClearHistory: () -> Unit = {},
    onCopyHistoryText: (String, String) -> Unit = { _, _ -> },
    onToggleDirection: () -> Unit = {},
    onToggleDisplayMode: () -> Unit = {},
    onSaveWord: ((String) -> Unit)? = null,
    isPremium: Boolean = false,
    onWatchRewardedAd: (() -> Unit)? = null,
    onOpenPaywall: (() -> Unit)? = null
) {
    val scrollState = rememberScrollState()
    var showEditDialog by remember { mutableStateOf(false) }
    var editedTextDraft by remember { mutableStateOf("") }
    var showHistoryDialog by remember { mutableStateOf(false) }
    var selectedHistoryItem by remember { mutableStateOf<PhotoTranslationHistoryItem?>(null) }
    var showZoomPreview by remember { mutableStateOf(false) }
    var selectedDetectedWord by remember { mutableStateOf<String?>(null) }

    if (showEditDialog) {
        AlertDialog(
            onDismissRequest = { showEditDialog = false },
            title = { Text("編輯原文並重新翻譯", fontWeight = FontWeight.Bold) },
            text = {
                OutlinedTextField(
                    value = editedTextDraft,
                    onValueChange = { editedTextDraft = it },
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 120.dp, max = 260.dp),
                    placeholder = { Text("輸入或修正英文原文（以空白行分段）") }
                )
            },
            confirmButton = {
                Button(
                    onClick = {
                        showEditDialog = false
                        onApplyEditedOriginal(editedTextDraft)
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("重新翻譯", color = Color.White)
                }
            },
            dismissButton = {
                TextButton(onClick = { showEditDialog = false }) {
                    Text("取消", color = EnglishCoachColors.TextSecondary)
                }
            }
        )
    }

    if (showHistoryDialog) {
        AlertDialog(
            onDismissRequest = {
                selectedHistoryItem = null
                showHistoryDialog = false
            },
            title = {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = if (selectedHistoryItem != null) "歷史翻譯詳情" else "翻譯歷史（僅文字）",
                        fontWeight = FontWeight.Bold,
                        fontSize = 17.sp
                    )
                    if (selectedHistoryItem == null && historyItems.isNotEmpty()) {
                        TextButton(onClick = onClearHistory) {
                            Text("清空", color = EnglishCoachColors.Red, fontSize = 13.sp)
                        }
                    }
                }
            },
            text = {
                val activeItem = selectedHistoryItem
                if (activeItem != null) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(max = 360.dp)
                            .verticalScroll(rememberScrollState()),
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Text("辨識原文", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = EnglishCoachColors.Purple)
                        Text(activeItem.originalText, style = EnglishCoachTypography.bodyMedium, color = EnglishCoachColors.TextPrimary)
                        HorizontalDivider()
                        Text("翻譯結果", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = EnglishCoachColors.Purple)
                        Text(activeItem.translatedText, style = EnglishCoachTypography.bodyMedium, color = EnglishCoachColors.TextPrimary)
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.End
                        ) {
                            TextButton(onClick = { onCopyHistoryText("原文", activeItem.originalText) }) {
                                Text("複製原文", fontSize = 12.sp, color = EnglishCoachColors.Purple)
                            }
                            TextButton(onClick = { onCopyHistoryText("翻譯", activeItem.translatedText) }) {
                                Text("複製譯文", fontSize = 12.sp, color = EnglishCoachColors.Purple)
                            }
                        }
                    }
                } else if (historyItems.isEmpty()) {
                    Text(
                        text = "尚無照片翻譯歷史紀錄。\n本功能僅在本機保存翻譯文字，不保存任何照片。",
                        style = EnglishCoachTypography.bodyMedium,
                        color = EnglishCoachColors.TextSecondary
                    )
                } else {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(max = 360.dp)
                            .verticalScroll(rememberScrollState()),
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        historyItems.forEach { item ->
                            Card(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { selectedHistoryItem = item },
                                shape = RoundedCornerShape(12.dp),
                                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Background)
                            ) {
                                Column(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(10.dp),
                                    verticalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    Text(
                                        text = item.originalText,
                                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                                        color = EnglishCoachColors.TextSecondary,
                                        maxLines = 2
                                    )
                                    Text(
                                        text = item.translatedText,
                                        style = EnglishCoachTypography.bodyMedium.copy(
                                            fontSize = 13.sp,
                                            fontWeight = FontWeight.SemiBold
                                        ),
                                        color = EnglishCoachColors.TextPrimary,
                                        maxLines = 3
                                    )
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.End
                                    ) {
                                        TextButton(onClick = { onCopyHistoryText("歷史翻譯", item.translatedText) }) {
                                            Text("複製", fontSize = 12.sp, color = EnglishCoachColors.Purple)
                                        }
                                        TextButton(onClick = { onDeleteHistoryItem(item.id) }) {
                                            Text("刪除", fontSize = 12.sp, color = EnglishCoachColors.Red)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            },
            confirmButton = {
                if (selectedHistoryItem != null) {
                    TextButton(onClick = { selectedHistoryItem = null }) {
                        Text("返回列表", color = EnglishCoachColors.Purple, fontWeight = FontWeight.Bold)
                    }
                } else {
                    TextButton(onClick = { showHistoryDialog = false }) {
                        Text("關閉", color = EnglishCoachColors.Purple, fontWeight = FontWeight.Bold)
                    }
                }
            }
        )
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        containerColor = EnglishCoachColors.Background,
        topBar = {
            CenterAlignedTopAppBar(
                title = {
                    Text(
                        text = "照片與截圖翻譯",
                        style = EnglishCoachTypography.screenTitle.copy(
                            fontSize = 17.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                },
                navigationIcon = {
                    TextButton(onClick = onNavigateBack) {
                        Text(
                            text = "關閉",
                            fontSize = 16.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Purple
                        )
                    }
                },
                actions = {
                    IconButton(onClick = { showHistoryDialog = true }) {
                        Icon(
                            imageVector = EnglishCoachIcons.History,
                            contentDescription = "翻譯歷史",
                            tint = EnglishCoachColors.Purple
                        )
                    }
                    if (!isPremium && onOpenPaywall != null) {
                        Row(
                            modifier = Modifier
                                .padding(end = 10.dp)
                                .clip(EnglishCoachShapes.pill)
                                .clickable(role = Role.Button, onClick = onOpenPaywall)
                                .padding(horizontal = 6.dp, vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Crown,
                                contentDescription = "PRO",
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(13.dp)
                            )
                            Text(
                                text = "PRO",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
                    containerColor = EnglishCoachColors.Background
                )
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(scrollState)
                .padding(horizontal = EnglishCoachSpacing.screenHorizontal)
                .padding(top = EnglishCoachSpacing.sm, bottom = EnglishCoachSpacing.xxxl),
            verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.lg)
        ) {
            PhotoHeaderInfoCard(
                state = state,
                isPremium = isPremium,
                onToggleDirection = onToggleDirection,
                onWatchRewardedAd = onWatchRewardedAd
            )

            if (state.phase == PhotoTranslationPhase.EMPTY) {
                EmptyPhotoTranslationCard(
                    onPickGallery = onPickGallery,
                    onTakePhoto = onTakePhoto
                )
            } else {
                // 1. Selected image preview + quick re-select / retake / re-recognize toolbar
                ImagePreviewCard(
                    state = state,
                    onPickGallery = onPickGallery,
                    onTakePhoto = onTakePhoto,
                    onReRecognize = onReRecognize,
                    onZoomPreview = { showZoomPreview = true }
                )

                // 2. Loading / Status Indicator
                if (state.isBusy) {
                    ProcessingStatusCard(
                        phase = state.phase,
                        statusMessage = state.statusMessage
                    )
                }

                // 3. OCR Empty Friendly Card
                if (state.phase == PhotoTranslationPhase.OCR_EMPTY) {
                    OcrEmptyCard(
                        onPickGallery = onPickGallery,
                        onTakePhoto = onTakePhoto,
                        onReRecognize = onReRecognize
                    )
                }

                // 4. Error & Retry Card
                if (state.phase == PhotoTranslationPhase.ERROR) {
                    ErrorRetryCard(
                        message = state.errorMessage ?: "處理失敗，請稍後再試。",
                        canRetry = state.canRetry,
                        onRetry = onRetry,
                        onPickGallery = onPickGallery
                    )
                }

                // 5. Intermediate OCR Preview while checking/downloading model or translating
                if (state.hasOcrText && !state.hasTranslationResult && state.phase != PhotoTranslationPhase.ERROR) {
                    OcrPreviewSection(
                        blocks = state.ocrBlocks,
                        onCopyOriginal = onCopyOriginal
                    )
                }

                // 6. Final Paired Translation Result (Original + Traditional Chinese per block)
                if (state.hasTranslationResult) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(
                            selected = !state.showFullTextMode,
                            onClick = { if (state.showFullTextMode) onToggleDisplayMode() },
                            label = { Text("段落對照") }
                        )
                        FilterChip(
                            selected = state.showFullTextMode,
                            onClick = { if (!state.showFullTextMode) onToggleDisplayMode() },
                            label = { Text("全文對照") }
                        )
                    }

                    if (state.showFullTextMode) {
                        androidx.compose.foundation.text.selection.SelectionContainer {
                            Card(
                                modifier = Modifier.fillMaxWidth(),
                                shape = EnglishCoachShapes.card,
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                            ) {
                                Column(
                                    modifier = Modifier.padding(16.dp),
                                    verticalArrangement = Arrangement.spacedBy(10.dp)
                                ) {
                                    Text("全文原文", style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold), color = EnglishCoachColors.Purple)
                                    Text(state.fullOriginalText, style = EnglishCoachTypography.body)
                                    HorizontalDivider()
                                    Text("全文翻譯", style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold), color = EnglishCoachColors.Purple)
                                    Text(state.fullTranslatedText, style = EnglishCoachTypography.body)
                                }
                            }
                        }
                    } else {
                        androidx.compose.foundation.text.selection.SelectionContainer {
                            TranslationResultsSection(
                                translatedBlocks = state.translatedBlocks,
                                onCopyOriginal = onCopyOriginal,
                                onCopyTranslation = onCopyTranslation,
                                onCopyBilingual = onCopyBilingual,
                                onEditOriginal = {
                                    editedTextDraft = state.fullOriginalText
                                    showEditDialog = true
                                },
                                onSpeakOriginal = onSpeakOriginal,
                                onSpeakTranslation = onSpeakTranslation
                            )
                        }
                    }

                    if (state.detectedEnglishWords.isNotEmpty()) {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = EnglishCoachShapes.secondaryCard,
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                        ) {
                            Column(
                                modifier = Modifier.padding(14.dp),
                                verticalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Text(
                                    text = "偵測到的英文單字（點擊發音或收藏）",
                                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                                    color = EnglishCoachColors.Purple
                                )
                                FlowRow(
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    verticalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    state.detectedEnglishWords.forEach { word ->
                                        FilterChip(
                                            selected = false,
                                            onClick = { selectedDetectedWord = word },
                                            label = { Text(word, fontSize = 12.sp) }
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showZoomPreview && state.previewBitmap != null && !state.previewBitmap.isRecycled) {
        ZoomableImagePreviewDialog(
            bitmap = state.previewBitmap,
            onDismiss = { showZoomPreview = false }
        )
    }

    selectedDetectedWord?.let { word ->
        AlertDialog(
            onDismissRequest = { selectedDetectedWord = null },
            title = { Text(word, fontWeight = FontWeight.Bold) },
            text = { Text("可聆聽此單字發音，或加入「個人單字收藏」透過 SM-2 演算法定期複習。") },
            confirmButton = {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    TextButton(onClick = { onSpeakOriginal(word) }) {
                        Text("發音", color = EnglishCoachColors.Purple)
                    }
                    if (onSaveWord != null) {
                        Button(
                            onClick = {
                                onSaveWord(word)
                                selectedDetectedWord = null
                            },
                            colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                        ) {
                            Text("加入個人收藏", color = Color.White)
                        }
                    }
                }
            },
            dismissButton = {
                TextButton(onClick = { selectedDetectedWord = null }) {
                    Text("關閉")
                }
            }
        )
    }
}

@Composable
private fun PhotoHeaderInfoCard(
    state: PhotoTranslationUiState,
    isPremium: Boolean,
    onToggleDirection: () -> Unit,
    onWatchRewardedAd: (() -> Unit)?
) {
    val isEnglishToChinese = state.direction == com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE
    val directionText = if (isEnglishToChinese) "英文 → 繁體中文" else "繁體中文 → 英文"

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(
                            Brush.linearGradient(
                                listOf(
                                    EnglishCoachColors.Purple.copy(alpha = 0.15f),
                                    EnglishCoachColors.Blue.copy(alpha = 0.15f)
                                )
                            )
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Camera,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(22.dp)
                    )
                }

                Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    Text(
                        text = "照片與截圖翻譯",
                        fontSize = 15.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.TextPrimary
                    )
                    Text(
                        text = "目前僅支援繁體中文與英文互相翻譯。其他語言暫不支援。",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                        color = EnglishCoachColors.Purple
                    )
                }
            }

            // Translation Direction Row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
                    .clickable(role = Role.Button, onClick = onToggleDirection)
                    .padding(horizontal = 10.dp, vertical = 7.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.SwapHoriz,
                        contentDescription = null,
                        tint = EnglishCoachColors.Purple,
                        modifier = Modifier.size(14.dp)
                    )
                    Text(
                        text = "目前方向：$directionText",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple
                    )
                }

                if (state.isAutoDetectLanguage) {
                    Text(
                        text = "自動偵測中",
                        fontSize = 10.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.Purple,
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.15f))
                            .padding(horizontal = 6.dp, vertical = 3.dp)
                    )
                }
            }

            // Daily Quota Row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(EnglishCoachColors.SurfaceVariant.copy(alpha = 0.55f))
                    .padding(horizontal = 10.dp, vertical = 7.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(
                    modifier = Modifier.weight(1f),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = if (isPremium) EnglishCoachIcons.Crown else EnglishCoachIcons.Sparkles,
                        contentDescription = null,
                        tint = if (isPremium) EnglishCoachColors.Purple else EnglishCoachColors.TextSecondary,
                        modifier = Modifier.size(14.dp)
                    )
                    if (isPremium) {
                        Text(
                            text = "PRO 無限翻譯",
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Purple
                        )
                    } else {
                        Text(
                            text = buildString {
                                append("今日免費翻譯：${state.freeRemainingCount} / 10")
                                if (state.bonusQuota > 0) {
                                    append(" (廣告額度：+${state.bonusQuota})")
                                }
                            },
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = if (state.freeRemainingCount > 0) EnglishCoachColors.TextPrimary else EnglishCoachColors.Red
                        )
                    }
                }

                if (!isPremium && onWatchRewardedAd != null) {
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                            .clickable(role = Role.Button, onClick = onWatchRewardedAd)
                            .padding(horizontal = 8.dp, vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(3.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.PlayCircle,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(13.dp)
                        )
                        Text(
                            text = "觀看廣告・增加 10 次",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun EmptyPhotoTranslationCard(
    onPickGallery: () -> Unit,
    onTakePhoto: () -> Unit
) {
    val dashColor = EnglishCoachColors.Purple.copy(alpha = 0.4f)
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(EnglishCoachColors.Purple.copy(alpha = 0.05f))
            .drawBehind {
                drawRoundRect(
                    color = dashColor,
                    style = Stroke(
                        width = 1.5.dp.toPx(),
                        pathEffect = PathEffect.dashPathEffect(floatArrayOf(16f, 10f), 0f)
                    ),
                    cornerRadius = CornerRadius(16.dp.toPx(), 16.dp.toPx())
                )
            }
            .padding(horizontal = 16.dp, vertical = 28.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Icon(
                imageVector = EnglishCoachIcons.AddPhoto,
                contentDescription = "選取或拍攝照片",
                tint = EnglishCoachColors.Purple,
                modifier = Modifier.size(44.dp)
            )

            Text(
                text = "選取或拍攝照片以開始翻譯",
                fontSize = 15.sp,
                fontWeight = FontWeight.Bold,
                color = EnglishCoachColors.TextPrimary,
                textAlign = TextAlign.Center
            )

            Text(
                text = "支援相機直接拍攝或相簿匯入（貼文、考題、書籍、筆記、標誌）",
                fontSize = 12.sp,
                color = EnglishCoachColors.TextSecondary,
                textAlign = TextAlign.Center
            )

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 4.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .height(44.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachGradients.purpleIndigo)
                        .clickable(role = Role.Button, onClick = onTakePhoto),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Camera,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "相機拍攝",
                            fontSize = 14.sp,
                            fontWeight = FontWeight.Bold,
                            color = Color.White
                        )
                    }
                }

                Box(
                    modifier = Modifier
                        .weight(1f)
                        .height(44.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .clickable(role = Role.Button, onClick = onPickGallery),
                    contentAlignment = Alignment.Center
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.PhotoLibrary,
                            contentDescription = null,
                            tint = EnglishCoachColors.Purple,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "相簿選取",
                            fontSize = 14.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun ImagePreviewCard(
    state: PhotoTranslationUiState,
    onPickGallery: () -> Unit,
    onTakePhoto: () -> Unit,
    onReRecognize: () -> Unit,
    onZoomPreview: () -> Unit = {}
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
                .padding(EnglishCoachSpacing.md),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            val bitmap = state.previewBitmap
            if (bitmap != null && !bitmap.isRecycled) {
                val imageBitmap = remember(bitmap) { bitmap.asImageBitmap() }
                Image(
                    bitmap = imageBitmap,
                    contentDescription = "已選擇的圖片預覽（點擊縮放）",
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 160.dp, max = 260.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachColors.Background)
                        .border(1.dp, EnglishCoachColors.Border.copy(alpha = 0.5f), RoundedCornerShape(12.dp))
                        .clickable { onZoomPreview() },
                    contentScale = ContentScale.Fit
                )
            } else {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(140.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.06f)),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = if (state.phase == PhotoTranslationPhase.LOADING_IMAGE) "載入圖片預覽中…" else "圖片預覽",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }

            // Action Toolbar: Re-select / Retake / Re-recognize
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                OutlinedButton(
                    onClick = onPickGallery,
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button
                ) {
                    Text(
                        text = "重選圖片",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        ),
                        maxLines = 1
                    )
                }

                OutlinedButton(
                    onClick = onTakePhoto,
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button
                ) {
                    Text(
                        text = "重新拍照",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        ),
                        maxLines = 1
                    )
                }

                Button(
                    onClick = onReRecognize,
                    enabled = !state.isBusy && state.hasImage,
                    modifier = Modifier.weight(1f),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text(
                        text = "重新辨識",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = Color.White
                        ),
                        maxLines = 1
                    )
                }
            }
        }
    }
}

@Composable
private fun ProcessingStatusCard(
    phase: PhotoTranslationPhase,
    statusMessage: String?
) {
    val title = when (phase) {
        PhotoTranslationPhase.LOADING_IMAGE -> "載入圖片中"
        PhotoTranslationPhase.OCR_RUNNING -> "正在進行 OCR 文字辨識"
        PhotoTranslationPhase.MODEL_CHECKING -> "檢查離線翻譯模型"
        PhotoTranslationPhase.MODEL_DOWNLOADING -> "下載離線翻譯模型中"
        PhotoTranslationPhase.TRANSLATING -> "正在翻譯為繁體中文"
        else -> "處理中"
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.secondaryCard,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Purple.copy(alpha = 0.08f))
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            CircularProgressIndicator(
                color = EnglishCoachColors.Purple,
                strokeWidth = 3.dp,
                modifier = Modifier.size(28.dp)
            )
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(
                    text = title,
                    style = EnglishCoachTypography.button.copy(
                        fontSize = 14.sp,
                        color = EnglishCoachColors.Purple
                    )
                )
                if (!statusMessage.isNullOrBlank()) {
                    Text(
                        text = statusMessage,
                        style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                        color = EnglishCoachColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun OcrEmptyCard(
    onPickGallery: () -> Unit,
    onTakePhoto: () -> Unit,
    onReRecognize: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
        border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.35f))
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Text(
                text = "未偵測到英文文字",
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                color = EnglishCoachColors.TextPrimary
            )
            Text(
                text = "這張圖片中沒有辨識到可翻譯的英文內容。建議確認光線充足、對焦清晰後重新拍照或改選其他截圖。",
                style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                color = EnglishCoachColors.TextSecondary
            )
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = onPickGallery, shape = EnglishCoachShapes.button) {
                    Text("重選圖片", color = EnglishCoachColors.Purple)
                }
                OutlinedButton(onClick = onTakePhoto, shape = EnglishCoachShapes.button) {
                    Text("重新拍照", color = EnglishCoachColors.Purple)
                }
                Button(
                    onClick = onReRecognize,
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("再試一次")
                }
            }
        }
    }
}

@Composable
private fun ErrorRetryCard(
    message: String,
    canRetry: Boolean,
    onRetry: () -> Unit,
    onPickGallery: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Orange.copy(alpha = 0.08f)),
        border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.4f))
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.WarningAmber,
                    contentDescription = null,
                    tint = EnglishCoachColors.Orange,
                    modifier = Modifier.size(18.dp)
                )
                Text(
                    text = "處理未完成",
                    style = EnglishCoachTypography.button.copy(
                        fontSize = 15.sp,
                        color = EnglishCoachColors.Orange
                    )
                )
            }
            Text(
                text = message,
                style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                color = EnglishCoachColors.TextPrimary
            )
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                if (canRetry) {
                    Button(
                        onClick = onRetry,
                        shape = EnglishCoachShapes.button,
                        colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                    ) {
                        Text("重試")
                    }
                }
                OutlinedButton(onClick = onPickGallery, shape = EnglishCoachShapes.button) {
                    Text("重選圖片", color = EnglishCoachColors.Purple)
                }
            }
        }
    }
}

@Composable
private fun OcrPreviewSection(
    blocks: List<OcrTextBlock>,
    onCopyOriginal: () -> Unit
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
                .padding(EnglishCoachSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "OCR 辨識結果（共 ${blocks.size} 個文字區塊）",
                    style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                    color = EnglishCoachColors.Purple
                )
                OutlinedButton(onClick = onCopyOriginal, shape = EnglishCoachShapes.pill) {
                    Text("複製原文", fontSize = 12.sp, color = EnglishCoachColors.Purple)
                }
            }

            blocks.forEachIndexed { idx, block ->
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(EnglishCoachColors.Background)
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "區塊 ${idx + 1}",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                    Text(
                        text = block.text,
                        style = EnglishCoachTypography.bodyMedium.copy(fontSize = 14.sp),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }
        }
    }
}

@Composable
private fun TranslationResultsSection(
    translatedBlocks: List<TranslatedTextBlock>,
    onCopyOriginal: () -> Unit,
    onCopyTranslation: () -> Unit,
    onCopyBilingual: () -> Unit = onCopyTranslation,
    onEditOriginal: () -> Unit = {},
    onSpeakOriginal: (String) -> Unit = {},
    onSpeakTranslation: (String) -> Unit = {}
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        // Copy Actions Header Bar
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                text = "翻譯結果（${translatedBlocks.size} 個區塊）",
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 16.sp),
                color = EnglishCoachColors.TextPrimary
            )
            TextButton(onClick = onEditOriginal) {
                Text("編輯原文", fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = EnglishCoachColors.Purple)
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            OutlinedButton(
                onClick = onCopyOriginal,
                shape = EnglishCoachShapes.pill,
                modifier = Modifier.weight(1f)
            ) {
                Text("複製原文", fontSize = 12.sp, color = EnglishCoachColors.Purple, maxLines = 1)
            }
            OutlinedButton(
                onClick = onCopyBilingual,
                shape = EnglishCoachShapes.pill,
                modifier = Modifier.weight(1f)
            ) {
                Text("複製雙語", fontSize = 12.sp, color = EnglishCoachColors.Purple, maxLines = 1)
            }
            Button(
                onClick = onCopyTranslation,
                shape = EnglishCoachShapes.pill,
                colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple),
                modifier = Modifier.weight(1f)
            ) {
                Text("複製翻譯", fontSize = 12.sp, color = Color.White, maxLines = 1)
            }
        }

        // Per-block Original English & Traditional Chinese cards (never merges unrelated blocks)
        translatedBlocks.forEachIndexed { idx, block ->
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = EnglishCoachShapes.card,
                colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Surface),
                border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.22f)),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(EnglishCoachSpacing.lg),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Box(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(6.dp))
                                    .background(EnglishCoachColors.Purple.copy(alpha = 0.14f))
                                    .padding(horizontal = 8.dp, vertical = 2.dp)
                            ) {
                                Text(
                                    text = "區塊 ${idx + 1}",
                                    style = EnglishCoachTypography.caption.copy(
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = EnglishCoachColors.Purple
                                    )
                                )
                            }
                            Text(
                                text = "英文原文",
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = EnglishCoachColors.TextSecondary
                                )
                            )
                        }
                        IconButton(
                            onClick = { onSpeakOriginal(block.originalText) },
                            modifier = Modifier.size(32.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Volume,
                                contentDescription = "朗讀英文原文",
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(18.dp)
                            )
                        }
                    }

                    Text(
                        text = block.originalText,
                        style = EnglishCoachTypography.bodyMedium.copy(
                            fontSize = 14.sp,
                            lineHeight = 20.sp
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )

                    HorizontalDivider(color = EnglishCoachColors.Border.copy(alpha = 0.5f))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(
                            text = "繁體中文翻譯",
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        )
                        IconButton(
                            onClick = { onSpeakTranslation(block.translatedText) },
                            modifier = Modifier.size(32.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Volume,
                                contentDescription = "朗讀繁體中文翻譯",
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(18.dp)
                            )
                        }
                    }

                    Text(
                        text = block.translatedText,
                        style = EnglishCoachTypography.bodyMedium.copy(
                            fontSize = 15.sp,
                            fontWeight = FontWeight.Medium,
                            lineHeight = 22.sp
                        ),
                        color = EnglishCoachColors.TextPrimary
                    )
                }
            }
        }
    }
}

@Composable
private fun ZoomableImagePreviewDialog(
    bitmap: android.graphics.Bitmap,
    onDismiss: () -> Unit
) {
    var scale by remember { mutableFloatStateOf(1f) }
    var offsetX by remember { mutableFloatStateOf(0f) }
    var offsetY by remember { mutableFloatStateOf(0f) }
    val imageBitmap = remember(bitmap) { bitmap.asImageBitmap() }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(Color.Black.copy(alpha = 0.92f))
                .pointerInput(Unit) {
                    detectTransformGestures { _, pan, zoom, _ ->
                        val nextScale = (scale * zoom).coerceIn(1f, 5f)
                        scale = nextScale
                        if (nextScale > 1f) {
                            offsetX += pan.x
                            offsetY += pan.y
                        } else {
                            offsetX = 0f
                            offsetY = 0f
                        }
                    }
                }
        ) {
            Image(
                bitmap = imageBitmap,
                contentDescription = "圖片縮放檢視",
                modifier = Modifier
                    .fillMaxSize()
                    .graphicsLayer(
                        scaleX = scale,
                        scaleY = scale,
                        translationX = offsetX,
                        translationY = offsetY
                    ),
                contentScale = ContentScale.Fit
            )
            Row(
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .padding(16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                TextButton(onClick = {
                    scale = 1f
                    offsetX = 0f
                    offsetY = 0f
                }) {
                    Text("重設縮放", color = Color.White)
                }
                TextButton(onClick = onDismiss) {
                    Text("關閉", color = Color.White, fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}
