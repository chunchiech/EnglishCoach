package com.andy.englishcoach.speaking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SpeakingTextComparisonEngineTest {

    @Test
    fun normalizeStripsCasePunctuationAndExtraWhitespace() {
        val raw = "  Hello,   WORLD!!  Don’t   miss—the  9:00   meeting?  "
        val normalized = SpeakingTextComparisonEngine.normalize(raw)
        assertEquals("hello world don't miss the 9 00 meeting", normalized)
    }

    @Test
    fun compareIgnoresCaseDifferences() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "Please Submit The Report Today",
            recognizedText = "please submit the report today"
        )
        assertEquals(100, result.similarityPercentage)
        assertEquals(5, result.matchedWordCount)
        assertTrue(result.missedWords.isEmpty())
        assertTrue(result.extraWords.isEmpty())
        assertTrue(result.isExactMatch)
    }

    @Test
    fun compareIgnoresPunctuationMarks() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "Yes, we'll finalize the budget—before Friday!",
            recognizedText = "yes we'll finalize the budget before friday"
        )
        assertEquals(100, result.similarityPercentage)
        assertTrue(result.missedWords.isEmpty())
        assertTrue(result.extraWords.isEmpty())
        assertTrue(result.isExactMatch)
    }

    @Test
    fun compareIgnoresExtraSpacesAndNewlines() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "The   client   approved\t the   proposal.",
            recognizedText = "   The client approved the proposal   "
        )
        assertEquals(100, result.similarityPercentage)
        assertEquals(5, result.matchedWordCount)
        assertTrue(result.isExactMatch)
    }

    @Test
    fun compareIdenticalSentenceReturns100PercentAndPositiveHint() {
        val sentence = "The conference will begin at ten o'clock."
        val result = SpeakingTextComparisonEngine.compare(sentence, sentence)
        assertEquals(100, result.similarityPercentage)
        assertEquals(7, result.matchedWordCount)
        assertEquals(7, result.totalTargetWords)
        assertTrue(result.missedWords.isEmpty())
        assertTrue(result.extraWords.isEmpty())
        assertTrue(result.feedbackHint.isNotBlank())
    }

    @Test
    fun comparePartialMatchComputesAccurateSimilarityAndMatchedCount() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "Please review the quarterly budget report.",
            recognizedText = "please review the report"
        )
        // 4 matched out of 6 target and 4 recognized -> 2*4 / (6+4) = 80%
        assertEquals(4, result.matchedWordCount)
        assertEquals(6, result.totalTargetWords)
        assertEquals(80, result.similarityPercentage)
        assertEquals(listOf("quarterly", "budget"), result.missedWords)
        assertTrue(result.extraWords.isEmpty())
        assertFalse(result.isExactMatch)
    }

    @Test
    fun compareDetectsMissedWordsInOrder() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "We need to negotiate a better contract.",
            recognizedText = "we need a contract"
        )
        assertEquals(4, result.matchedWordCount)
        assertEquals(listOf("to", "negotiate", "better"), result.missedWords)
        assertTrue(result.extraWords.isEmpty())
    }

    @Test
    fun compareDetectsExtraRecognizedWords() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "The train arrived on time.",
            recognizedText = "the express train really arrived on time today"
        )
        assertEquals(5, result.matchedWordCount)
        assertTrue(result.missedWords.isEmpty())
        assertEquals(listOf("express", "really", "today"), result.extraWords)
        // 2*5 / (5+8) = 77%
        assertEquals(77, result.similarityPercentage)
        assertFalse(result.isExactMatch)
    }

    @Test
    fun compareBlankRecognizedResultReturnsZeroPercentAndAllWordsMissed() {
        val result = SpeakingTextComparisonEngine.compare(
            targetText = "Check the schedule carefully.",
            recognizedText = "   "
        )
        assertEquals(0, result.similarityPercentage)
        assertEquals(0, result.matchedWordCount)
        assertEquals(listOf("check", "the", "schedule", "carefully"), result.missedWords)
        assertTrue(result.extraWords.isEmpty())
        assertTrue(result.feedbackHint.contains("尚未辨識到有效語音"))
    }
}
