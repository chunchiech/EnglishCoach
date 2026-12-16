package com.andy.englishcoach.ui.translation

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Privacy disclosure & consent modal before microphone/camera translation usage.
 * Source of truth: iOS TranslationPrivacyConsentSheet.swift.
 */
@Composable
fun TranslationPrivacyConsentDialog(
    onAccept: () -> Unit,
    onDecline: () -> Unit
) {
    AlertDialog(
        onDismissRequest = onDecline,
        title = {
            Text(
                text = "翻譯與語音隱私說明",
                style = EnglishCoachTypography.sectionHeader.copy(fontWeight = FontWeight.Bold)
            )
        },
        text = {
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(
                    text = "為了提供語音辨識、情境口說比對與拍照翻譯功能：",
                    style = EnglishCoachTypography.body
                )
                Text(
                    text = "• 語音與照片辨識僅在您主動觸發時進行，不會在背景錄音或上傳。",
                    style = EnglishCoachTypography.caption
                )
                Text(
                    text = "• 文字翻譯透過裝置端語言模型處理，照片原圖不會永久保存。",
                    style = EnglishCoachTypography.caption
                )
                Text(
                    text = "• 您隨時可以在「設定 ＞ 隱私與資料管理」中檢視或撤銷同意。",
                    style = EnglishCoachTypography.caption
                )
            }
        },
        confirmButton = {
            Button(
                onClick = onAccept,
                colors = ButtonDefaults.buttonColors(
                    containerColor = EnglishCoachColors.Purple,
                    contentColor = Color.White
                )
            ) {
                Text("同意並繼續")
            }
        },
        dismissButton = {
            TextButton(onClick = onDecline) {
                Text("暫不使用")
            }
        }
    )
}
