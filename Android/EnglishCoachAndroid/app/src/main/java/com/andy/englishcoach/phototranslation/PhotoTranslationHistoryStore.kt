package com.andy.englishcoach.phototranslation

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

/**
 * Text-only Photo Translation history record (never persists images or temporary file URIs).
 * Mirrors iOS PhotoTranslationHistoryView.swift privacy-safe text history without altering Room v6.
 */
data class PhotoTranslationHistoryItem(
    val id: String = UUID.randomUUID().toString(),
    val originalText: String,
    val translatedText: String,
    val timestampMs: Long = System.currentTimeMillis()
)

interface PhotoTranslationHistoryStore {
    fun loadHistory(): List<PhotoTranslationHistoryItem>
    fun saveRecord(originalText: String, translatedText: String): PhotoTranslationHistoryItem
    fun deleteRecord(id: String)
    fun clearAll()
}

class InMemoryPhotoTranslationHistoryStore(
    private val maxItems: Int = MAX_HISTORY_ITEMS
) : PhotoTranslationHistoryStore {

    companion object {
        const val MAX_HISTORY_ITEMS = 30
    }

    private val items = mutableListOf<PhotoTranslationHistoryItem>()

    override fun loadHistory(): List<PhotoTranslationHistoryItem> = items.toList()

    override fun saveRecord(originalText: String, translatedText: String): PhotoTranslationHistoryItem {
        val record = PhotoTranslationHistoryItem(
            originalText = originalText.trim(),
            translatedText = translatedText.trim()
        )
        items.add(0, record)
        while (items.size > maxItems) {
            items.removeAt(items.lastIndex)
        }
        return record
    }

    override fun deleteRecord(id: String) {
        items.removeAll { it.id == id }
    }

    override fun clearAll() {
        items.clear()
    }
}

class SharedPreferencesPhotoTranslationHistoryStore(
    private val prefs: SharedPreferences,
    private val maxItems: Int = InMemoryPhotoTranslationHistoryStore.MAX_HISTORY_ITEMS
) : PhotoTranslationHistoryStore {

    companion object {
        private const val PREF_NAME = "english_coach_photo_translation_history"
        private const val KEY_ITEMS_JSON = "history_items_json"

        fun create(context: Context): SharedPreferencesPhotoTranslationHistoryStore {
            val prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            return SharedPreferencesPhotoTranslationHistoryStore(prefs)
        }
    }

    @Synchronized
    override fun loadHistory(): List<PhotoTranslationHistoryItem> {
        val raw = prefs.getString(KEY_ITEMS_JSON, null) ?: return emptyList()
        return runCatching {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val id = obj.optString("id").ifBlank { UUID.randomUUID().toString() }
                    val original = obj.optString("originalText")
                    val translated = obj.optString("translatedText")
                    val timestamp = obj.optLong("timestampMs", 0L)
                    if (original.isNotBlank() && translated.isNotBlank()) {
                        add(
                            PhotoTranslationHistoryItem(
                                id = id,
                                originalText = original,
                                translatedText = translated,
                                timestampMs = timestamp
                            )
                        )
                    }
                }
            }
        }.getOrDefault(emptyList())
    }

    @Synchronized
    override fun saveRecord(originalText: String, translatedText: String): PhotoTranslationHistoryItem {
        val current = loadHistory().toMutableList()
        val record = PhotoTranslationHistoryItem(
            originalText = originalText.trim(),
            translatedText = translatedText.trim()
        )
        current.add(0, record)
        val trimmed = current.take(maxItems)
        persist(trimmed)
        return record
    }

    @Synchronized
    override fun deleteRecord(id: String) {
        val updated = loadHistory().filterNot { it.id == id }
        persist(updated)
    }

    @Synchronized
    override fun clearAll() {
        prefs.edit().remove(KEY_ITEMS_JSON).apply()
    }

    private fun persist(items: List<PhotoTranslationHistoryItem>) {
        val array = JSONArray()
        items.forEach { item ->
            array.put(
                JSONObject().apply {
                    put("id", item.id)
                    put("originalText", item.originalText)
                    put("translatedText", item.translatedText)
                    put("timestampMs", item.timestampMs)
                }
            )
        }
        prefs.edit().putString(KEY_ITEMS_JSON, array.toString()).apply()
    }
}
