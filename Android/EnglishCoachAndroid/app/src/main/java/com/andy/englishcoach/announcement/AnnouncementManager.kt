package com.andy.englishcoach.announcement

import android.content.Context
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Immutable UI snapshot exposed by [AnnouncementManager] for Dashboard and Announcement Center screens.
 */
data class AnnouncementUiState(
    val activeAnnouncements: List<Announcement> = emptyList(),
    val readIds: Set<String> = emptySet()
) {
    val latestAnnouncement: Announcement?
        get() = activeAnnouncements.firstOrNull()

    val isEmpty: Boolean
        get() = activeAnnouncements.isEmpty()

    val unreadCount: Int
        get() = activeAnnouncements.count { it.id !in readIds }

    val hasUnreadAnnouncements: Boolean
        get() = unreadCount > 0

    fun isRead(id: String): Boolean = id in readIds

    fun isUnread(announcement: Announcement): Boolean = announcement.id !in readIds

    fun filteredBy(category: AnnouncementCategory?): List<Announcement> {
        return if (category == null) activeAnnouncements
        else activeAnnouncements.filter { it.category == category }
    }
}

/**
 * Manages in-app announcements with local read-state persistence.
 * - Filters out expired announcements based on [clockMillisProvider].
 * - Sorts pinned announcements first, then most recently published, then id ascending.
 * - Separates content from persisted read state and reserves [refreshFromRemote] for future API expansion.
 */
class AnnouncementManager(
    private val readStore: AnnouncementReadStore,
    private val dataSource: AnnouncementDataSource = LocalAnnouncementProvider(),
    private val clockMillisProvider: () -> Long = { System.currentTimeMillis() }
) {
    private var allAnnouncements: List<Announcement> = dataSource.loadAnnouncements()
    private var readIds: MutableSet<String> = readStore.loadReadIds().toMutableSet()

    private val _uiState = MutableStateFlow(buildUiState())
    val uiState: StateFlow<AnnouncementUiState> = _uiState.asStateFlow()

    val activeAnnouncements: List<Announcement>
        get() = activeAnnouncements(atMillis = clockMillisProvider())

    val latestAnnouncement: Announcement?
        get() = activeAnnouncements.firstOrNull()

    val isEmpty: Boolean
        get() = activeAnnouncements.isEmpty()

    val unreadCount: Int
        get() = unreadCount(atMillis = clockMillisProvider())

    val hasUnreadAnnouncements: Boolean
        get() = unreadCount > 0

    fun activeAnnouncements(
        category: AnnouncementCategory? = null,
        atMillis: Long = clockMillisProvider()
    ): List<Announcement> {
        val sorted = allAnnouncements
            .filter { !it.isExpired(atMillis) }
            .sortedWith(
                compareByDescending<Announcement> { it.isPinned }
                    .thenByDescending { it.publishedAtMillis }
                    .thenBy { it.id }
            )
        return if (category == null) sorted else sorted.filter { it.category == category }
    }

    fun isRead(id: String): Boolean = id in readIds

    fun isUnread(announcement: Announcement): Boolean = announcement.id !in readIds

    fun unreadCount(atMillis: Long = clockMillisProvider()): Int {
        return activeAnnouncements(atMillis = atMillis).count { it.id !in readIds }
    }

    fun markAsRead(id: String) {
        if (readIds.add(id)) {
            readStore.saveReadIds(readIds)
            emitState()
        }
    }

    fun markAllAsRead() {
        val activeIds = activeAnnouncements.map { it.id }
        if (activeIds.isEmpty()) return
        val before = readIds.size
        readIds.addAll(activeIds)
        if (readIds.size != before) {
            readStore.saveReadIds(readIds)
            emitState()
        }
    }

    /**
     * Refreshes the active/expired window (e.g. when returning to Dashboard after midnight).
     */
    fun refreshActiveWindow() {
        emitState()
    }

    /**
     * Reloads from local data source while preserving user read state.
     */
    fun reloadLocalAnnouncements() {
        allAnnouncements = dataSource.loadAnnouncements()
        emitState()
    }

    /**
     * Replaces in-memory announcements while preserving user read state.
     */
    fun updateAnnouncements(announcements: List<Announcement>) {
        allAnnouncements = announcements
        emitState()
    }

    /**
     * Reserved hook for future remote announcement API integration.
     */
    suspend fun refreshFromRemote(remoteDataSource: RemoteAnnouncementDataSource) {
        val fetched = remoteDataSource.fetchAnnouncements()
        allAnnouncements = fetched
        emitState()
    }

    fun resetReadState() {
        readIds.clear()
        readStore.clear()
        emitState()
    }

    private fun buildUiState(): AnnouncementUiState {
        return AnnouncementUiState(
            activeAnnouncements = activeAnnouncements(atMillis = clockMillisProvider()),
            readIds = readIds.toSet()
        )
    }

    private fun emitState() {
        _uiState.value = buildUiState()
    }

    companion object {
        fun create(
            context: Context,
            dataSource: AnnouncementDataSource = LocalAnnouncementProvider(),
            clockMillisProvider: () -> Long = { System.currentTimeMillis() }
        ): AnnouncementManager {
            return AnnouncementManager(
                readStore = SharedPreferencesAnnouncementReadStore.create(context),
                dataSource = dataSource,
                clockMillisProvider = clockMillisProvider
            )
        }
    }
}
