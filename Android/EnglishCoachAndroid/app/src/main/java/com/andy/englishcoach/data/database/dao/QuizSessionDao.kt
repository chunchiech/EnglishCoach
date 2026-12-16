package com.andy.englishcoach.data.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.andy.englishcoach.data.database.entity.QuizSessionEntity

/**
 * Summary projection aggregating official quiz session results for Dashboard accuracy calculation.
 */
data class QuizAccuracySummary(
    val totalCorrect: Int,
    val totalWrong: Int,
    val totalAttempts: Int,
    val sessionCount: Int
)

@Dao
interface QuizSessionDao {

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    fun insert(session: QuizSessionEntity): Long

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    fun insertAll(sessions: List<QuizSessionEntity>): List<Long>

    @Query("SELECT * FROM quiz_sessions WHERE id = :sessionId LIMIT 1")
    fun getSessionById(sessionId: String): QuizSessionEntity?

    @Query("SELECT COUNT(*) FROM quiz_sessions")
    fun countSessions(): Int

    /**
     * Official quiz accuracy summary scoped to a specific TOEIC level (e.g. toeic_basic, toeic_advanced, toeic_gold).
     * Excludes LEGACY_MIGRATION and other non-official quiz types.
     */
    @Query("""
        SELECT 
            COALESCE(SUM(correct_count), 0) AS totalCorrect,
            COALESCE(SUM(wrong_count), 0) AS totalWrong,
            COALESCE(SUM(total_count), 0) AS totalAttempts,
            COUNT(*) AS sessionCount
        FROM quiz_sessions
        WHERE quiz_type IN ('DAILY_QUIZ', 'REVIEW_QUIZ') AND level_id = :levelId
    """)
    fun getOfficialAccuracySummaryByLevel(levelId: String): QuizAccuracySummary

    /**
     * Aggregates all official quiz sessions (Daily Quiz + Review Quiz) across all levels.
     * Excludes LEGACY_MIGRATION.
     */
    @Query("""
        SELECT 
            COALESCE(SUM(correct_count), 0) AS totalCorrect,
            COALESCE(SUM(wrong_count), 0) AS totalWrong,
            COALESCE(SUM(total_count), 0) AS totalAttempts,
            COUNT(*) AS sessionCount
        FROM quiz_sessions
        WHERE quiz_type IN ('DAILY_QUIZ', 'REVIEW_QUIZ')
    """)
    fun getOfficialAccuracySummary(): QuizAccuracySummary

    /**
     * Aggregates legacy historical quiz summary synthesized during database migration.
     * Only queries records with quiz_type = 'LEGACY_MIGRATION'.
     */
    @Query("""
        SELECT 
            COALESCE(SUM(correct_count), 0) AS totalCorrect,
            COALESCE(SUM(wrong_count), 0) AS totalWrong,
            COALESCE(SUM(total_count), 0) AS totalAttempts,
            COUNT(*) AS sessionCount
        FROM quiz_sessions
        WHERE quiz_type = 'LEGACY_MIGRATION'
    """)
    fun getLegacyAccuracySummary(): QuizAccuracySummary

    /**
     * Preserved for backward compatibility. Strictly excludes legacy migration data.
     */
    @Query("""
        SELECT 
            COALESCE(SUM(correct_count), 0) AS totalCorrect,
            COALESCE(SUM(wrong_count), 0) AS totalWrong,
            COALESCE(SUM(total_count), 0) AS totalAttempts,
            COUNT(*) AS sessionCount
        FROM quiz_sessions
        WHERE quiz_type IN ('DAILY_QUIZ', 'REVIEW_QUIZ')
    """)
    fun getQuizAccuracySummary(): QuizAccuracySummary

    @Query("SELECT * FROM quiz_sessions ORDER BY timestamp_ms DESC")
    fun getAllSessions(): List<QuizSessionEntity>

    @Query("SELECT * FROM quiz_sessions WHERE quiz_type = :quizType ORDER BY timestamp_ms DESC")
    fun getSessionsByType(quizType: String): List<QuizSessionEntity>

    @Query("SELECT * FROM quiz_sessions WHERE level_id = :levelId ORDER BY timestamp_ms DESC")
    fun getSessionsByLevel(levelId: String): List<QuizSessionEntity>

    @Query("DELETE FROM quiz_sessions")
    fun clearAll()
}
