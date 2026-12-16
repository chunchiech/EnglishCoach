package com.andy.englishcoach.ui.learning

import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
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
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes

/** iOS WordCardView `.frame(height: 380)`. */
val WordCardHeight = 380.dp

/**
 * Word card with iOS-parity 3D flip (spring response 0.5 / damping 0.75 around the Y axis).
 * Layout, typography and colours mirror iOS `WordCardView.swift`:
 * - Front: 38sp bold word, 18sp serif purple IPA pill, POS chip, gradient speaker circle,
 *   「👆 點一下查看中文意思」 hint.
 * - Back: 20sp secondary word, 28sp bold Chinese meaning, divider, example block with
 *   「朗讀例句 / 朗讀中...」 chip, 「情境翻譯・口說練習」 entry, 「點擊查看單字」 footer.
 */
@Composable
fun WordCardView(
    word: Word,
    isFlipped: Boolean,
    onCardClick: () -> Unit,
    onSpeakWord: () -> Unit,
    onSpeakSentence: (String) -> Unit,
    onStartSpeakingPractice: (() -> Unit)? = null,
    modifier: Modifier = Modifier,
    isWordSpeaking: Boolean = false,
    isExampleSpeaking: Boolean = false
) {
    // Spring roughly equivalent to SwiftUI .spring(response: 0.5, dampingFraction: 0.75)
    val rotation by animateFloatAsState(
        targetValue = if (isFlipped) 180f else 0f,
        animationSpec = spring(dampingRatio = 0.75f, stiffness = Spring.StiffnessMediumLow),
        label = "cardFlipAnimation"
    )

    Box(
        modifier = modifier
            .fillMaxWidth()
            .height(WordCardHeight)
            .testTag("word_card")
            .semantics { contentDescription = if (isFlipped) "單字卡背面" else "單字卡正面" }
            .graphicsLayer {
                rotationY = rotation
                cameraDistance = 12f * density
            }
            .shadow(
                elevation = 10.dp,
                shape = EnglishCoachShapes.card,
                ambientColor = Color.Black.copy(alpha = 0.08f),
                spotColor = Color.Black.copy(alpha = 0.08f)
            )
            .clip(EnglishCoachShapes.card)
            .background(EnglishCoachColors.Surface)
            .border(width = 1.5.dp, brush = EnglishCoachGradients.cardBorder, shape = EnglishCoachShapes.card)
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
                role = Role.Button,
                onClickLabel = if (isFlipped) "翻回單字" else "查看中文意思",
                onClick = onCardClick
            )
    ) {
        if (rotation <= 90f) {
            CardFront(word = word, onSpeakWord = onSpeakWord, isWordSpeaking = isWordSpeaking)
        } else {
            // Counter-rotate so the back face text is not mirrored.
            Box(modifier = Modifier.fillMaxSize().graphicsLayer { rotationY = 180f }) {
                CardBack(
                    word = word,
                    onSpeakSentence = onSpeakSentence,
                    onStartSpeakingPractice = onStartSpeakingPractice,
                    isExampleSpeaking = isExampleSpeaking
                )
            }
        }
    }
}

@Composable
private fun CardFront(
    word: Word,
    onSpeakWord: () -> Unit,
    isWordSpeaking: Boolean
) {
    Column(
        modifier = Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Spacer(modifier = Modifier.weight(1f))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(20.dp)
        ) {
            Text(
                text = word.word,
                fontSize = 38.sp,
                lineHeight = 44.sp,
                fontWeight = FontWeight.Bold,
                color = EnglishCoachColors.TextPrimary,
                textAlign = TextAlign.Center,
                modifier = Modifier.padding(horizontal = 16.dp)
            )

            if (word.phonetic.isNotBlank()) {
                Text(
                    text = word.phonetic,
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Medium,
                    fontFamily = FontFamily.Serif,
                    color = EnglishCoachColors.Purple,
                    modifier = Modifier
                        .clip(EnglishCoachShapes.pill)
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.1f))
                        .padding(horizontal = 16.dp, vertical = 4.dp)
                )
            }

            if (word.partOfSpeech.isNotBlank()) {
                Text(
                    text = word.partOfSpeech,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.TextSecondary,
                    modifier = Modifier
                        .clip(EnglishCoachShapes.secondaryButton)
                        .background(EnglishCoachColors.Background)
                        .padding(horizontal = 12.dp, vertical = 4.dp)
                )
            }

            // Gradient speaker circle: 20pt icon + 14pt padding = 48dp (iOS)
            Box(
                modifier = Modifier
                    .size(48.dp)
                    .shadow(8.dp, CircleShape, spotColor = EnglishCoachColors.Purple.copy(alpha = 0.3f))
                    .clip(CircleShape)
                    .background(EnglishCoachGradients.purpleBlue)
                    .testTag("word_speaker_button")
                    .clickable(role = Role.Button, onClickLabel = "朗讀單字", onClick = onSpeakWord),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = if (isWordSpeaking) EnglishCoachIcons.Volume else EnglishCoachIcons.Speaker,
                    contentDescription = if (isWordSpeaking) "朗讀中" else "朗讀單字",
                    tint = Color.White,
                    modifier = Modifier.size(if (isWordSpeaking) 24.dp else 20.dp)
                )
            }
        }

        Spacer(modifier = Modifier.weight(1f))

        Text(
            text = "👆 點一下查看中文意思",
            fontSize = 14.sp,
            fontWeight = FontWeight.Bold,
            color = EnglishCoachColors.Purple,
            modifier = Modifier
                .padding(bottom = 20.dp)
                .clip(EnglishCoachShapes.pill)
                .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                .padding(horizontal = 16.dp, vertical = 8.dp)
        )
    }
}

@Composable
private fun CardBack(
    word: Word,
    onSpeakSentence: (String) -> Unit,
    onStartSpeakingPractice: (() -> Unit)?,
    isExampleSpeaking: Boolean
) {
    Column(
        modifier = Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        // Scrollable middle so large font scales / long examples never clip (Android a11y).
        Column(
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth()
                .verticalScroll(rememberScrollState()),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(20.dp, Alignment.CenterVertically)
        ) {
            Spacer(modifier = Modifier.height(4.dp))
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(
                    text = word.word,
                    fontSize = 20.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.TextSecondary
                )
                Text(
                    text = word.translation,
                    fontSize = 28.sp,
                    lineHeight = 34.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.TextPrimary,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(horizontal = 16.dp)
                )
            }

            HorizontalDivider(
                color = EnglishCoachColors.Border,
                modifier = Modifier.padding(horizontal = 30.dp)
            )

            if (word.example.isNotBlank()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 24.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text(
                            text = "例句：",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                        Row(
                            modifier = Modifier
                                .clip(EnglishCoachShapes.badge)
                                .background(EnglishCoachColors.Purple.copy(alpha = if (isExampleSpeaking) 0.22f else 0.12f))
                                .testTag("example_speaker_button")
                                .clickable(role = Role.Button, onClickLabel = "朗讀例句") {
                                    onSpeakSentence(word.example)
                                }
                                .padding(horizontal = 10.dp, vertical = 5.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(5.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Volume,
                                contentDescription = null,
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(12.dp)
                            )
                            Text(
                                text = if (isExampleSpeaking) "朗讀中..." else "朗讀例句",
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }

                    Text(
                        text = word.example,
                        fontSize = 16.sp,
                        fontWeight = FontWeight.Medium,
                        color = EnglishCoachColors.TextPrimary
                    )

                    if (word.exampleTranslation.isNotBlank()) {
                        Text(
                            text = word.exampleTranslation,
                            fontSize = 14.sp,
                            color = EnglishCoachColors.TextSecondary
                        )
                    }

                    if (onStartSpeakingPractice != null) {
                        Row(
                            modifier = Modifier
                                .padding(top = 4.dp)
                                .heightIn(min = 32.dp)
                                .clip(EnglishCoachShapes.secondaryButton)
                                .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                                .clickable(
                                    role = Role.Button,
                                    onClickLabel = "情境翻譯・口說練習",
                                    onClick = onStartSpeakingPractice
                                )
                                .padding(horizontal = 12.dp, vertical = 6.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(5.dp)
                        ) {
                            Icon(
                                imageVector = EnglishCoachIcons.Mic,
                                contentDescription = null,
                                tint = EnglishCoachColors.Purple,
                                modifier = Modifier.size(13.dp)
                            )
                            Text(
                                text = "情境翻譯・口說練習",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Purple
                            )
                        }
                    }
                }
            }
            Spacer(modifier = Modifier.height(4.dp))
        }

        Row(
            modifier = Modifier.padding(top = 8.dp, bottom = 20.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Icon(
                imageVector = EnglishCoachIcons.Refresh,
                contentDescription = null,
                tint = EnglishCoachColors.TextSecondary,
                modifier = Modifier.size(12.dp)
            )
            Text(
                text = "點擊查看單字",
                fontSize = 12.sp,
                fontWeight = FontWeight.Medium,
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}
