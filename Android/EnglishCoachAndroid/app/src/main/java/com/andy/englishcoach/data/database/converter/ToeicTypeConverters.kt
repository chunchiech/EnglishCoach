package com.andy.englishcoach.data.database.converter

import androidx.room.TypeConverter
import org.json.JSONArray

/**
 * Room TypeConverters for TOEIC question entities.
 * Handles serialization and deserialization of List<String> to JSON strings.
 */
class ToeicTypeConverters {

    @TypeConverter
    fun fromStringList(list: List<String>?): String {
        if (list == null) return "[]"
        val jsonArray = JSONArray()
        list.forEach { jsonArray.put(it) }
        return jsonArray.toString()
    }

    @TypeConverter
    fun toStringList(json: String?): List<String> {
        if (json.isNullOrEmpty()) return emptyList()
        return try {
            val jsonArray = JSONArray(json)
            val result = ArrayList<String>(jsonArray.length())
            for (i in 0 until jsonArray.length()) {
                result.add(jsonArray.getString(i))
            }
            result
        } catch (_: Exception) {
            emptyList()
        }
    }
}
