package com.andy.englishcoach.speaking

import java.util.Locale
import kotlin.math.roundToInt

/**
 * Result of local Speech-to-Text transcript comparison against a target English sentence.
 *
 * IMPORTANT:
 * This represents text similarity between recognized speech transcript and target text,
 * NOT phonetic/acoustic pronunciation scoring.
 */
data class SpeakingComparisonResult(
    val targetText: String,
    val recognizedText: String,
    val normalizedTarget: String,
    val normalizedRecognized: String,
    val targetWords: List<String>,
    val recognizedWords: List<String>,
    val matchedWordCount: Int,
    val missedWords: List<String>,
    val extraWords: List<String>,
    val similarityPercentage: Int,
    val feedbackHint: String
) {
    val totalTargetWords: Int
        get() = targetWords.size

    val isExactMatch: Boolean
        get() = targetWords.isNotEmpty() &&
            missedWords.isEmpty() &&
            extraWords.isEmpty() &&
            matchedWordCount == targetWords.size
}

/**
 * Deterministic, offline-first text comparison engine for vocabulary contextual speaking practice.
 * Performs normalization (case-insensitive, punctuation-insensitive, whitespace-collapsed) and
 * Longest Common Subsequence (LCS) word alignment to identify matched, missed, and extra words.
 */
object SpeakingTextComparisonEngine {

    private val SMART_APOSTROPHE_REGEX = Regex("[’‘`]")
    private val NON_WORD_PUNCTUATION_REGEX = Regex("[^a-z0-9'\\s]")
    private val EDGE_APOSTROPHE_REGEX = Regex("(^'+|'+$)")
    private val MULTI_SPACE_REGEX = Regex("\\s+")

    /**
     * Normalizes an English sentence for fair Speech-to-Text comparison:
     * - Lowercases text using Locale.US
     * - Normalizes smart apostrophes and preserves internal contractions (e.g., don't)
     * - Strips punctuation symbols
     * - Collapses consecutive whitespace into single spaces and trims ends
     */
    fun normalize(text: String): String {
        if (text.isBlank()) return ""
        val lower = text
            .replace(SMART_APOSTROPHE_REGEX, "'")
            .lowercase(Locale.US)
        val withoutPunctuation = lower
            .replace(NON_WORD_PUNCTUATION_REGEX, " ")
            .replace(MULTI_SPACE_REGEX, " ")
            .trim()
        if (withoutPunctuation.isEmpty()) return ""
        return withoutPunctuation
            .split(" ")
            .map { it.replace(EDGE_APOSTROPHE_REGEX, "") }
            .filter { it.isNotEmpty() }
            .joinToString(" ")
    }

    fun tokenize(text: String): List<String> {
        val normalized = normalize(text)
        if (normalized.isEmpty()) return emptyList()
        return normalized.split(" ")
    }

    /**
     * Compares [recognizedText] (Speech-to-Text output) against [targetText] (vocabulary example sentence).
     */
    fun compare(targetText: String, recognizedText: String): SpeakingComparisonResult {
        val normalizedTarget = normalize(targetText)
        val normalizedRecognized = normalize(recognizedText)
        val targetWords = if (normalizedTarget.isEmpty()) emptyList() else normalizedTarget.split(" ")
        val recognizedWords = if (normalizedRecognized.isEmpty()) emptyList() else normalizedRecognized.split(" ")

        if (targetWords.isEmpty()) {
            return SpeakingComparisonResult(
                targetText = targetText,
                recognizedText = recognizedText.trim(),
                normalizedTarget = normalizedTarget,
                normalizedRecognized = normalizedRecognized,
                targetWords = emptyList(),
                recognizedWords = recognizedWords,
                matchedWordCount = 0,
                missedWords = emptyList(),
                extraWords = recognizedWords,
                similarityPercentage = 0,
                feedbackHint = "此單字目前沒有可比對的目標英文例句。"
            )
        }

        if (recognizedWords.isEmpty()) {
            return SpeakingComparisonResult(
                targetText = targetText,
                recognizedText = recognizedText.trim(),
                normalizedTarget = normalizedTarget,
                normalizedRecognized = normalizedRecognized,
                targetWords = targetWords,
                recognizedWords = emptyList(),
                matchedWordCount = 0,
                missedWords = targetWords,
                extraWords = emptyList(),
                similarityPercentage = 0,
                feedbackHint = "尚未辨識到有效語音，請靠近麥克風並清楚朗讀例句後再試一次。"
            )
        }

        // Order-preserving LCS alignment between targetWords and recognizedWords
        val m = targetWords.size
        val n = recognizedWords.size
        val dp = Array(m + 1) { IntArray(n + 1) }

        for (i in 1..m) {
            for (j in 1..n) {
                dp[i][j] = if (targetWords[i - 1] == recognizedWords[j - 1]) {
                    dp[i - 1][j - 1] + 1
                } else {
                    maxOf(dp[i - 1][j], dp[i][j - 1])
                }
            }
        }

        val matchedTargetIndices = BooleanArray(m)
        val matchedRecognizedIndices = BooleanArray(n)
        var i = m
        var j = n
        while (i > 0 && j > 0) {
            if (targetWords[i - 1] == recognizedWords[j - 1]) {
                matchedTargetIndices[i - 1] = true
                matchedRecognizedIndices[j - 1] = true
                i--
                j--
            } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                i--
            } else {
                j--
            }
        }

        val matchedCount = dp[m][n]
        val missedWords = targetWords.filterIndexed { idx, _ -> !matchedTargetIndices[idx] }
        val extraWords = recognizedWords.filterIndexed { idx, _ -> !matchedRecognizedIndices[idx] }

        // Dice / F1 word-level similarity: penalizes both missed target words and extra filler words
        val similarity = ((2.0 * matchedCount) / (m + n) * 100.0)
            .roundToInt()
            .coerceIn(0, 100)

        val hint = buildFeedbackHint(
            similarity = similarity,
            missedWords = missedWords,
            extraWords = extraWords
        )

        return SpeakingComparisonResult(
            targetText = targetText,
            recognizedText = recognizedText.trim(),
            normalizedTarget = normalizedTarget,
            normalizedRecognized = normalizedRecognized,
            targetWords = targetWords,
            recognizedWords = recognizedWords,
            matchedWordCount = matchedCount,
            missedWords = missedWords,
            extraWords = extraWords,
            similarityPercentage = similarity,
            feedbackHint = hint
        )
    }

    private fun buildFeedbackHint(
        similarity: Int,
        missedWords: List<String>,
        extraWords: List<String>
    ): String {
        return when {
            similarity == 100 && missedWords.isEmpty() && extraWords.isEmpty() ->
                "太棒了！語音辨識文字與目標例句完全一致，繼續保持這個節奏！"
            similarity >= 80 ->
                if (missedWords.isNotEmpty()) {
                    "很不錯！再特別注意未辨識到的單字（${missedWords.take(3).joinToString("、")}），就能更流暢。"
                } else {
                    "表現很好！辨識文字與例句高度接近，可以試著更精簡地貼合原句。"
                }
            similarity >= 50 ->
                "已有不錯的掌握度！建議先再聽一次例句發音，特別練習下方標示的遺漏單字後再錄一次。"
            else ->
                "建議先點擊「朗讀例句」聆聽節奏，放慢語速分段唸出來再試一次！"
        }
    }
}
