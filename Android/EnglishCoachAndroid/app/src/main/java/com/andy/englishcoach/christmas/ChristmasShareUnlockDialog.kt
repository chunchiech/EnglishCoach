package com.andy.englishcoach.christmas

import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.andy.englishcoach.R
import com.andy.englishcoach.util.FeedbackAndShareHelper
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Christmas Gift Share-to-Unlock modal.
 * Source of truth: iOS TOEICReadingShareUnlockView.swift + ChristmasThemeManager.swift.
 */
@Composable
fun ChristmasShareUnlockDialog(
    onDismiss: () -> Unit,
    onUnlockSuccess: () -> Unit,
    onOpenPaywall: () -> Unit
) {
    val context = LocalContext.current
    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Image(
                    painter = painterResource(id = R.drawable.purple_parrot),
                    contentDescription = "聖誕波波",
                    modifier = Modifier
                        .size(64.dp)
                        .clip(CircleShape)
                )
                Text(
                    text = ChristmasThemeManager.PASS_TITLE,
                    style = EnglishCoachTypography.sectionHeader.copy(fontWeight = FontWeight.Bold),
                    textAlign = TextAlign.Center
                )
            }
        },
        text = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(
                    text = ChristmasThemeManager.PASS_MAIN_OFFER,
                    style = EnglishCoachTypography.body.copy(fontWeight = FontWeight.SemiBold),
                    color = EnglishCoachColors.Purple
                )
                Text(
                    text = ChristmasThemeManager.PASS_SUBTITLE,
                    style = EnglishCoachTypography.caption
                )
            }
        },
        confirmButton = {
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Button(
                    onClick = {
                        FeedbackAndShareHelper.launchShareChooser(
                            context = context,
                            chooserTitle = "送出聖誕禮物給好友"
                        )
                        onUnlockSuccess()
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 44.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color(0xFFC41E3A),
                        contentColor = Color.White
                    )
                ) {
                    Text(
                        text = ChristmasThemeManager.PASS_CTA,
                        fontWeight = FontWeight.Bold,
                        textAlign = TextAlign.Center
                    )
                }
                TextButton(
                    onClick = {
                        onDismiss()
                        onOpenPaywall()
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 40.dp)
                ) {
                    Text(
                        text = ChristmasThemeManager.PASS_FOOTER,
                        color = EnglishCoachColors.Purple,
                        textAlign = TextAlign.Center
                    )
                }
                TextButton(
                    onClick = onDismiss,
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 40.dp)
                ) {
                    Text(
                        text = "稍後再說",
                        color = EnglishCoachColors.TextSecondary,
                        textAlign = TextAlign.Center
                    )
                }
            }
        }
    )
}
