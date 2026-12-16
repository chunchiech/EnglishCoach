package com.andy.englishcoach.ui.celebration

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import android.provider.Settings
import androidx.compose.ui.platform.LocalContext
import androidx.compose.runtime.remember
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.andy.englishcoach.R
import com.andy.englishcoach.ui.theme.EnglishCoachColors

/**
 * Animated Purple Parrot hero component representing EnglishCoach's signature mascot.
 * Features a gentle floating, subtle rotation, and breathing radial glow animation.
 * Respects Android accessibility Reduce Motion (ANIMATOR_DURATION_SCALE == 0f).
 */
@Composable
fun AnimatedPurpleParrotHero(
    modifier: Modifier = Modifier,
    size: Dp = 108.dp,
    containerHeight: Dp = 160.dp
) {
    val context = LocalContext.current
    val reduceMotion = remember(context) {
        runCatching {
            Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
        }.getOrDefault(false)
    }

    val offsetY: Float
    val rotationAngle: Float
    val glowScale: Float
    if (reduceMotion) {
        offsetY = 0f
        rotationAngle = 0f
        glowScale = 1.0f
    } else {
        val infiniteTransition = rememberInfiniteTransition(label = "parrot_hero_anim")
        val animY by infiniteTransition.animateFloat(
            initialValue = -6f,
            targetValue = 6f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 1800, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "offsetY"
        )
        val animRot by infiniteTransition.animateFloat(
            initialValue = -2.2f,
            targetValue = 2.2f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 1800, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "rotationAngle"
        )
        val animGlow by infiniteTransition.animateFloat(
            initialValue = 0.94f,
            targetValue = 1.08f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 1800, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "glowScale"
        )
        offsetY = animY
        rotationAngle = animRot
        glowScale = animGlow
    }

    Box(
        modifier = modifier
            .fillMaxWidth()
            .height(containerHeight),
        contentAlignment = Alignment.Center
    ) {
        // Purple Glow Backdrop
        Box(
            modifier = Modifier
                .size(size * 1.5f)
                .scale(glowScale)
                .clip(CircleShape)
                .background(
                    Brush.radialGradient(
                        colors = listOf(
                            EnglishCoachColors.Purple.copy(alpha = 0.28f),
                            Color.Transparent
                        )
                    )
                )
        )

        // Official Purple Parrot Graphic
        Image(
            painter = painterResource(id = R.drawable.purple_parrot),
            contentDescription = "Purple Parrot Hero",
            modifier = Modifier
                .size(size)
                .offset(y = offsetY.dp)
                .rotate(rotationAngle)
                .shadow(
                    elevation = 12.dp,
                    shape = RoundedCornerShape(24.dp),
                    clip = false,
                    ambientColor = EnglishCoachColors.Purple.copy(alpha = 0.4f),
                    spotColor = EnglishCoachColors.Purple.copy(alpha = 0.4f)
                )
                .clip(RoundedCornerShape(24.dp))
                .border(1.5.dp, Color.White.copy(alpha = 0.6f), RoundedCornerShape(24.dp))
        )
    }
}
