package com.andy.englishcoach.data.database

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.data.database.dao.ToeicListeningDao
import com.andy.englishcoach.data.database.dao.VocabularyDao
import com.andy.englishcoach.data.database.dao.WordProgressDao
import com.andy.englishcoach.data.database.entity.ToeicTestResultEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.model.toeic.ToeicPracticeMode
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.FileInputStream

@RunWith(RobolectricTestRunner::class)
class ToeicQuestionBankImporterTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var toeicDao: ToeicListeningDao
    private lateinit var vocabDao: VocabularyDao
    private lateinit var progressDao: WordProgressDao
    private lateinit var jsonFile: File

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        toeicDao = db.toeicListeningDao()
        vocabDao = db.vocabularyDao()
        progressDao = db.wordProgressDao()

        val possibleJsonPaths = listOf(
            File("src/main/assets/toeic_listening_102.json"),
            File("app/src/main/assets/toeic_listening_102.json"),
            File("../app/src/main/assets/toeic_listening_102.json")
        )
        jsonFile = possibleJsonPaths.firstOrNull { it.exists() }
            ?: throw IllegalStateException("toeic_listening_102.json asset file not found")

        // Pre-populate 3,600 vocabulary database to guarantee coexistence and data safety
        val possibleCsvPaths = listOf(
            File("src/main/assets/toeic_3600.csv"),
            File("app/src/main/assets/toeic_3600.csv"),
            File("../app/src/main/assets/toeic_3600.csv")
        )
        val csvFile = possibleCsvPaths.firstOrNull { it.exists() }
        if (csvFile != null) {
            FileInputStream(csvFile).use { stream ->
                VocabularyDatabaseInitializer.populateFromStream(db, stream)
            }
        }
    }

    @After
    fun tearDown() {
        db.close()
    }

    private fun doImport(): ToeicImportResult {
        return FileInputStream(jsonFile).use { stream ->
            ToeicQuestionBankImporter.populateFromStream(db, stream)
        }
    }

    @Test
    fun testInitialImportQuestionAndPartCounts() {
        val result = doImport()
        assertTrue("Import must succeed", result.isSuccess)
        assertEquals("Total imported questions must be exactly 102", 102, result.questionsImported)
        assertEquals("Total imported materials must be exactly 18", 18, result.materialsImported)

        assertEquals("Total questions in Room must be 102", 102, toeicDao.countQuestions())
        assertEquals("Part 1 count must be exactly 25", 25, toeicDao.countQuestionsByPart("part1"))
        assertEquals("Part 2 count must be exactly 25", 25, toeicDao.countQuestionsByPart("part2"))
        assertEquals("Part 3 count must be exactly 26", 26, toeicDao.countQuestionsByPart("part3"))
        assertEquals("Part 4 count must be exactly 26", 26, toeicDao.countQuestionsByPart("part4"))

        assertEquals("Part 3 materials must be 9 groups", 9, toeicDao.countMaterialsByPart("part3"))
        assertEquals("Part 4 materials must be 9 groups", 9, toeicDao.countMaterialsByPart("part4"))
    }

    @Test
    fun testNoDuplicateQuestionAndMaterialIds() {
        doImport()

        val allP1 = toeicDao.getQuestionsByPart("part1")
        val allP2 = toeicDao.getQuestionsByPart("part2")
        val allP3 = toeicDao.getQuestionsByPart("part3")
        val allP4 = toeicDao.getQuestionsByPart("part4")
        val allQuestions = allP1 + allP2 + allP3 + allP4

        val questionIds = allQuestions.map { it.id }
        assertEquals(102, questionIds.size)
        assertEquals("All 102 question IDs must be unique", 102, questionIds.toSet().size)

        val matP3 = toeicDao.getMaterialsByPart("part3")
        val matP4 = toeicDao.getMaterialsByPart("part4")
        val allMaterials = matP3 + matP4
        val materialIds = allMaterials.map { it.id }
        assertEquals(18, materialIds.size)
        assertEquals("All 18 material IDs must be unique", 18, materialIds.toSet().size)
    }

    @Test
    fun testPart1ImageIdentifierIntegrity() {
        doImport()

        val part1Questions = toeicDao.getQuestionsByPart("part1")
        assertEquals(25, part1Questions.size)

        val possibleDrawableDirs = listOf(
            File("src/main/res/drawable"),
            File("app/src/main/res/drawable"),
            File("../app/src/main/res/drawable")
        )
        val drawableDir = possibleDrawableDirs.firstOrNull { it.exists() }
        assertNotNull("Drawable directory must exist", drawableDir)

        for (q in part1Questions) {
            val imgName = q.imageName
            assertNotNull("Part 1 question ${q.id} must have an imageName", imgName)
            assertTrue("imageName must start with part1_", imgName!!.startsWith("part1_"))

            // Verify physical PNG file existence in Android res/drawable
            val imgFile = File(drawableDir, "$imgName.png")
            assertTrue("Physical image file $imgName.png must exist in drawable directory", imgFile.exists())
        }
    }

    @Test
    fun testOptionCountsAndCorrectAnswerIndices() {
        doImport()

        val allQuestions = listOf("part1", "part2", "part3", "part4").flatMap { toeicDao.getQuestionsByPart(it) }

        for (q in allQuestions) {
            val options = q.options
            assertNotNull("Options list cannot be null for ${q.id}", options)

            if (q.part == "part2") {
                assertEquals("Part 2 question ${q.id} must have exactly 3 options (A, B, C)", 3, options.size)
            } else {
                assertEquals("${q.part} question ${q.id} must have exactly 4 options (A, B, C, D)", 4, options.size)
            }

            assertTrue(
                "correctAnswer for ${q.id} (${q.correctAnswer}) must be within bounds 0 until ${options.size}",
                q.correctAnswer in 0 until options.size
            )

            assertEquals(
                "optionsTranslation size must match options size for ${q.id}",
                options.size,
                q.optionsTranslation.size
            )

            assertEquals(
                "optionExplanations size must match options size for ${q.id}",
                options.size,
                q.optionExplanations.size
            )
        }
    }

    @Test
    fun testPart3AndPart4GroupRelations() {
        doImport()

        val p3Materials = toeicDao.getMaterialsByPart("part3")
        val p3MaterialIds = p3Materials.map { it.id }.toSet()
        val p3Questions = toeicDao.getQuestionsByPart("part3")

        for (q in p3Questions) {
            assertNotNull("Part 3 question ${q.id} must have materialId", q.materialId)
            assertTrue(
                "Part 3 question ${q.id} materialId ${q.materialId} must exist in materials table",
                p3MaterialIds.contains(q.materialId)
            )

            val withMaterial = toeicDao.getQuestionWithMaterialById(q.id)
            assertNotNull(withMaterial)
            assertNotNull("Relation question -> material must resolve for ${q.id}", withMaterial?.material)
            assertEquals(q.materialId, withMaterial?.material?.id)
        }

        val p4Materials = toeicDao.getMaterialsByPart("part4")
        val p4MaterialIds = p4Materials.map { it.id }.toSet()
        val p4Questions = toeicDao.getQuestionsByPart("part4")

        for (q in p4Questions) {
            assertNotNull("Part 4 question ${q.id} must have materialId", q.materialId)
            assertTrue(
                "Part 4 question ${q.id} materialId ${q.materialId} must exist in materials table",
                p4MaterialIds.contains(q.materialId)
            )

            val withMaterial = toeicDao.getQuestionWithMaterialById(q.id)
            assertNotNull(withMaterial)
            assertNotNull("Relation question -> material must resolve for ${q.id}", withMaterial?.material)
            assertEquals(q.materialId, withMaterial?.material?.id)
        }

        // Test 1-to-N group resolution
        val p3Groups = toeicDao.getGroupsWithQuestionsByPart("part3")
        assertEquals(9, p3Groups.size)
        val totalP3SubQuestions = p3Groups.sumOf { it.questions.size }
        assertEquals(26, totalP3SubQuestions)

        val p4Groups = toeicDao.getGroupsWithQuestionsByPart("part4")
        assertEquals(9, p4Groups.size)
        val totalP4SubQuestions = p4Groups.sumOf { it.questions.size }
        assertEquals(26, totalP4SubQuestions)
    }

    @Test
    fun testRequiredFieldsNonEmpty() {
        doImport()

        val allQuestions = listOf("part1", "part2", "part3", "part4").flatMap { toeicDao.getQuestionsByPart(it) }

        for (q in allQuestions) {
            assertTrue("prompt for ${q.id} cannot be blank", q.prompt.isNotBlank())
            assertTrue("promptTranslation for ${q.id} cannot be blank", q.promptTranslation.isNotBlank())
            assertTrue("audioScript for ${q.id} cannot be blank", q.audioScript.isNotBlank())
            assertTrue("scriptTranslation for ${q.id} cannot be blank", q.scriptTranslation.isNotBlank())
            assertTrue("keyClue for ${q.id} cannot be blank", q.keyClue.isNotBlank())
            assertTrue("difficulty for ${q.id} must be in 1..3", q.difficulty in 1..3)
            assertTrue("tags for ${q.id} cannot be empty", q.tags.isNotEmpty())
        }
    }

    @Test
    fun testImportIdempotence() {
        // First import
        val firstResult = doImport()
        assertTrue(firstResult.isSuccess)
        assertEquals(102, toeicDao.countQuestions())
        assertEquals(18, toeicDao.getMaterialsByPart("part3").size + toeicDao.getMaterialsByPart("part4").size)

        // Second import (re-populating same data)
        val secondResult = doImport()
        assertTrue(secondResult.isSuccess)
        assertEquals("Count must remain exactly 102 after second import", 102, toeicDao.countQuestions())
        assertEquals("Materials must remain 18 after second import", 18, toeicDao.getMaterialsByPart("part3").size + toeicDao.getMaterialsByPart("part4").size)

        // Third import: initializeIfNeeded should detect existing bank and skip
        val performed = ToeicQuestionBankImporter.initializeIfNeeded(context, db, forceUpdate = false)
        assertFalse("initializeIfNeeded must return false when already populated", performed)
        assertEquals("Count must strictly remain 102", 102, toeicDao.countQuestions())
    }

    @Test
    fun testVocabularyAndSm2PreservedAfterImport() {
        // 1. Verify 3,600 vocabulary words are intact
        val initialWordCount = vocabDao.countWords()
        assertEquals(3600, initialWordCount)

        // 2. Insert SM-2 progress record
        val progress = WordProgressEntity(
            word = "accommodate",
            learned = true,
            learnedDate = "2026-10-24",
            correctCount = 5,
            wrongCount = 1,
            easinessFactor = 2.4,
            intervalDays = 12,
            repetitionCount = 3,
            nextReviewDate = "2026-11-05"
        )
        progressDao.insertOrUpdate(progress)

        // 3. Insert user test result
        val testResult = ToeicTestResultEntity(
            id = "test_result_user_01",
            part = "part1",
            mode = "test",
            totalCount = 10,
            correctCount = 8,
            timestampMs = System.currentTimeMillis(),
            answersJson = "{\"p1_01\": 0}"
        )
        toeicDao.insertTestResult(testResult)

        // 4. Perform question bank import
        val importResult = doImport()
        assertTrue(importResult.isSuccess)

        // 5. Verify vocabulary & SM-2 progress remain intact
        assertEquals("Vocabulary count must remain 3,600", 3600, vocabDao.countWords())
        val retrievedProgress = progressDao.getProgress("accommodate")
        assertNotNull(retrievedProgress)
        assertEquals(true, retrievedProgress?.learned)
        assertEquals(2.4, retrievedProgress?.easinessFactor ?: 0.0, 0.001)
        assertEquals(12, retrievedProgress?.intervalDays)

        // 6. Verify user test result remains intact
        val retrievedTestResult = toeicDao.getTestResultById("test_result_user_01")
        assertNotNull("User test result must not be deleted by question bank import", retrievedTestResult)
        assertEquals(8, retrievedTestResult?.correctCount)
    }

    @Test
    fun testUnlockedQuestionsPreservedAcrossReimport() {
        // 1. Initial import of 102 questions
        val firstResult = doImport()
        assertTrue(firstResult.isSuccess)
        assertEquals(102, toeicDao.countQuestions())

        // 2. User lawfully unlocks a question (e.g. p1_01)
        toeicDao.insertUnlockedQuestion(
            com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity(
                questionId = "p1_01",
                part = "part1"
            )
        )
        assertTrue("p1_01 must be unlocked", toeicDao.isQuestionUnlocked("p1_01"))
        assertEquals(1, toeicDao.countUnlockedQuestions())

        // 3. Simulate re-importing the question bank (force update / re-population)
        // With @Upsert, SQLite does an UPDATE on conflict instead of DELETE-then-INSERT,
        // avoiding ON DELETE CASCADE from deleting toeic_unlocked_questions.
        val reimportResult = doImport()
        assertTrue(reimportResult.isSuccess)

        // 4. Verify unlocked questions are completely preserved
        assertTrue(
            "p1_01 must strictly remain unlocked after re-importing the question bank",
            toeicDao.isQuestionUnlocked("p1_01")
        )
        assertEquals("Unlocked question count must remain 1", 1, toeicDao.countUnlockedQuestions())
    }

    @Test
    fun testRepositoryIntegration() = runBlocking {
        doImport()
        val repo = ToeicListeningRepository(context, db)

        assertEquals(102, repo.countQuestions())
        assertEquals(25, repo.countQuestions(ToeicPart.PART1))
        assertEquals(25, repo.countQuestions(ToeicPart.PART2))
        assertEquals(26, repo.countQuestions(ToeicPart.PART3))
        assertEquals(26, repo.countQuestions(ToeicPart.PART4))

        val p1List = repo.getQuestions(ToeicPart.PART1)
        assertEquals(25, p1List.size)
        assertEquals("p1_01", p1List[0].id)

        val q = repo.getQuestion("p1_01")
        assertNotNull(q)
        assertEquals("part1_01", q?.imageName)

        val p3Groups = repo.getGroups(ToeicPart.PART3)
        assertEquals(9, p3Groups.size)
        assertEquals("p3_group_01", p3Groups[0].material.id)

        val qWithMat = repo.getQuestionWithMaterial("p3_01_q1")
        assertNotNull(qWithMat)
        assertEquals("p3_group_01", qWithMat?.material?.id)

        // Test saving and retrieving test results via repo
        val newResult = ToeicTestResultEntity(
            id = "repo_test_01",
            part = "part2",
            mode = "learning",
            totalCount = 5,
            correctCount = 4,
            timestampMs = 1700000000000L
        )
        repo.saveTestResult(newResult)

        val p2Results = repo.getTestResults(ToeicPart.PART2)
        assertEquals(1, p2Results.size)
        assertEquals("repo_test_01", p2Results[0].id)
    }
}
