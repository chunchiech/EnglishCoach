package com.andy.englishcoach.ui.components

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.compositeOver
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Unified iOS-parity option card for TOEIC Listening (Part 1-4) and Reading (Part 5-7).
 *
 * Uses opaque compositing (`compositeOver(EnglishCoachColors.Surface)`) with zero Material3
 * translucent-elevation shadow artifacts, preventing white/grey rectangular boxes behind text
 * in both Light and Dark Mode.
 */
@Composable
fun ToeicOptionCard(
    index: Int,
    text: String,
    isSelected: Boolean,
    isCorrect: Boolean,
    isSubmitted: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    translation: String? = null
) {
    val letter = when (index) {
        0 -> "A"
        1 -> "B"
        2 -> "C"
        3 -> "D"
        else -> "${index + 1}"
    }

    val surfaceBase = EnglishCoachColors.Surface
    val targetBg = when {
        isSubmitted && isCorrect -> EnglishCoachColors.Green.copy(alpha = 0.12f).compositeOver(surfaceBase)
        isSubmitted && isSelected && !isCorrect -> EnglishCoachColors.Red.copy(alpha = 0.10f).compositeOver(surfaceBase)
        isSelected -> EnglishCoachColors.Purple.copy(alpha = 0.11f).compositeOver(surfaceBase)
        else -> surfaceBase
    }
    val targetBorder = when {
        isSubmitted && isCorrect -> EnglishCoachColors.Green.copy(alpha = 0.75f)
        isSubmitted && isSelected && !isCorrect -> EnglishCoachColors.Red.copy(alpha = 0.75f)
        isSelected -> EnglishCoachColors.Purple
        else -> EnglishCoachColors.Border.copy(alpha = 0.55f)
    }
    val targetBadgeBg = when {
        isSubmitted && isCorrect -> EnglishCoachColors.Green
        isSubmitted && isSelected && !isCorrect -> EnglishCoachColors.Red
        isSelected -> EnglishCoachColors.Purple
        else -> EnglishCoachColors.SurfaceVariant
    }

    val animBg by animateColorAsState(targetValue = targetBg, animationSpec = tween(180), label = "optBg")
    val animBorder by animateColorAsState(targetValue = targetBorder, animationSpec = tween(180), label = "optBorder")
    val animBadgeBg by animateColorAsState(targetValue = targetBadgeBg, animationSpec = tween(180), label = "optBadge")

    val borderWidth = if (isSelected || (isSubmitted && isCorrect)) 1.5.dp else 1.dp
    val shape = RoundedCornerShape(14.dp)
    val cleanOptionText = text.replace(Regex("^\\([A-Da-d]\\)\\s*"), "")

    Row(
        modifier = modifier
            .fillMaxWidth()
            .clip(shape)
            .background(animBg)
            .border(width = borderWidth, color = animBorder, shape = shape)
            .clickable(enabled = !isSubmitted, role = Role.RadioButton, onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Box(
            modifier = Modifier
                .size(30.dp)
                .clip(CircleShape)
                .background(animBadgeBg),
            contentAlignment = Alignment.Center
        ) {
            when {
                isSubmitted && isCorrect -> {
                    Icon(
                        imageVector = EnglishCoachIcons.Check,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(16.dp)
                    )
                }
                isSubmitted && isSelected && !isCorrect -> {
                    Icon(
                        imageVector = EnglishCoachIcons.Close,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(16.dp)
                    )
                }
                else -> {
                    Text(
                        text = letter,
                        style = EnglishCoachTypography.button.copy(
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = if (isSelected) Color.White else EnglishCoachColors.TextPrimary
                        )
                    )
                }
            }
        }

        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(3.dp)
        ) {
            Text(
                text = cleanOptionText,
                style = EnglishCoachTypography.bodyMedium.copy(
                    fontSize = 15.sp,
                    fontWeight = if (isSelected) FontWeight.SemiBold else FontWeight.Medium,
                    lineHeight = 21.sp
                ),
                color = EnglishCoachColors.TextPrimary
            )
            if (isSubmitted && !translation.isNullOrBlank()) {
                Text(
                    text = translation,
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 13.sp,
                        lineHeight = 18.sp
                    ),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }
    }
}
