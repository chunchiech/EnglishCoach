package com.andy.englishcoach.ui.savedwords

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.andy.englishcoach.data.preference.SavedWordItem
import com.andy.englishcoach.data.preference.SavedWordsStore
import com.andy.englishcoach.ui.components.ParrotCompanionContext
import com.andy.englishcoach.ui.components.PurpleParrotCompanion
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import com.andy.englishcoach.util.TtsManager

/**
 * Personal Saved Words & Isolated SM-2 Flashcard Review.
 * Source of truth: iOS PersonalSavedWordsView.swift.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PersonalSavedWordsScreen(
    store: SavedWordsStore,
    ttsManager: TtsManager?,
    onBack: () -> Unit
) {
    var items by remember { mutableStateOf(store.getAllWords()) }
    var searchQuery by remember { mutableStateOf("") }
    var filterDueOnly by remember { mutableStateOf(false) }
    var showAddDialog by remember { mutableStateOf(false) }
    var isReviewing by remember { mutableStateOf(false) }
    var reviewIndex by remember { mutableIntStateOf(0) }
    var showReviewBack by remember { mutableStateOf(false) }

    val today = remember { store.getTodayString() }
    val dueItems = remember(items, today) { items.filter { it.nextReviewDate <= today } }

    val visibleItems = remember(items, searchQuery, filterDueOnly, today) {
        val base = if (filterDueOnly) items.filter { it.nextReviewDate <= today } else items
        val q = searchQuery.trim()
        if (q.isEmpty()) base
        else base.filter {
            it.word.contains(q, ignoreCase = true) ||
                it.translation.contains(q, ignoreCase = true) ||
                it.sourceSentence.contains(q, ignoreCase = true)
        }
    }

    if (isReviewing && dueItems.isNotEmpty()) {
        val current = dueItems[reviewIndex.coerceIn(0, dueItems.lastIndex)]
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text("個人收藏複習 (${reviewIndex + 1}/${dueItems.size})") },
                    navigationIcon = {
                        IconButton(onClick = { isReviewing = false }) {
                            Icon(EnglishCoachIcons.Close, contentDescription = "結束複習")
                        }
                    }
                )
            }
        ) { innerPadding ->
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
                    .padding(20.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.card,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(24.dp),
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(current.word, style = EnglishCoachTypography.screenTitle)
                            IconButton(onClick = { ttsManager?.speakManually(current.word) }) {
                                Icon(EnglishCoachIcons.Volume, contentDescription = "發音", tint = EnglishCoachColors.Purple)
                            }
                        }
                        if (showReviewBack) {
                            Text(current.translation.ifBlank { "（尚未填寫中文翻譯）" }, style = EnglishCoachTypography.sectionHeader)
                            if (current.example.isNotBlank()) {
                                Text(current.example, style = EnglishCoachTypography.caption)
                            }
                            Text(
                                text = "SM-2：間隔 ${current.intervalDays} 天・EF ${String.format("%.2f", current.easinessFactor)}",
                                style = EnglishCoachTypography.caption,
                                color = EnglishCoachColors.Purple
                            )
                        } else {
                            OutlinedButton(
                                onClick = { showReviewBack = true },
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text("顯示中文與釋義")
                            }
                        }
                    }
                }

                if (showReviewBack) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        OutlinedButton(
                            onClick = {
                                store.recordReviewResult(current.word, isCorrect = false)
                                if (reviewIndex < dueItems.lastIndex) {
                                    reviewIndex++
                                    showReviewBack = false
                                } else {
                                    items = store.getAllWords()
                                    isReviewing = false
                                }
                            },
                            modifier = Modifier.weight(1f)
                        ) {
                            Text("忘記了 / 答錯", color = EnglishCoachColors.Orange)
                        }
                        Button(
                            onClick = {
                                store.recordReviewResult(current.word, isCorrect = true)
                                if (reviewIndex < dueItems.lastIndex) {
                                    reviewIndex++
                                    showReviewBack = false
                                } else {
                                    items = store.getAllWords()
                                    isReviewing = false
                                }
                            },
                            modifier = Modifier.weight(1f),
                            colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                        ) {
                            Text("記住了 / 答對", color = Color.White)
                        }
                    }
                }
            }
        }
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("個人單字收藏 (${items.size})") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(EnglishCoachIcons.ArrowBack, contentDescription = "返回")
                    }
                },
                actions = {
                    TextButton(onClick = { showAddDialog = true }) {
                        Text("+ 新增", color = EnglishCoachColors.Purple, fontWeight = FontWeight.Bold)
                    }
                }
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                modifier = Modifier.fillMaxWidth(),
                placeholder = { Text("搜尋收藏單字或來源例句...") },
                singleLine = true
            )

            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                FilterChip(
                    selected = !filterDueOnly,
                    onClick = { filterDueOnly = false },
                    label = { Text("全部收藏 (${items.size})") }
                )
                FilterChip(
                    selected = filterDueOnly,
                    onClick = { filterDueOnly = true },
                    label = { Text("待複習 (${dueItems.size})") }
                )
            }

            if (dueItems.isNotEmpty()) {
                Button(
                    onClick = {
                        reviewIndex = 0
                        showReviewBack = false
                        isReviewing = true
                    },
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("開始複習 ${dueItems.size} 個待複習單字", color = Color.White)
                }
            }

            if (visibleItems.isEmpty()) {
                PurpleParrotCompanion(
                    context = ParrotCompanionContext.EMPTY_STATE,
                    customMessage = if (items.isEmpty()) {
                        "還沒有收藏單字，點右上角「+ 新增」或從單字庫／拍照翻譯加入吧！"
                    } else {
                        "目前篩選條件下沒有待複習單字，表現很棒！"
                    }
                )
            } else {
                LazyColumn(
                    modifier = Modifier.weight(1f),
                    contentPadding = PaddingValues(bottom = 24.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    items(visibleItems, key = { it.word }) { item ->
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = EnglishCoachShapes.secondaryCard,
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(14.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Column(
                                    modifier = Modifier.weight(1f),
                                    verticalArrangement = Arrangement.spacedBy(4.dp)
                                ) {
                                    Text(item.word, style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold))
                                    Text(item.translation.ifBlank { "—" }, style = EnglishCoachTypography.caption)
                                    Text(
                                        text = "下次複習：${item.nextReviewDate}（✓${item.correctCount} / ✗${item.wrongCount}）",
                                        style = EnglishCoachTypography.caption,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                                Row {
                                    IconButton(onClick = { ttsManager?.speakManually(item.word) }) {
                                        Icon(EnglishCoachIcons.Volume, contentDescription = "發音", tint = EnglishCoachColors.Purple)
                                    }
                                    IconButton(onClick = {
                                        store.deleteWord(item.word)
                                        items = store.getAllWords()
                                    }) {
                                        Icon(Icons.Filled.Delete, contentDescription = "刪除", tint = EnglishCoachColors.Orange)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showAddDialog) {
        var newWord by remember { mutableStateOf("") }
        var newTranslation by remember { mutableStateOf("") }
        var newExample by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showAddDialog = false },
            title = { Text("新增個人單字") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(value = newWord, onValueChange = { newWord = it }, label = { Text("英文單字") }, singleLine = true)
                    OutlinedTextField(value = newTranslation, onValueChange = { newTranslation = it }, label = { Text("中文翻譯") }, singleLine = true)
                    OutlinedTextField(value = newExample, onValueChange = { newExample = it }, label = { Text("例句（選填）") })
                }
            },
            confirmButton = {
                Button(
                    onClick = {
                        if (newWord.isNotBlank()) {
                            store.saveWord(
                                SavedWordItem(
                                    word = newWord.trim(),
                                    translation = newTranslation.trim(),
                                    example = newExample.trim()
                                )
                            )
                            items = store.getAllWords()
                            showAddDialog = false
                        }
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Text("儲存", color = Color.White)
                }
            },
            dismissButton = {
                TextButton(onClick = { showAddDialog = false }) { Text("取消") }
            }
        )
    }
}
