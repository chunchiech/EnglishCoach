package com.andy.englishcoach.data.preference

import android.content.Context
import android.content.SharedPreferences
import com.andy.englishcoach.data.sm2.SM2Engine
import com.andy.englishcoach.data.sm2.SM2State
import org.json.JSONArray
import org.json.JSONObject
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter

data class SavedWordItem(
    val word: String,
    val phonetic: String = "",
    val translation: String = "",
    val example: String = "",
    val exampleTranslation: String = "",
    val sourceSentence: String = "",
    val isToeicWord: Boolean = false,
    val easinessFactor: Double = 2.5,
    val intervalDays: Int = 0,
    val repetitionCount: Int = 0,
    val nextReviewDate: String = "",
    val correctCount: Int = 0,
    val wrongCount: Int = 0
)

/**
 * Standalone JSON + SharedPreferences store for Personal Saved Words & isolated SM-2 state.
 * Preserves Room Schema v6 untouched while achieving iOS PersonalSavedWordsView parity.
 */
class SavedWordsStore(
    private val prefs: SharedPreferences,
    private val clock: Clock = Clock.system(ZoneId.of("Asia/Taipei"))
) {
    companion object {
        const val PREFS_NAME = "englishcoach_saved_words"
        const val KEY_ITEMS = "user_saved_words_json"

        fun create(context: Context): SavedWordsStore {
            return SavedWordsStore(context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
        }
    }

    fun getTodayString(): String = LocalDate.now(clock).format(DateTimeFormatter.ISO_LOCAL_DATE)

    fun getAllWords(): List<SavedWordItem> {
        val raw = prefs.getString(KEY_ITEMS, null) ?: return emptyList()
        return runCatching {
            val arr = JSONArray(raw)
            buildList {
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    add(
                        SavedWordItem(
                            word = obj.optString("word", ""),
                            phonetic = obj.optString("phonetic", ""),
                            translation = obj.optString("translation", ""),
                            example = obj.optString("example", ""),
                            exampleTranslation = obj.optString("exampleTranslation", ""),
                            sourceSentence = obj.optString("sourceSentence", ""),
                            isToeicWord = obj.optBoolean("isToeicWord", false),
                            easinessFactor = obj.optDouble("easinessFactor", 2.5),
                            intervalDays = obj.optInt("intervalDays", 0),
                            repetitionCount = obj.optInt("repetitionCount", 0),
                            nextReviewDate = obj.optString("nextReviewDate", getTodayString()),
                            correctCount = obj.optInt("correctCount", 0),
                            wrongCount = obj.optInt("wrongCount", 0)
                        )
                    )
                }
            }.filter { it.word.isNotBlank() }
        }.getOrDefault(emptyList())
    }

    fun getDueWords(today: String = getTodayString()): List<SavedWordItem> {
        return getAllWords().filter { it.nextReviewDate.isBlank() || it.nextReviewDate <= today }
    }

    fun containsWord(word: String): Boolean {
        val key = word.trim().lowercase()
        return getAllWords().any { it.word.trim().lowercase() == key }
    }

    fun saveWord(item: SavedWordItem) {
        val trimmed = item.word.trim()
        if (trimmed.isBlank()) return
        val existing = getAllWords().toMutableList()
        val idx = existing.indexOfFirst { it.word.equals(trimmed, ignoreCase = true) }
        val normalized = item.copy(
            word = trimmed,
            nextReviewDate = item.nextReviewDate.ifBlank { getTodayString() }
        )
        if (idx >= 0) {
            existing[idx] = normalized
        } else {
            existing.add(0, normalized)
        }
        persist(existing)
    }

    fun deleteWord(word: String) {
        val updated = getAllWords().filterNot { it.word.equals(word.trim(), ignoreCase = true) }
        persist(updated)
    }

    fun recordReviewResult(word: String, isCorrect: Boolean) {
        val list = getAllWords().toMutableList()
        val idx = list.indexOfFirst { it.word.equals(word.trim(), ignoreCase = true) }
        if (idx < 0) return
        val current = list[idx]
        val sm2 = SM2Engine.calculate(
            currentState = SM2State(
                easinessFactor = current.easinessFactor,
                intervalDays = current.intervalDays,
                repetitionCount = current.repetitionCount,
                nextReviewDate = current.nextReviewDate
            ),
            isCorrect = isCorrect
        )
        val nextDate = LocalDate.now(clock).plusDays(sm2.intervalDays.toLong())
            .format(DateTimeFormatter.ISO_LOCAL_DATE)
        list[idx] = current.copy(
            easinessFactor = sm2.easinessFactor,
            intervalDays = sm2.intervalDays,
            repetitionCount = sm2.repetitionCount,
            nextReviewDate = nextDate,
            correctCount = current.correctCount + if (isCorrect) 1 else 0,
            wrongCount = current.wrongCount + if (isCorrect) 0 else 1
        )
        persist(list)
    }

    private fun persist(items: List<SavedWordItem>) {
        val arr = JSONArray()
        items.forEach { item ->
            arr.put(
                JSONObject().apply {
                    put("word", item.word)
                    put("phonetic", item.phonetic)
                    put("translation", item.translation)
                    put("example", item.example)
                    put("exampleTranslation", item.exampleTranslation)
                    put("sourceSentence", item.sourceSentence)
                    put("isToeicWord", item.isToeicWord)
                    put("easinessFactor", item.easinessFactor)
                    put("intervalDays", item.intervalDays)
                    put("repetitionCount", item.repetitionCount)
                    put("nextReviewDate", item.nextReviewDate)
                    put("correctCount", item.correctCount)
                    put("wrongCount", item.wrongCount)
                }
            )
        }
        prefs.edit().putString(KEY_ITEMS, arr.toString()).apply()
    }
}
