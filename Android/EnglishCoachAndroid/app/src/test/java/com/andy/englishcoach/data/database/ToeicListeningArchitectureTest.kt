package com.andy.englishcoach.data.database

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.audio.DefaultToeicAudioPlayer
import com.andy.englishcoach.audio.ToeicPlaybackStatus
import com.andy.englishcoach.data.database.converter.ToeicTypeConverters
import com.andy.englishcoach.data.database.dao.ToeicListeningDao
import com.andy.englishcoach.data.database.dao.VocabularyDao
import com.andy.englishcoach.data.database.dao.WordProgressDao
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.database.entity.ToeicTestResultEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.model.toeic.ToeicPracticeMode
import com.andy.englishcoach.util.TtsManager
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.FileInputStream
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
class ToeicListeningArchitectureTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var toeicDao: ToeicListeningDao
    private lateinit var vocabDao: VocabularyDao
    private lateinit var progressDao: WordProgressDao

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        toeicDao = db.toeicListeningDao()
        vocabDao = db.vocabularyDao()
        progressDao = db.wordProgressDao()

        // Populate vocabulary to guarantee cross-table non-interference
        val possiblePaths = listOf(
            File("src/main/assets/toeic_3600.csv"),
            File("app/src/main/assets/toeic_3600.csv"),
            File("../app/src/main/assets/toeic_3600.csv")
        )
        val csvFile = possiblePaths.firstOrNull { it.exists() }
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

    @Test
    fun testToeicPartEnumDefinitions() {
        assertEquals("part1", ToeicPart.PART1.id)
        assertEquals(1, ToeicPart.PART1.number)
        assertEquals(4, ToeicPart.PART1.optionCount)

        assertEquals("part2", ToeicPart.PART2.id)
        assertEquals(2, ToeicPart.PART2.number)
        assertEquals(3, ToeicPart.PART2.optionCount) // Part 2 only has 3 options (A, B, C)

        assertEquals("part3", ToeicPart.PART3.id)
        assertEquals(3, ToeicPart.PART3.number)
        assertEquals(4, ToeicPart.PART3.optionCount)

        assertEquals("part4", ToeicPart.PART4.id)
        assertEquals(4, ToeicPart.PART4.number)
        assertEquals(4, ToeicPart.PART4.optionCount)

        assertEquals(ToeicPart.PART1, ToeicPart.fromId("part1"))
        assertEquals(ToeicPart.PART2, ToeicPart.fromId("PART2"))
        assertEquals(ToeicPart.PART3, ToeicPart.fromId("part3"))
        assertEquals(ToeicPart.PART4, ToeicPart.fromId("part4"))
        assertEquals(ToeicPart.PART1, ToeicPart.fromId("unknown")) // default fallback
    }

    @Test
    fun testToeicPracticeModeDefinitions() {
        assertEquals("learning", ToeicPracticeMode.LEARNING.id)
        assertEquals("test", ToeicPracticeMode.TEST.id)
        assertEquals(ToeicPracticeMode.LEARNING, ToeicPracticeMode.fromId("learning"))
        assertEquals(ToeicPracticeMode.TEST, ToeicPracticeMode.fromId("test"))
    }

    @Test
    fun testTypeConverterStringListSerialization() {
        val converter = ToeicTypeConverters()
        val originalList = listOf(
            "(A) He is presenting data on a \"whiteboard\".",
            "(B) She's typing, fast & accurately.",
            "(C) Option with symbols: $100, 50%!"
        )

        val json = converter.fromStringList(originalList)
        assertTrue(json.startsWith("["))
        assertTrue(json.endsWith("]"))

        val restoredList = converter.toStringList(json)
        assertEquals(originalList.size, restoredList.size)
        assertEquals(originalList[0], restoredList[0])
        assertEquals(originalList[1], restoredList[1])
        assertEquals(originalList[2], restoredList[2])

        // Edge cases
        assertEquals("[]", converter.fromStringList(null))
        assertEquals(emptyList<String>(), converter.toStringList(null))
        assertEquals(emptyList<String>(), converter.toStringList(""))
        assertEquals(emptyList<String>(), converter.toStringList("invalid-json"))
    }

    @Test
    fun testInsertAndQueryPart1Questions() {
        val p1 = ToeicQuestionEntity(
            id = "p1_01",
            part = "part1",
            imageName = "part1_01",
            audioScript = "(A) He is presenting data.\n(B) He is typing.\n(C) He is pouring coffee.\n(D) He is walking out.",
            prompt = "請觀察題目圖片，選出最貼切的動作或場景描述：",
            options = listOf(
                "(A) He is presenting data on a whiteboard.",
                "(B) He is typing on a laptop computer.",
                "(C) He is pouring a cup of coffee.",
                "(D) He is walking out of the conference room."
            ),
            correctAnswer = 0,
            promptTranslation = "請觀察題目圖片，選出最貼切的動作或場景描述：",
            optionsTranslation = listOf(
                "(A) 他正在白板前展示數據資料。",
                "(B) 他正在筆記型電腦上打字。",
                "(C) 他正在倒一杯咖啡。",
                "(D) 他正走出會議室。"
            ),
            scriptTranslation = "逐字稿翻譯",
            keyClue = "【單人動作題策略】關注主詞的肢體動作。",
            optionExplanations = listOf(
                "(A) 正確：男子正在白板前說明圖表數據。",
                "(B) 錯誤：筆電放置在桌上。",
                "(C) 錯誤：桌上有水杯但無倒水動作。",
                "(D) 錯誤：男子站立於白板前。"
            ),
            difficulty = 1,
            tags = listOf("Office", "Meeting"),
            questionOrder = 1
        )

        toeicDao.insertQuestion(p1)

        val retrieved = toeicDao.getQuestionById("p1_01")
        assertNotNull(retrieved)
        assertEquals("part1_01", retrieved?.imageName)
        assertEquals(ToeicPart.PART1, retrieved?.toeicPart)
        assertEquals(4, retrieved?.options?.size)
        assertEquals(0, retrieved?.correctAnswer)
        assertEquals(1, retrieved?.difficulty)
        assertEquals(listOf("Office", "Meeting"), retrieved?.tags)
    }

    @Test
    fun testInsertAndQueryPart2QuestionWithThreeOptions() {
        val p2 = ToeicQuestionEntity(
            id = "p2_01",
            part = "part2",
            audioScript = "When is the project deadline?\n(A) At the end of this month.\n(B) Yes, I finished it.\n(C) In the conference room.",
            prompt = "聆聽英文問題，從三個應答中選出最合適的回覆：",
            options = listOf(
                "(A) At the end of this month.",
                "(B) Yes, I finished it.",
                "(C) In the conference room."
            ),
            correctAnswer = 0,
            promptTranslation = "專案截止日是什麼時候？",
            optionsTranslation = listOf(
                "(A) 這個月底。",
                "(B) 是的，我已經做完了。",
                "(C) 在會議室裡。"
            ),
            scriptTranslation = "問題逐字稿",
            keyClue = "【When 疑問句策略】核心為詢問時間，直觀回答時間副詞。",
            optionExplanations = listOf(
                "(A) 正確：直接回答時間。",
                "(B) 錯誤：When 特殊疑問句不可用 Yes/No 回答。",
                "(C) 錯誤：回答的是地點（Where）。"
            ),
            difficulty = 1,
            tags = listOf("Deadline", "When"),
            questionOrder = 1
        )

        toeicDao.insertQuestion(p2)

        val retrieved = toeicDao.getQuestionById("p2_01")
        assertNotNull(retrieved)
        assertEquals(ToeicPart.PART2, retrieved?.toeicPart)
        assertEquals(3, retrieved?.options?.size)
        assertEquals(0, retrieved?.correctAnswer)
    }

    @Test
    fun testPart3GroupAndSubQuestionsRelation() {
        // Shared Dialogue Material for Group 1
        val material = ToeicAudioMaterialEntity(
            id = "p3_group_01",
            part = "part3",
            title = "Product Launch Budget",
            contextDescription = "Two colleagues discussing budget allocations",
            audioScript = "Man: Have you seen the budget proposal?\nWoman: Yes, the venue rental is fine but marketing is high.",
            scriptTranslation = "男：你看過預算提案了嗎？\n女：看過了，場地租金合理但行銷預算偏高。",
            audioFileName = null
        )
        toeicDao.insertMaterial(material)

        val q1 = ToeicQuestionEntity(
            id = "p3_01_q1",
            part = "part3",
            materialId = "p3_group_01",
            audioScript = material.audioScript,
            prompt = "What are the speakers mainly discussing?",
            options = listOf(
                "(A) A venue schedule",
                "(B) A product launch budget",
                "(C) Hiring interns",
                "(D) Feedback results"
            ),
            correctAnswer = 1,
            promptTranslation = "說話者主要在討論什麼？",
            optionsTranslation = listOf(
                "(A) 場地時程",
                "(B) 產品發表會預算",
                "(C) 招募實習生",
                "(D) 回饋結果"
            ),
            scriptTranslation = material.scriptTranslation,
            keyClue = "開首提及 budget proposal。",
            optionExplanations = listOf("(A) 錯誤", "(B) 正確", "(C) 錯誤", "(D) 錯誤"),
            difficulty = 1,
            tags = listOf("Budget"),
            questionOrder = 1
        )

        val q2 = ToeicQuestionEntity(
            id = "p3_01_q2",
            part = "part3",
            materialId = "p3_group_01",
            audioScript = material.audioScript,
            prompt = "Why did expenses increase?",
            options = listOf(
                "(A) Print catalogs",
                "(B) Extra venue staff",
                "(C) Video advertisements",
                "(D) Catering services"
            ),
            correctAnswer = 2,
            promptTranslation = "為什麼支出增加了？",
            optionsTranslation = listOf(
                "(A) 印製型錄",
                "(B) 額外工作人員",
                "(C) 影音廣告投放",
                "(D) 外燴服務"
            ),
            scriptTranslation = material.scriptTranslation,
            keyClue = "提及 digital video ads。",
            optionExplanations = listOf("(A) 錯誤", "(B) 錯誤", "(C) 正確", "(D) 錯誤"),
            difficulty = 2,
            tags = listOf("Marketing"),
            questionOrder = 2
        )

        toeicDao.insertQuestions(listOf(q1, q2))

        // 1. Query Question with Material Relation
        val q1WithMaterial = toeicDao.getQuestionWithMaterialById("p3_01_q1")
        assertNotNull(q1WithMaterial)
        assertEquals("p3_01_q1", q1WithMaterial?.question?.id)
        assertEquals("p3_group_01", q1WithMaterial?.material?.id)
        assertEquals("Product Launch Budget", q1WithMaterial?.material?.title)
        assertEquals(material.audioScript, q1WithMaterial?.material?.audioScript)

        // 2. Query Group with Questions Relation
        val groups = toeicDao.getGroupsWithQuestionsByPart("part3")
        assertEquals(1, groups.size)
        val group = groups[0]
        assertEquals("p3_group_01", group.material.id)
        assertEquals(2, group.questions.size)
        assertEquals("p3_01_q1", group.questions[0].id)
        assertEquals("p3_01_q2", group.questions[1].id)
    }

    @Test
    fun testTestResultPersistenceAndQueries() {
        val result1 = ToeicTestResultEntity(
            id = "res_01",
            part = "part1",
            mode = "learning",
            totalCount = 10,
            correctCount = 9,
            timestampMs = 1700000000000L,
            answersJson = "{\"p1_01\": 0, \"p1_02\": 1}"
        )
        val result2 = ToeicTestResultEntity(
            id = "res_02",
            part = "part1",
            mode = "test",
            totalCount = 20,
            correctCount = 15,
            timestampMs = 1700005000000L,
            answersJson = "{}"
        )

        toeicDao.insertTestResult(result1)
        toeicDao.insertTestResult(result2)

        val part1Results = toeicDao.getTestResultsByPart("part1")
        assertEquals(2, part1Results.size)
        // Check order by timestamp DESC
        assertEquals("res_02", part1Results[0].id)
        assertEquals(75, part1Results[0].scorePercentage)
        assertEquals(ToeicPracticeMode.TEST, part1Results[0].practiceMode)

        assertEquals("res_01", part1Results[1].id)
        assertEquals(90, part1Results[1].scorePercentage)
        assertEquals(ToeicPracticeMode.LEARNING, part1Results[1].practiceMode)

        val recent = toeicDao.getRecentTestResults(1)
        assertEquals(1, recent.size)
        assertEquals("res_02", recent[0].id)

        // Clear test results
        val deletedCount = toeicDao.clearTestResults()
        assertEquals(2, deletedCount)
        assertTrue(toeicDao.getTestResultsByPart("part1").isEmpty())
    }

    @Test
    fun testExistingVocabularyAndSm2ProgressUntouched() {
        val wordCount = vocabDao.countWords()
        assertEquals("Existing vocabulary database of 3,600 words must be preserved", 3600, wordCount)

        // Test SM-2 progress record creation & query alongside TOEIC Listening tables
        val progress = WordProgressEntity(
            word = "abandon",
            learned = true,
            learnedDate = "2026-10-24",
            correctCount = 3,
            wrongCount = 0,
            easinessFactor = 2.6,
            intervalDays = 6,
            repetitionCount = 2,
            nextReviewDate = "2026-10-30"
        )
        progressDao.insertOrUpdate(progress)

        val retrievedProgress = progressDao.getProgress("abandon")
        assertNotNull(retrievedProgress)
        assertEquals(2.6, retrievedProgress?.easinessFactor ?: 0.0, 0.001)
        assertEquals(6, retrievedProgress?.intervalDays)

        // Verify count of words due for review is independent
        val reviewCount = progressDao.getReviewCount("2026-10-31")
        assertEquals(1, reviewCount)
    }

    @Test
    fun testAudioPlayerLifecycleAndSpeed() {
        // Use a pre-authorized TTS manager to avoid reflection issues
        val fakeTts = FakeCallbackTtsManager(context)
        fakeTts.authorizeToeic()
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
        
        assertEquals(ToeicPlaybackStatus.IDLE, player.playbackState.value.status)
        assertEquals(1.0f, player.playbackState.value.speed)

        player.setPlaybackSpeed(0.8f)
        assertEquals(0.8f, player.playbackState.value.speed)

        player.setPlaybackSpeed(1.2f)
        assertEquals(1.2f, player.playbackState.value.speed)

        // Play script via fallback
        player.playScript("(A) Walking down the hall.\n(B) Opening the door.", "test_id")
        assertEquals(ToeicPlaybackStatus.PLAYING, player.playbackState.value.status)
        assertEquals("test_id", player.playbackState.value.currentPlayingId)

        player.pause()
        assertEquals(ToeicPlaybackStatus.PAUSED, player.playbackState.value.status)

        player.resume()
        assertEquals(ToeicPlaybackStatus.PLAYING, player.playbackState.value.status)

        player.stop()
        assertEquals(ToeicPlaybackStatus.IDLE, player.playbackState.value.status)
        assertNull(player.playbackState.value.currentPlayingId)

        player.release()
    }

    /**
     * Controllable [TtsManager] test double that records speech invocations and lets unit tests
     * deterministically trigger utterance start/done/error callbacks without real Android TTS latency.
     */
    private class FakeCallbackTtsManager(context: Context) : TtsManager(context) {
        data class UtteranceRequest(
            val text: String,
            val locale: Locale,
            val onStart: (() -> Unit)?,
            val onDone: (() -> Unit)?,
            val onError: ((String?) -> Unit)?
        )

        val spokenRequests = mutableListOf<UtteranceRequest>()
        val appliedSpeechRates = mutableListOf<Float>()
        var stopCount = 0
        var shutdownCount = 0
        var supportSpeedControl = true
        var failSpeakWithError: String? = null

        override fun speakManually(text: String, locale: Locale) {
            speakManuallyWithCallbacks(text, locale, null, null, null)
        }

        override fun speakManuallyWithCallbacks(
            text: String,
            locale: Locale,
            onStart: (() -> Unit)?,
            onDone: (() -> Unit)?,
            onError: ((String?) -> Unit)?
        ): String? {
            val error = failSpeakWithError
            if (error != null) {
                onError?.invoke(error)
                return null
            }
            val req = UtteranceRequest(text, locale, onStart, onDone, onError)
            spokenRequests.add(req)
            onStart?.invoke()
            return "fake_utterance_${spokenRequests.size}"
        }

        override fun speakAutoToeic(
            text: String,
            locale: Locale,
            onStart: (() -> Unit)?,
            onDone: (() -> Unit)?,
            onError: ((String?) -> Unit)?,
            onStop: (() -> Unit)?
        ): String? {
            val error = failSpeakWithError
            if (error != null) {
                onError?.invoke(error)
                return null
            }
            val req = UtteranceRequest(text, locale, onStart, onDone, onError)
            spokenRequests.add(req)
            onStart?.invoke()
            return "fake_utterance_${spokenRequests.size}"
        }

        override fun setSpeechRate(rate: Float) {
            setSpeechRateWithResult(rate)
        }

        override fun setSpeechRateWithResult(rate: Float): Boolean {
            if (!supportSpeedControl) return false
            appliedSpeechRates.add(rate)
            return true
        }

        override fun stop() {
            stopCount++
        }

        override fun shutdown() {
            shutdownCount++
        }

        fun completeLatest() {
            spokenRequests.lastOrNull()?.onDone?.invoke()
        }

        fun completeAt(requestIndex: Int) {
            spokenRequests.getOrNull(requestIndex)?.onDone?.invoke()
        }
    }

    @Test
    fun testUnlockedQuestionDaoOperations() {
        // Insert question
        val q1 = ToeicQuestionEntity(
            id = "p1_test_unlock",
            part = "part1",
            audioScript = "Test script",
            prompt = "Prompt",
            options = listOf("(A)", "(B)", "(C)", "(D)"),
            correctAnswer = 0,
            promptTranslation = "翻譯",
            optionsTranslation = listOf("A", "B", "C", "D"),
            scriptTranslation = "逐字稿翻譯",
            keyClue = "線索",
            optionExplanations = listOf("解析A", "解析B", "解析C", "解析D")
        )
        toeicDao.insertQuestion(q1)

        assertFalse(toeicDao.isQuestionUnlocked("p1_test_unlock"))
        assertEquals(0, toeicDao.countUnlockedQuestions())

        // Unlock question
        toeicDao.insertUnlockedQuestion(
            com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity(
                questionId = "p1_test_unlock",
                part = "part1"
            )
        )

        assertTrue(toeicDao.isQuestionUnlocked("p1_test_unlock"))
        assertEquals(1, toeicDao.countUnlockedQuestions())
        assertEquals(1, toeicDao.countUnlockedQuestionsByPart("part1"))
        assertEquals(0, toeicDao.countUnlockedQuestionsByPart("part2"))
        assertEquals(listOf("p1_test_unlock"), toeicDao.getUnlockedQuestionIdsByPart("part1"))
    }
}
