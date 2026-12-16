package com.andy.englishcoach.translation

import android.content.Context
import android.content.SharedPreferences
import com.andy.englishcoach.data.model.Word
import java.time.LocalDate
import java.time.ZoneId
import kotlin.random.Random

/**
 * Persists the daily randomly selected word for "單字例句・情境翻譯" using Asia/Taipei date boundaries.
 * Guarantees the same word & example sentence are shown throughout the same Taipei calendar day
 * across re-entries and app restarts, and re-rolls only after crossing midnight in Asia/Taipei.
 */
class DailyContextTranslationPreferences(
    private val prefs: SharedPreferences,
    private val taipeiDateProvider: () -> LocalDate = { LocalDate.now(TAIPEI_ZONE) }
) {
    companion object {
        val TAIPEI_ZONE: ZoneId = ZoneId.of("Asia/Taipei")
        private const val PREFS_NAME = "daily_context_translation_prefs"
        private const val KEY_DATE = "daily_context_date"
        private const val KEY_WORD = "daily_context_word"

        fun create(context: Context): DailyContextTranslationPreferences {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return DailyContextTranslationPreferences(prefs)
        }
    }

    fun currentTaipeiDateKey(): String = taipeiDateProvider().toString()

    fun getSavedDateKey(): String? = prefs.getString(KEY_DATE, null)

    fun getSavedWordKey(): String? = prefs.getString(KEY_WORD, null)

    fun saveDailySelection(dateKey: String, wordKey: String) {
        prefs.edit()
            .putString(KEY_DATE, dateKey)
            .putString(KEY_WORD, wordKey)
            .apply()
    }

    fun clear() {
        prefs.edit().clear().apply()
    }

    /**
     * Returns the persisted daily word if it is still valid for today's Asia/Taipei date;
     * otherwise randomly draws one valid candidate from [allWords], persists it, and returns it.
     */
    fun selectOrReuseDailyWord(
        allWords: List<Word>,
        random: Random = Random.Default
    ): Word? {
        val candidates = DailyContextWordSelector.validCandidates(allWords)
        if (candidates.isEmpty()) return null

        val todayKey = currentTaipeiDateKey()
        val savedDate = getSavedDateKey()
        val savedWordKey = getSavedWordKey()

        if (savedDate == todayKey && !savedWordKey.isNullOrBlank()) {
            val existing = candidates.firstOrNull { it.word.equals(savedWordKey, ignoreCase = true) }
            if (existing != null) {
                return existing
            }
        }

        val picked = candidates[random.nextInt(candidates.size)]
        saveDailySelection(todayKey, picked.word)
        return picked
    }
}

object DailyContextWordSelector {

    fun isStrictlyValid(word: Word): Boolean {
        return word.word.isNotBlank() &&
            word.phonetic.isNotBlank() &&
            word.partOfSpeech.isNotBlank() &&
            word.translation.isNotBlank() &&
            word.example.isNotBlank() &&
            word.exampleTranslation.isNotBlank() &&
            word.example.contains(word.word.trim(), ignoreCase = true)
    }

    fun isBasicValidWithContainment(word: Word): Boolean {
        return word.word.isNotBlank() &&
            word.translation.isNotBlank() &&
            word.example.isNotBlank() &&
            word.exampleTranslation.isNotBlank() &&
            word.example.contains(word.word.trim(), ignoreCase = true)
    }

    fun isBasicValid(word: Word): Boolean {
        return word.word.isNotBlank() &&
            word.translation.isNotBlank() &&
            word.example.isNotBlank() &&
            word.exampleTranslation.isNotBlank()
    }

    fun validCandidates(allWords: List<Word>): List<Word> {
        val strict = allWords.filter(::isStrictlyValid)
        if (strict.isNotEmpty()) return strict

        val containment = allWords.filter(::isBasicValidWithContainment)
        if (containment.isNotEmpty()) return containment

        return allWords.filter(::isBasicValid)
    }
}
