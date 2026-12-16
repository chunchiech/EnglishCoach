package com.andy.englishcoach.data.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Upsert
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.database.entity.ToeicTestResultEntity
import com.andy.englishcoach.data.database.relation.ToeicGroupWithQuestions
import com.andy.englishcoach.data.database.relation.ToeicQuestionWithMaterial

/**
 * Unified Data Access Object for TOEIC Listening (Part 1 ~ Part 4).
 * Single unified DAO prevents duplicate code for each listening part.
 *
 * Uses @Upsert instead of @Insert(onConflict = REPLACE) for materials and questions
 * to avoid SQLite DELETE-then-INSERT behavior that triggers ON DELETE CASCADE on child
 * tables (e.g. toeic_unlocked_questions).
 */
@Dao
interface ToeicListeningDao {

    // MARK: - Audio Materials (Part 3 & 4 Shared Dialogues/Talks)

    @Upsert
    fun insertMaterials(materials: List<ToeicAudioMaterialEntity>)

    @Upsert
    fun insertMaterial(material: ToeicAudioMaterialEntity)

    @Query("SELECT * FROM toeic_audio_materials WHERE id = :id LIMIT 1")
    fun getMaterialById(id: String): ToeicAudioMaterialEntity?

    @Query("SELECT * FROM toeic_audio_materials WHERE part = :part ORDER BY id ASC")
    fun getMaterialsByPart(part: String): List<ToeicAudioMaterialEntity>

    @Query("SELECT COUNT(*) FROM toeic_audio_materials WHERE part = :part")
    fun countMaterialsByPart(part: String): Int

    // MARK: - Questions (Unified Part 1 ~ 4)

    @Upsert
    fun insertQuestions(questions: List<ToeicQuestionEntity>)

    @Upsert
    fun insertQuestion(question: ToeicQuestionEntity)

    @Query("SELECT * FROM toeic_questions WHERE id = :id LIMIT 1")
    fun getQuestionById(id: String): ToeicQuestionEntity?

    @Query("SELECT * FROM toeic_questions WHERE part = :part ORDER BY question_order ASC, id ASC")
    fun getQuestionsByPart(part: String): List<ToeicQuestionEntity>

    @Query("SELECT * FROM toeic_questions WHERE material_id = :materialId ORDER BY question_order ASC, id ASC")
    fun getQuestionsByMaterialId(materialId: String): List<ToeicQuestionEntity>

    @Query("SELECT COUNT(*) FROM toeic_questions")
    fun countQuestions(): Int

    @Query("SELECT COUNT(*) FROM toeic_questions WHERE part = :part")
    fun countQuestionsByPart(part: String): Int

    // MARK: - Relational Queries

    @Transaction
    @Query("SELECT * FROM toeic_questions WHERE id = :id LIMIT 1")
    fun getQuestionWithMaterialById(id: String): ToeicQuestionWithMaterial?

    @Transaction
    @Query("SELECT * FROM toeic_questions WHERE part = :part ORDER BY question_order ASC, id ASC")
    fun getQuestionsWithMaterialByPart(part: String): List<ToeicQuestionWithMaterial>

    @Transaction
    @Query("SELECT * FROM toeic_audio_materials WHERE part = :part ORDER BY id ASC")
    fun getGroupsWithQuestionsByPart(part: String): List<ToeicGroupWithQuestions>

    @Transaction
    @Query("SELECT * FROM toeic_audio_materials WHERE id = :id LIMIT 1")
    fun getGroupWithQuestionsById(id: String): ToeicGroupWithQuestions?

    // MARK: - Test Results / History

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    fun insertTestResult(result: ToeicTestResultEntity)

    @Query("SELECT * FROM toeic_test_results WHERE id = :id LIMIT 1")
    fun getTestResultById(id: String): ToeicTestResultEntity?

    @Query("SELECT * FROM toeic_test_results WHERE part = :part ORDER BY timestamp_ms DESC")
    fun getTestResultsByPart(part: String): List<ToeicTestResultEntity>

    @Query("SELECT * FROM toeic_test_results ORDER BY timestamp_ms DESC LIMIT :limit")
    fun getRecentTestResults(limit: Int = 50): List<ToeicTestResultEntity>

    @Query("DELETE FROM toeic_test_results")
    fun clearTestResults(): Int

    // MARK: - Unlocked Questions (Permanent Access)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    fun insertUnlockedQuestion(unlockedQuestion: com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    fun insertUnlockedQuestions(unlockedQuestions: List<com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity>)

    @Query("SELECT question_id FROM toeic_unlocked_questions WHERE part = :part ORDER BY unlocked_at_ms ASC")
    fun getUnlockedQuestionIdsByPart(part: String): List<String>

    @Query("SELECT question_id FROM toeic_unlocked_questions ORDER BY unlocked_at_ms ASC")
    fun getAllUnlockedQuestionIds(): List<String>

    @Query("SELECT EXISTS(SELECT 1 FROM toeic_unlocked_questions WHERE question_id = :questionId)")
    fun isQuestionUnlocked(questionId: String): Boolean

    @Query("SELECT COUNT(*) FROM toeic_unlocked_questions WHERE part = :part")
    fun countUnlockedQuestionsByPart(part: String): Int

    @Query("SELECT COUNT(*) FROM toeic_unlocked_questions")
    fun countUnlockedQuestions(): Int
}
