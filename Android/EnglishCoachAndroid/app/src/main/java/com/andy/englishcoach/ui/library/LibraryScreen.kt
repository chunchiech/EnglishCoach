package com.andy.englishcoach.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.ui.components.ParrotCompanionContext
import com.andy.englishcoach.ui.components.PurpleParrotCompanion
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachTypography
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Searchable 3,600-word TOEIC Vocabulary Library.
 * Source of truth: iOS LibraryView.swift (words with id > 300 gated behind PRO).
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LibraryScreen(
    database: EnglishCoachDatabase,
    isPremium: Boolean,
    ttsManager: TtsManager?,
    onBack: () -> Unit,
    onOpenPaywall: () -> Unit,
    onSaveWord: ((VocabularyEntity) -> Unit)? = null
) {
    var allWords by remember { mutableStateOf<List<VocabularyEntity>>(emptyList()) }
    var searchQuery by remember { mutableStateOf("") }
    var selectedWord by remember { mutableStateOf<VocabularyEntity?>(null) }

    LaunchedEffect(Unit) {
        allWords = withContext(Dispatchers.IO) {
            database.vocabularyDao().getAllWords()
        }
    }

    val filteredWords = remember(allWords, searchQuery) {
        val q = searchQuery.trim()
        if (q.isEmpty()) allWords
        else allWords.filter {
            it.word.contains(q, ignoreCase = true) ||
                it.translation.contains(q, ignoreCase = true)
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("TOEIC 核心單字庫 (${allWords.size})") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(EnglishCoachIcons.ArrowBack, contentDescription = "返回")
                    }
                },
                actions = {
                    if (!isPremium) {
                        TextButton(onClick = onOpenPaywall) {
                            Text("升級 PRO", color = EnglishCoachColors.Purple, fontWeight = FontWeight.Bold)
                        }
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
                placeholder = { Text("搜尋英文單字或中文釋義...") },
                singleLine = true,
                leadingIcon = { Icon(Icons.Filled.Search, contentDescription = null) }
            )

            if (filteredWords.isEmpty() && allWords.isNotEmpty()) {
                PurpleParrotCompanion(
                    context = ParrotCompanionContext.EMPTY_STATE,
                    customMessage = "找不到符合「$searchQuery」的單字，試試其他關鍵字吧！"
                )
            }

            LazyColumn(
                modifier = Modifier.weight(1f),
                contentPadding = PaddingValues(bottom = 24.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                items(filteredWords, key = { it.id }) { word ->
                    val isLocked = !isPremium && word.id > 300L
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable {
                                if (isLocked) onOpenPaywall() else selectedWord = word
                            },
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
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Text(
                                        text = word.word,
                                        style = EnglishCoachTypography.button.copy(fontWeight = FontWeight.Bold)
                                    )
                                    val badgeText = ToeicTarget.from(word.level).displayName
                                    Box(
                                        modifier = Modifier
                                            .clip(RoundedCornerShape(4.dp))
                                            .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                                            .padding(horizontal = 6.dp, vertical = 2.dp)
                                    ) {
                                        Text(
                                            text = badgeText,
                                            fontSize = 10.sp,
                                            color = EnglishCoachColors.Purple,
                                            fontWeight = FontWeight.SemiBold
                                        )
                                    }
                                    if (isLocked) {
                                        Text(
                                            text = "PRO",
                                            fontSize = 10.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = EnglishCoachColors.Orange
                                        )
                                    }
                                }
                                Text(
                                    text = if (isLocked) "升級解鎖中文翻譯與例句" else word.translation,
                                    style = EnglishCoachTypography.caption,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                            if (!isLocked) {
                                IconButton(onClick = { ttsManager?.speakManually(word.word) }) {
                                    Icon(
                                        EnglishCoachIcons.Volume,
                                        contentDescription = "發音",
                                        tint = EnglishCoachColors.Purple,
                                        modifier = Modifier.size(20.dp)
                                    )
                                }
                            } else {
                                Icon(
                                    Icons.Filled.Lock,
                                    contentDescription = "PRO 鎖定",
                                    tint = EnglishCoachColors.Orange,
                                    modifier = Modifier.size(18.dp)
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    selectedWord?.let { word ->
        AlertDialog(
            onDismissRequest = { selectedWord = null },
            title = {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(word.word, fontWeight = FontWeight.Bold)
                    IconButton(onClick = { ttsManager?.speakManually(word.word) }) {
                        Icon(EnglishCoachIcons.Volume, contentDescription = "朗讀單字", tint = EnglishCoachColors.Purple)
                    }
                }
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (word.phonetic.isNotBlank()) {
                        Text("${word.phonetic}  ${word.partOfSpeech}", style = EnglishCoachTypography.caption)
                    }
                    Text(word.translation, style = EnglishCoachTypography.body.copy(fontWeight = FontWeight.SemiBold))
                    if (word.example.isNotBlank()) {
                        Text(word.example, style = EnglishCoachTypography.caption)
                        Text(word.exampleTranslation, style = EnglishCoachTypography.caption, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        TextButton(onClick = { ttsManager?.speakManuallyExample(word.example) }) {
                            Text("朗讀例句", color = EnglishCoachColors.Purple)
                        }
                    }
                }
            },
            confirmButton = {
                if (onSaveWord != null) {
                    TextButton(onClick = {
                        onSaveWord(word)
                        selectedWord = null
                    }) {
                        Text("加入個人收藏", color = EnglishCoachColors.Purple)
                    }
                }
                TextButton(onClick = { selectedWord = null }) {
                    Text("關閉")
                }
            }
        )
    }
}
