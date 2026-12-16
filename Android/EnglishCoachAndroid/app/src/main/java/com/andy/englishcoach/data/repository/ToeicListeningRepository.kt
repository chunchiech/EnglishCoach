package com.andy.englishcoach.data.repository

import android.content.Context
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.ToeicQuestionBankImporter
import com.andy.englishcoach.data.database.dao.ToeicListeningDao
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.database.entity.ToeicTestResultEntity
import com.andy.englishcoach.data.database.relation.ToeicGroupWithQuestions
import com.andy.englishcoach.data.database.relation.ToeicQuestionWithMaterial
import com.andy.englishcoach.data.model.toeic.ToeicPart
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Repository providing access to TOEIC Listening questions, materials, and test records.
 */
class ToeicListeningRepository(
    private val context: Context,
    private val database: EnglishCoachDatabase,
    private val ioDispatcher: CoroutineDispatcher = Dispatchers.IO
) {
    private val dao: ToeicListeningDao = database.toeicListeningDao()

    /**
     * Ensures question bank has been seeded into Room database.
     */
    suspend fun ensureQuestionBankLoaded(forceUpdate: Boolean = false): Boolean =
        withContext(ioDispatcher) {
            ToeicQuestionBankImporter.initializeIfNeeded(context, database, forceUpdate)
        }

    suspend fun getQuestions(part: ToeicPart): List<ToeicQuestionEntity> =
        withContext(ioDispatcher) {
            dao.getQuestionsByPart(part.id)
        }

    suspend fun getQuestion(id: String): ToeicQuestionEntity? =
        withContext(ioDispatcher) {
            dao.getQuestionById(id)
        }

    suspend fun getQuestionWithMaterial(id: String): ToeicQuestionWithMaterial? =
        withContext(ioDispatcher) {
            dao.getQuestionWithMaterialById(id)
        }

    suspend fun getQuestionsWithMaterial(part: ToeicPart): List<ToeicQuestionWithMaterial> =
        withContext(ioDispatcher) {
            dao.getQuestionsWithMaterialByPart(part.id)
        }

    suspend fun getGroups(part: ToeicPart): List<ToeicGroupWithQuestions> =
        withContext(ioDispatcher) {
            dao.getGroupsWithQuestionsByPart(part.id)
        }

    suspend fun getMaterial(id: String): ToeicAudioMaterialEntity? =
        withContext(ioDispatcher) {
            dao.getMaterialById(id)
        }

    suspend fun countQuestions(): Int = withContext(ioDispatcher) {
        dao.countQuestions()
    }

    suspend fun countQuestions(part: ToeicPart): Int = withContext(ioDispatcher) {
        dao.countQuestionsByPart(part.id)
    }

    suspend fun saveTestResult(result: ToeicTestResultEntity) = withContext(ioDispatcher) {
        dao.insertTestResult(result)
    }

    suspend fun getTestResults(part: ToeicPart): List<ToeicTestResultEntity> =
        withContext(ioDispatcher) {
            dao.getTestResultsByPart(part.id)
        }

    suspend fun getRecentTestResults(limit: Int = 50): List<ToeicTestResultEntity> =
        withContext(ioDispatcher) {
            dao.getRecentTestResults(limit)
        }

    // MARK: - Unlocked Questions

    suspend fun isQuestionUnlocked(questionId: String): Boolean = withContext(ioDispatcher) {
        dao.isQuestionUnlocked(questionId)
    }

    suspend fun getUnlockedQuestionIds(part: ToeicPart): Set<String> = withContext(ioDispatcher) {
        dao.getUnlockedQuestionIdsByPart(part.id).toSet()
    }

    suspend fun getAllUnlockedQuestionIds(): Set<String> = withContext(ioDispatcher) {
        dao.getAllUnlockedQuestionIds().toSet()
    }

    suspend fun unlockQuestion(questionId: String, part: ToeicPart) = withContext(ioDispatcher) {
        dao.insertUnlockedQuestion(
            com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity(
                questionId = questionId,
                part = part.id
            )
        )
    }

    suspend fun countUnlockedQuestions(part: ToeicPart): Int = withContext(ioDispatcher) {
        dao.countUnlockedQuestionsByPart(part.id)
    }
}
