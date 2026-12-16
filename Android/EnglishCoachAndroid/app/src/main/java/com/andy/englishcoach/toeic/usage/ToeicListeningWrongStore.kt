package com.andy.englishcoach.toeic.usage

import android.content.Context
import android.content.SharedPreferences

/**
 * Isolated wrong-answer queue for TOEIC Listening (Part 1-4).
 * Strictly separated from Daily Vocabulary SM-2 and TOEIC Reading wrong questions.
 */
class ToeicListeningWrongStore(
    private val prefs: SharedPreferences
) {
    companion object {
        const val PREFS_NAME = "englishcoach_toeic_listening_wrong"
        const val KEY_WRONG_IDS = "toeic_listening_wrong_ids"

        fun create(context: Context): ToeicListeningWrongStore {
            return ToeicListeningWrongStore(context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
        }
    }

    fun getWrongQuestionIds(): List<String> {
        val raw = prefs.getString(KEY_WRONG_IDS, null) ?: return emptyList()
        if (raw.isBlank()) return emptyList()
        return raw.split(",").map { it.trim() }.filter { it.isNotEmpty() }
    }

    fun getWrongCount(): Int = getWrongQuestionIds().size

    fun recordAnswer(questionId: String, isCorrect: Boolean) {
        val current = getWrongQuestionIds().toMutableList()
        if (isCorrect) {
            current.removeAll { it == questionId }
        } else if (questionId !in current) {
            current.add(questionId)
        }
        prefs.edit().putString(KEY_WRONG_IDS, current.joinToString(",")).apply()
    }

    fun clearAll() {
        prefs.edit().remove(KEY_WRONG_IDS).apply()
    }
}
