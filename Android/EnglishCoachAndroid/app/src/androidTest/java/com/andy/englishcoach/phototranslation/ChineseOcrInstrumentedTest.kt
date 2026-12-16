package com.andy.englishcoach.phototranslation

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.andy.englishcoach.translation.model.TranslationDirection
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import kotlin.random.Random

/**
 * M13 Instrumented OCR Test Suite running real on-device ML Kit Latin + Chinese Bundled Models
 * completely offline on Android Emulator / Device.
 * Note: Tests printed/rendered typography only (not handwriting).
 */
@RunWith(AndroidJUnit4::class)
class ChineseOcrInstrumentedTest {

    companion object {
        private const val TAG = "M13_OCR_TEST"
    }

    private fun renderTextBitmap(
        width: Int,
        height: Int,
        lines: List<Pair<String, Float>>,
        textSize: Float = 42f
    ): Bitmap {
        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        canvas.drawColor(Color.WHITE)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.BLACK
            this.textSize = textSize
        }
        lines.forEach { (text, y) ->
            canvas.drawText(text, 40f, y, paint)
        }
        return bmp
    }

    @Test
    fun runAllTenOcrCases_offlineBundledModels() = runBlocking {
        val service = MlKitPhotoOcrService()
        try {
            // 1. 繁體中文印刷體
            val tradBmp = renderTextBitmap(1000, 300, listOf("多益商務英語學習教練" to 120f, "每日核心單字與例句練習" to 200f))
            val tradRes = service.recognizeFromBitmap(tradBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_1_TRAD_ZH: ${tradRes.fullText.replace("\n", " | ")}")
            assertTrue("Expected Chinese OCR text, got: ${tradRes.fullText}", tradRes.fullText.isNotBlank())
            tradBmp.recycle()

            // 2. 英文印刷體
            val enBmp = renderTextBitmap(1000, 300, listOf("The marketing campaign was aimed" to 120f, "at young professionals." to 200f))
            val enRes = service.recognizeFromBitmap(enBmp, TranslationDirection.ENGLISH_TO_CHINESE).getOrThrow()
            Log.i(TAG, "CASE_2_EN: ${enRes.fullText.replace("\n", " | ")}")
            assertTrue(enRes.fullText.contains("marketing", ignoreCase = true))
            enBmp.recycle()

            // 3. 中英混合段落
            val mixBmp = renderTextBitmap(1200, 300, listOf("準備 TOEIC Part 7 閱讀測驗" to 120f, "重點是 Business Vocabulary" to 200f))
            val mixRes = service.recognizeFromBitmap(mixBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_3_MIXED: ${mixRes.fullText.replace("\n", " | ")}")
            assertTrue(mixRes.fullText.contains("TOEIC", ignoreCase = true))
            mixBmp.recycle()

            // 4. 多段落文件
            val multiBmp = renderTextBitmap(
                1000, 700,
                listOf("第一段：會議議程確認" to 100f, "第二段：專案進度報告" to 320f, "第三段：預算審查結論" to 540f)
            )
            val multiRes = service.recognizeFromBitmap(multiBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_4_MULTI_PARA (${multiRes.blocks.size} blocks): ${multiRes.fullText.replace("\n", " | ")}")
            assertTrue(multiRes.blocks.size >= 2)
            multiBmp.recycle()

            // 5. 橫式圖片 (Landscape)
            val landBmp = renderTextBitmap(1280, 480, listOf("橫式商務文件測試 Landscape Test" to 240f))
            val landRes = service.recognizeFromBitmap(landBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_5_LANDSCAPE: ${landRes.fullText.replace("\n", " | ")}")
            assertTrue(landRes.fullText.isNotBlank())
            landBmp.recycle()

            // 6. 直式圖片 (Portrait)
            val portBmp = renderTextBitmap(600, 1200, listOf("直式文件測試" to 300f, "Portrait Document" to 420f))
            val portRes = service.recognizeFromBitmap(portBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_6_PORTRAIT: ${portRes.fullText.replace("\n", " | ")}")
            assertTrue(portRes.fullText.isNotBlank())
            portBmp.recycle()

            // 7. 低解析度圖片
            val lowBmp = renderTextBitmap(320, 160, listOf("低解析測試 LowRes" to 90f), textSize = 22f)
            val lowRes = service.recognizeFromBitmap(lowBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_7_LOWRES: ${lowRes.fullText.replace("\n", " | ")}")
            lowBmp.recycle()

            // 8. 長圖片 (Tall image)
            val longBmp = renderTextBitmap(800, 2400, listOf("長圖片頂部標題" to 140f, "長圖片中段內容" to 1200f, "長圖片底部結尾" to 2200f))
            val longRes = service.recognizeFromBitmap(longBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_8_LONG (${longRes.blocks.size} blocks): ${longRes.fullText.replace("\n", " | ")}")
            assertTrue(longRes.fullText.isNotBlank())
            longBmp.recycle()

            // 9. 空白圖片
            val blankBmp = Bitmap.createBitmap(400, 400, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
            val blankRes = service.recognizeFromBitmap(blankBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_9_BLANK: '${blankRes.fullText}' (blocks=${blankRes.blocks.size})")
            assertTrue(blankRes.fullText.isBlank())
            blankBmp.recycle()

            // 10. 無法辨識的圖片 (隨機雜訊)
            val noiseBmp = Bitmap.createBitmap(400, 400, Bitmap.Config.ARGB_8888)
            val rng = Random(42)
            val pixels = IntArray(400 * 400) { Color.rgb(rng.nextInt(256), rng.nextInt(256), rng.nextInt(256)) }
            noiseBmp.setPixels(pixels, 0, 400, 0, 0, 400, 400)
            val noiseRes = service.recognizeFromBitmap(noiseBmp, TranslationDirection.CHINESE_TO_ENGLISH).getOrThrow()
            Log.i(TAG, "CASE_10_NOISE: '${noiseRes.fullText}' (blocks=${noiseRes.blocks.size})")
            noiseBmp.recycle()
        } finally {
            service.close()
        }
    }
}
