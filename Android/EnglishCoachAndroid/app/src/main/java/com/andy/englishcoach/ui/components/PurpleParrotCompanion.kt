package com.andy.englishcoach.ui.components

import android.provider.Settings
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.R
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

enum class ParrotCompanionContext(val defaultMessage: String) {
    DAILY_LEARNING("點一下單字卡翻面，搭配例句發音記憶更深！"),
    SMART_REVIEW("把錯題複習一遍，SM-2 演算法會幫你抓準記憶曲線！"),
    TOEIC_LISTENING("先聽關鍵字與語氣，Part 1–4 都可以反覆精聽喔！"),
    TOEIC_READING("先看題幹再回文章找線索，速度與準確率都會提升！"),
    SPEAKING("大聲唸出例句吧，我會幫你即時比對口說結果！"),
    TRANSLATION("說中文或英文都可以，我隨時幫你即時轉換！"),
    EMPTY_STATE("太棒了，目前沒有待處理項目，繼續保持好節奏！"),
    CELEBRATION("今天的練習完成得超棒，明天我們繼續保持連勝！")
}

/**
 * Official Purple Parrot ("波波") Companion with speech bubble.
 * Source of truth: iOS PurpleParrotCompanionView.swift.
 * Always uses R.drawable.purple_parrot (original iOS asset).
 */
@Composable
fun PurpleParrotCompanion(
    context: ParrotCompanionContext,
    customMessage: String? = null,
    compact: Boolean = false,
    modifier: Modifier = Modifier
) {
    val androidContext = LocalContext.current
    val animScale = runCatching {
        Settings.Global.getFloat(
            androidContext.contentResolver,
            Settings.Global.ANIMATOR_DURATION_SCALE,
            1f
        )
    }.getOrDefault(1f)

    val floatOffset = if (animScale > 0f) {
        val transition = rememberInfiniteTransition(label = "boboCompanion")
        val value by transition.animateFloat(
            initialValue = -3f,
            targetValue = 3f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 1800, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "boboFloat"
        )
        value
    } else {
        0f
    }

    val avatarSize = if (compact) 42.dp else 52.dp

    Row(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(EnglishCoachColors.Purple.copy(alpha = 0.08f))
            .border(
                width = 1.dp,
                color = EnglishCoachColors.Purple.copy(alpha = 0.2f),
                shape = RoundedCornerShape(16.dp)
            )
            .padding(horizontal = 12.dp, vertical = if (compact) 8.dp else 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Box(
            modifier = Modifier
                .size(avatarSize)
                .graphicsLayer { translationY = floatOffset }
                .clip(CircleShape)
                .background(EnglishCoachColors.Purple.copy(alpha = 0.14f)),
            contentAlignment = Alignment.Center
        ) {
            Image(
                painter = painterResource(id = R.drawable.purple_parrot),
                contentDescription = "紫色鸚鵡波波",
                modifier = Modifier
                    .size(avatarSize - 4.dp)
                    .clip(CircleShape)
            )
        }

        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(2.dp)
        ) {
            Text(
                text = "波波・鸚鵡學習教練",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold
                ),
                color = EnglishCoachColors.Purple
            )
            Text(
                text = customMessage ?: context.defaultMessage,
                style = EnglishCoachTypography.caption.copy(
                    fontSize = if (compact) 12.sp else 13.sp,
                    lineHeight = 18.sp
                ),
                color = MaterialTheme.colorScheme.onSurface
            )
        }
    }
}
