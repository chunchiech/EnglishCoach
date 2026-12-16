package com.andy.englishcoach.announcement

import android.content.Context
import android.content.SharedPreferences

/**
 * Persistence abstraction separating user announcement read status from announcement content.
 * Uses SharedPreferences in production (zero Room schema impact, zero PII).
 */
interface AnnouncementReadStore {
    fun loadReadIds(): Set<String>
    fun saveReadIds(ids: Set<String>)
    fun clear()
}

class SharedPreferencesAnnouncementReadStore(
    private val prefs: SharedPreferences
) : AnnouncementReadStore {

    override fun loadReadIds(): Set<String> {
        return prefs.getStringSet(KEY_READ_IDS, emptySet())?.toSet() ?: emptySet()
    }

    override fun saveReadIds(ids: Set<String>) {
        prefs.edit().putStringSet(KEY_READ_IDS, ids.toSet()).apply()
    }

    override fun clear() {
        prefs.edit().remove(KEY_READ_IDS).apply()
    }

    companion object {
        const val PREFS_NAME = "englishcoach_announcements"
        const val KEY_READ_IDS = "englishcoach_announcement_read_ids"

        fun create(context: Context): SharedPreferencesAnnouncementReadStore {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return SharedPreferencesAnnouncementReadStore(prefs)
        }
    }
}

/**
 * In-memory implementation for fast, deterministic unit tests.
 */
class InMemoryAnnouncementReadStore(
    initialReadIds: Set<String> = emptySet()
) : AnnouncementReadStore {
    private var readIds: Set<String> = initialReadIds.toSet()

    override fun loadReadIds(): Set<String> = readIds.toSet()

    override fun saveReadIds(ids: Set<String>) {
        readIds = ids.toSet()
    }

    override fun clear() {
        readIds = emptySet()
    }
}
