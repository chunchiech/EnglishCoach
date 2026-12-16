package com.andy.englishcoach.ui.toeic

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Dialog shown when a user has exhausted their daily practice quota for a specific Part
 * and attempts to practice a new (locked) question.
 * Mirrors iOS confirmationDialog with Rewarded Ad watch, PRO upgrade, and Dismiss actions.
 */
@Composable
fun ToeicQuotaExhaustedDialog(
    part: ToeicPart,
    onWatchAd: () -> Unit,
    onOpenPaywall: () -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        modifier = modifier,
        icon = {
            Box(
                modifier = Modifier
                    .size(52.dp)
                    .clip(CircleShape)
                    .background(EnglishCoachColors.Purple.copy(alpha = 0.12f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.PlayArrow,
                    contentDescription = null,
                    tint = EnglishCoachColors.Purple,
                    modifier = Modifier.size(28.dp)
                )
            }
        },
        title = {
            Text(
                text = "解鎖額外練習題數",
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 18.sp),
                color = EnglishCoachColors.TextPrimary
            )
        },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = "您今日 ${part.title} 免費練習額度已用完。",
                    style = EnglishCoachTypography.bodyMedium.copy(fontWeight = FontWeight.SemiBold),
                    color = EnglishCoachColors.TextPrimary
                )
                Text(
                    text = "觀看 30 秒廣告即可立即解鎖 1 題額外題目，或升級 PRO 會員享受全題庫無限制練習！",
                    style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        },
        confirmButton = {
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                // Watch Rewarded Ad Button
                Button(
                    onClick = onWatchAd,
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.button,
                    colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.PlayArrow,
                            contentDescription = null,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "觀看廣告 (+1 題額度)",
                            style = EnglishCoachTypography.button.copy(fontSize = 14.sp)
                        )
                    }
                }

                // Upgrade PRO Button
                OutlinedButton(
                    onClick = onOpenPaywall,
                    modifier = Modifier.fillMaxWidth(),
                    shape = EnglishCoachShapes.button
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Icon(
                            imageVector = EnglishCoachIcons.Crown,
                            contentDescription = null,
                            tint = EnglishCoachColors.Orange,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "升級 PRO（無限練習）",
                            style = EnglishCoachTypography.button.copy(
                                fontSize = 14.sp,
                                color = EnglishCoachColors.Purple
                            )
                        )
                    }
                }

                // Cancel Button
                TextButton(
                    onClick = onDismiss,
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text(
                        text = "稍後再說",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 13.sp,
                            color = EnglishCoachColors.TextSecondary
                        )
                    )
                }
            }
        },
        dismissButton = null,
        shape = EnglishCoachShapes.dialog,
        containerColor = EnglishCoachColors.Surface
    )
}
