package com.andy.englishcoach.ui.dashboard

import android.content.Context
import androidx.room.Room
import androidx.sqlite.db.framework.FrameworkSQLiteOpenHelperFactory
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.QuizSessionEntity
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.data.model.quiz.QuizAnswer
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.onboarding.data.InMemoryOnboardingPreferences
import com.andy.englishcoach.ui.onboarding.OnboardingViewModel
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class DashboardAccuracyInitializationTest {

    private lateinit var context: Context
    private lateinit var database: EnglishCoachDatabase
    private lateinit var learningPrefs: InMemoryDailyLearningPreferences
    private lateinit var settingsPrefs: InMemorySettingsPreferences
    private lateinit var onboardingPrefs: InMemoryOnboardingPreferences
    private lateinit var learningRepository: DailyLearningRepository
    private lateinit var quizRepository: QuizRepository
    private lateinit var reviewRepository: ReviewRepository
    private val fixedClock = Clock.fixed(Instant.parse("2026-11-02T10:00:00Z"), ZoneId.of("UTC"))

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        database = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        learningPrefs = InMemoryDailyLearningPreferences()
        settingsPrefs = InMemorySettingsPreferences()
        onboardingPrefs = InMemoryOnboardingPreferences()

        learningRepository = DailyLearningRepository(database, learningPrefs, fixedClock)
        quizRepository = QuizRepository(database, learningPrefs, learningRepository, fixedClock)
        reviewRepository = ReviewRepository(database, learningPrefs, fixedClock)

        // Seed some sample vocabulary words for quiz testing
        database.vocabularyDao().insertAll(
            listOf(
                VocabularyEntity(word = "accept", phonetic = "/əkˈsept/", translation = "接受", example = "They accepted the offer.", exampleTranslation = "他們接受了提議。", level = "toeic_basic", difficulty = 1, topic = "Corporate", subtopic = "General", examTags = "Part5", partOfSpeech = "v."),
                VocabularyEntity(word = "confirm", phonetic = "/kənˈfɜːrm/", translation = "確認", example = "Please confirm the booking.", exampleTranslation = "請確認預訂。", level = "toeic_basic", difficulty = 1, topic = "Corporate", subtopic = "General", examTags = "Part5", partOfSpeech = "v."),
                VocabularyEntity(word = "budget", phonetic = "/ˈbʌdʒɪt/", translation = "預算", example = "We need a budget.", exampleTranslation = "我們需要預算。", level = "toeic_basic", difficulty = 2, topic = "Finance", subtopic = "Accounting", examTags = "Part5", partOfSpeech = "n."),
                VocabularyEntity(word = "invoice", phonetic = "/ˈɪnvɔɪs/", translation = "發票", example = "Check the invoice.", exampleTranslation = "檢查發票。", level = "toeic_basic", difficulty = 2, topic = "Finance", subtopic = "Billing", examTags = "Part5", partOfSpeech = "n.")
            )
        )
    }

    @After
    fun tearDown() {
        database.close()
    }

    private fun createMockWord(word: String, level: String = "toeic_basic"): Word {
        database.vocabularyDao().insertAll(
            listOf(
                VocabularyEntity(
                    word = word,
                    phonetic = "",
                    translation = "中文",
                    example = "",
                    exampleTranslation = "",
                    level = level,
                    difficulty = 1,
                    topic = "Corporate",
                    subtopic = "General",
                    examTags = "Part5",
                    partOfSpeech = "n."
                )
            )
        )
        return Word(
            word = word,
            phonetic = "",
            translation = "中文",
            example = "",
            exampleTranslation = "",
            level = level,
            difficulty = 1,
            topic = "Corporate",
            subtopic = "General",
            examTags = "Part5",
            partOfSpeech = "n."
        )
    }

    private fun createDashboardViewModel(): DashboardViewModel {
        return DashboardViewModel(
            learningRepository = learningRepository,
            quizRepository = quizRepository,
            reviewRepository = reviewRepository,
            preferences = learningPrefs,
            database = database,
            clock = fixedClock,
            entitlementProvider = DefaultBillingRepository(),
            settingsPreferences = settingsPrefs
        )
    }

    // 1. Fresh installation with no official quiz: Dashboard shows --
    @Test
    fun test01_freshInstall_noOfficialQuiz_showsNoRecord() {
        val dashboardVm = createDashboardViewModel()
        val state = dashboardVm.calculateDashboardState()

        assertNull("Accuracy must be null when no official quizzes have been taken", state.accuracy)
        assertEquals(0, state.totalAttempts)
        assertEquals(0, state.totalCorrect)
        assertEquals(0, state.totalWrong)
        assertFalse("hasQuizRecords must be false", state.hasQuizRecords)
        assertEquals("--", state.accuracyDisplayText)
        assertEquals("尚無測驗紀錄", state.accuracySubTitle)
    }

    // 2. Completing Onboarding only: Dashboard still shows --
    @Test
    fun test02_completingOnboardingOnly_stillShowsNoRecord() {
        val onboardingVm = OnboardingViewModel(
            onboardingPreferences = onboardingPrefs,
            learningRepository = learningRepository
        )
        onboardingVm.startAssessment()
        // Simulate answering onboarding questions
        onboardingVm.answerAssessmentQuestion("接受，同意")
        onboardingVm.selectTarget(ToeicTarget.BASIC)

        var finished = false
        onboardingVm.completeOnboarding { finished = true }
        assertTrue(finished)
        assertTrue(onboardingPrefs.isOnboardingCompleted())

        // Onboarding must never write to quiz_sessions
        assertEquals(0, database.quizSessionDao().countSessions())

        val dashboardVm = createDashboardViewModel()
        val state = dashboardVm.calculateDashboardState()

        assertNotEquals("Must not display 73.3%", "73.3%", state.accuracyDisplayText)
        assertNotEquals("Must not display 0.0%", "0.0%", state.accuracyDisplayText)
        assertNull("Accuracy must be null after onboarding completion alone", state.accuracy)
        assertEquals("--", state.accuracyDisplayText)
        assertEquals("尚無測驗紀錄", state.accuracySubTitle)
    }

    // 3. Completing Daily Quiz: Dashboard calculates the correct accuracy
    @Test
    fun test03_completingDailyQuiz_calculatesCorrectAccuracy() {
        // 8 correct, 2 wrong -> 80.0%
        val answers = mutableListOf<QuizAnswer>()
        for (i in 1..8) {
            answers.add(QuizAnswer(i - 1, createMockWord("word_correct_$i"), "correct", true))
        }
        for (i in 1..2) {
            answers.add(QuizAnswer(8 + i - 1, createMockWord("word_wrong_$i"), "wrong", false))
        }

        val success = quizRepository.commitQuizSession(answers)
        assertTrue(success)
        assertEquals(1, database.quizSessionDao().countSessions())

        val dashboardVm = createDashboardViewModel()
        val state = dashboardVm.calculateDashboardState()

        assertEquals(10, state.totalAttempts)
        assertEquals(8, state.totalCorrect)
        assertEquals(2, state.totalWrong)
        assertTrue(state.hasQuizRecords)
        assertEquals(80.0, state.accuracy ?: 0.0, 0.01)
        assertEquals("80.0%", state.accuracyDisplayText)
        assertEquals("正式測驗總體正確率", state.accuracySubTitle)
    }

    // 4. Completing Review Quiz: Dashboard includes valid review results
    @Test
    fun test04_completingReviewQuiz_includesValidReviewResults() {
        // Daily quiz: 5 correct, 0 wrong
        val dailyAnswers = (1..5).map { QuizAnswer(it - 1, createMockWord("daily_$it"), "correct", true) }
        quizRepository.commitQuizSession(dailyAnswers)

        // Review quiz: 3 correct, 2 wrong
        val reviewAnswers = listOf(
            QuizAnswer(0, createMockWord("rev_1"), "correct", true),
            QuizAnswer(1, createMockWord("rev_2"), "correct", true),
            QuizAnswer(2, createMockWord("rev_3"), "correct", true),
            QuizAnswer(3, createMockWord("rev_4"), "wrong", false),
            QuizAnswer(4, createMockWord("rev_5"), "wrong", false)
        )
        val reviewSuccess = reviewRepository.commitReviewQuizSession(reviewAnswers)
        assertTrue(reviewSuccess)
        assertEquals(2, database.quizSessionDao().countSessions())

        // Total: 8 correct / 10 total = 80.0%
        val dashboardVm = createDashboardViewModel()
        val state = dashboardVm.calculateDashboardState()

        assertEquals(10, state.totalAttempts)
        assertEquals(8, state.totalCorrect)
        assertEquals(2, state.totalWrong)
        assertEquals(80.0, state.accuracy ?: 0.0, 0.01)
        assertEquals("80.0%", state.accuracyDisplayText)
        assertEquals("正式測驗總體正確率", state.accuracySubTitle)
    }

    // 5. Existing user with historical progress: Legacy data is separated into independent legacy summary
    @Test
    fun test05_legacyMigration_preservesExistingUserAccuracyInLegacySummary() {
        // Simulate legacy database state at v4:
        // Populate word_progress with 11 correct and 4 wrong (the 73.3% historical data)
        for (i in 1..11) {
            val w = "legacy_correct_$i"
            createMockWord(w)
            database.wordProgressDao().insertOrUpdate(
                WordProgressEntity(word = w, learned = true, correctCount = 1, wrongCount = 0)
            )
        }
        for (i in 1..4) {
            val w = "legacy_wrong_$i"
            createMockWord(w)
            database.wordProgressDao().insertOrUpdate(
                WordProgressEntity(word = w, learned = true, correctCount = 0, wrongCount = 1)
            )
        }

        // Run the legacy migration logic
        val openHelper = database.openHelper.writableDatabase
        EnglishCoachDatabase.MIGRATION_4_5.migrate(openHelper)

        // Verify that quiz_sessions table received the legacy session record
        val legacySession = database.quizSessionDao().getSessionById("legacy_session_v4")
        assertNotNull("Legacy session must be synthesized for legacy users with quiz history", legacySession)
        assertEquals(11, legacySession!!.correctCount)
        assertEquals(4, legacySession.wrongCount)
        assertEquals(15, legacySession.totalCount)
        assertEquals(QuizSessionEntity.TYPE_LEGACY_MIGRATION, legacySession.quizType)

        // Official quiz accuracy must NOT be contaminated by legacy migration data
        val dashboardVm = createDashboardViewModel()
        val state = dashboardVm.calculateDashboardState()

        assertEquals(0, state.totalAttempts)
        assertEquals(0, state.totalCorrect)
        assertEquals(0, state.totalWrong)
        assertNull("Official accuracy must remain null until a real official quiz is taken", state.accuracy)
        assertEquals("--", state.accuracyDisplayText)
        assertEquals("尚無測驗紀錄", state.accuracySubTitle)
        assertFalse(state.hasQuizRecords)

        // Legacy historical statistics must be populated independently
        assertTrue("hasLegacyStats must be true when legacy session exists", state.hasLegacyStats)
        assertEquals(15, state.legacyTotalAttempts)
        assertEquals(11, state.legacyCorrectCount)
        assertEquals(4, state.legacyWrongCount)
        assertEquals(73.333, state.legacyAccuracy ?: 0.0, 0.1)
        assertEquals("73.3%", state.legacyAccuracyDisplayText)
    }

    // 6. Database backup restoration: No inconsistent state or fabricated test result
    @Test
    fun test06_backupRestoration_atomicPreferencesAndDbConsistency() {
        // Case A: Restored database has empty quiz history -> must show --
        database.quizSessionDao().clearAll()
        val dashboardVm = createDashboardViewModel()
        val state = dashboardVm.calculateDashboardState()

        assertEquals("--", state.accuracyDisplayText)
        assertNull(state.accuracy)

        // Case B: Even if word_progress has words learned (correct_count=0, wrong_count=0),
        // no quiz sessions exist, so accuracy remains null
        createMockWord("flashcard_word")
        database.wordProgressDao().insertOrUpdate(
            WordProgressEntity(word = "flashcard_word", learned = true, correctCount = 0, wrongCount = 0)
        )
        val stateAfterFlashcard = dashboardVm.calculateDashboardState()
        assertEquals("--", stateAfterFlashcard.accuracyDisplayText)
        assertNull(stateAfterFlashcard.accuracy)
    }

    // 7. Repeated quiz commit: Idempotency prevents duplicate statistics
    @Test
    fun test07_repeatedQuizCommit_preventsDuplicateStatistics() {
        val answers = listOf(
            QuizAnswer(0, createMockWord("idem_1"), "correct", true),
            QuizAnswer(1, createMockWord("idem_2"), "wrong", false)
        )
        val fixedSessionId = "unique_session_fixed_id_123"

        // First commit
        quizRepository.commitQuizSession(answers, sessionId = fixedSessionId)
        assertEquals(1, database.quizSessionDao().countSessions())

        var vm = createDashboardViewModel()
        var state = vm.calculateDashboardState()
        assertEquals(2, state.totalAttempts)
        assertEquals(1, state.totalCorrect)
        assertEquals(1, state.totalWrong)
        assertEquals("50.0%", state.accuracyDisplayText)

        // Repeated commit with the same sessionId (e.g. retry / duplicate click)
        quizRepository.commitQuizSession(answers, sessionId = fixedSessionId)
        assertEquals("Session count must remain 1 after repeated commit", 1, database.quizSessionDao().countSessions())

        vm = createDashboardViewModel()
        state = vm.calculateDashboardState()
        assertEquals("Total attempts must not be duplicated", 2, state.totalAttempts)
        assertEquals(1, state.totalCorrect)
        assertEquals(1, state.totalWrong)
        assertEquals("50.0%", state.accuracyDisplayText)
    }

    // 8. Existing SM-2 progress: No data loss or algorithm regression
    @Test
    fun test08_existingSm2Progress_preservesSpacedRepetitionState() {
        val word = createMockWord("sm2_test_word")
        val answer = QuizAnswer(0, word, "opt", true)

        quizRepository.commitQuizSession(listOf(answer))

        val progress = database.wordProgressDao().getProgress("sm2_test_word")
        assertNotNull(progress)
        assertTrue(progress!!.learned)
        assertEquals(1, progress.correctCount)
        assertEquals(0, progress.wrongCount)
        assertTrue("Interval days must be > 0", progress.intervalDays > 0)
        assertTrue("Easiness factor must remain valid", progress.easinessFactor >= 1.3)
        assertNotNull("Next review date must be computed", progress.nextReviewDate)
    }

    // 9. Clear quiz history restores no record state
    @Test
    fun test09_clearQuizHistory_restoresNoRecordState() {
        val answer = QuizAnswer(0, createMockWord("to_clear"), "opt", true)
        quizRepository.commitQuizSession(listOf(answer))

        var vm = createDashboardViewModel()
        var state = vm.calculateDashboardState()
        assertEquals(1, state.totalAttempts)
        assertEquals("100.0%", state.accuracyDisplayText)

        // Clear history
        quizRepository.clearQuizHistory()

        vm = createDashboardViewModel()
        state = vm.calculateDashboardState()
        assertEquals(0, state.totalAttempts)
        assertNull(state.accuracy)
        assertEquals("--", state.accuracyDisplayText)
        assertEquals("尚無測驗紀錄", state.accuracySubTitle)
    }

    // 10. Repeated Review Quiz commit: Idempotency prevents duplicate statistics
    @Test
    fun test10_repeatedReviewQuizCommit_preventsDuplicateStatistics() {
        val answers = listOf(
            QuizAnswer(0, createMockWord("rev_idem_1"), "correct", true),
            QuizAnswer(1, createMockWord("rev_idem_2"), "wrong", false)
        )
        val fixedReviewSessionId = "review_session_fixed_unique_789"

        // First commit
        val firstResult = reviewRepository.commitReviewQuizSession(answers, sessionId = fixedReviewSessionId)
        assertTrue("First commit must succeed", firstResult)
        assertEquals(1, database.quizSessionDao().countSessions())

        var vm = createDashboardViewModel()
        var state = vm.calculateDashboardState()
        assertEquals(2, state.totalAttempts)
        assertEquals(1, state.totalCorrect)
        assertEquals(1, state.totalWrong)
        assertEquals("50.0%", state.accuracyDisplayText)

        // Repeated commit with same sessionId (simulating rapid duplicate taps or retry)
        val secondResult = reviewRepository.commitReviewQuizSession(answers, sessionId = fixedReviewSessionId)
        assertTrue("Idempotent commit returns true", secondResult)
        assertEquals("Session count must remain 1 after repeated review commit", 1, database.quizSessionDao().countSessions())

        vm = createDashboardViewModel()
        state = vm.calculateDashboardState()
        assertEquals("Total attempts must not be duplicated", 2, state.totalAttempts)
        assertEquals(1, state.totalCorrect)
        assertEquals(1, state.totalWrong)
        assertEquals("50.0%", state.accuracyDisplayText)
    }

    // 11. Transaction interruption: Atomic rollback guarantees zero partial writes
    @Test
    fun test11_transactionInterruption_atomicRollback() {
        val word = createMockWord("rollback_word")
        val initialSessionsCount = database.quizSessionDao().countSessions()
        val initialProgress = database.wordProgressDao().getProgress("rollback_word")
        assertNull("Initially word progress should be null", initialProgress)

        try {
            database.runInTransaction {
                // Insert a session
                database.quizSessionDao().insert(
                    QuizSessionEntity(
                        id = "aborted_session",
                        quizType = QuizSessionEntity.TYPE_DAILY_QUIZ,
                        timestampMs = System.currentTimeMillis(),
                        date = "2026-11-02",
                        correctCount = 1,
                        wrongCount = 0,
                        totalCount = 1
                    )
                )
                // Simulate an unexpected error/interruption mid-transaction
                throw IllegalStateException("Simulated network or disk failure during commit")
            }
        } catch (_: IllegalStateException) {
            // Expected simulation exception
        }

        // Verify that the rollback was complete
        assertEquals("Session count must remain unchanged after transaction abort", initialSessionsCount, database.quizSessionDao().countSessions())
        assertNull("Aborted session record must not persist in database", database.quizSessionDao().getSessionById("aborted_session"))
        assertNull("Word progress must remain unaffected", database.wordProgressDao().getProgress("rollback_word"))
    }

    // 12. Real SQLite file migration v4 -> v5 compatibility
    @Test
    fun test12_realFileSqliteMigration_v4ToV5() {
        val dbFile = context.getDatabasePath("test_migration_real.db")
        dbFile.parentFile?.mkdirs()
        if (dbFile.exists()) dbFile.delete()

        // Create standard SQLite database using Android SQLiteOpenHelper
        val openHelper = androidx.sqlite.db.framework.FrameworkSQLiteOpenHelperFactory().create(
            androidx.sqlite.db.SupportSQLiteOpenHelper.Configuration.builder(context)
                .name(dbFile.name)
                .callback(object : androidx.sqlite.db.SupportSQLiteOpenHelper.Callback(4) {
                    override fun onCreate(db: androidx.sqlite.db.SupportSQLiteDatabase) {
                        // Create v4 schema
                        db.execSQL("CREATE TABLE IF NOT EXISTS `words` (`word` TEXT NOT NULL, `phonetic` TEXT NOT NULL, `translation` TEXT NOT NULL, `example` TEXT NOT NULL, `example_translation` TEXT NOT NULL, `level` TEXT NOT NULL, `difficulty` INTEGER NOT NULL, `topic` TEXT NOT NULL, `subtopic` TEXT NOT NULL, `exam_tags` TEXT NOT NULL, `part_of_speech` TEXT NOT NULL, PRIMARY KEY(`word`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `word_progress` (`word` TEXT NOT NULL, `learned` INTEGER NOT NULL DEFAULT 0, `learned_date` TEXT, `correct_count` INTEGER NOT NULL DEFAULT 0, `wrong_count` INTEGER NOT NULL DEFAULT 0, `easiness_factor` REAL NOT NULL DEFAULT 2.5, `interval_days` INTEGER NOT NULL DEFAULT 0, `repetition_count` INTEGER NOT NULL DEFAULT 0, `next_review_date` TEXT, PRIMARY KEY(`word`), FOREIGN KEY(`word`) REFERENCES `words`(`word`) ON UPDATE NO ACTION ON DELETE CASCADE)")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_audio_materials` (`id` TEXT NOT NULL, `part` TEXT NOT NULL, `title` TEXT NOT NULL, `context_description` TEXT, `audio_script` TEXT NOT NULL, `script_translation` TEXT NOT NULL, `audio_file_name` TEXT, `audio_duration_ms` INTEGER NOT NULL DEFAULT 0, `created_at` INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_questions` (`id` TEXT NOT NULL, `part` TEXT NOT NULL, `material_id` TEXT, `image_name` TEXT, `audio_script` TEXT NOT NULL, `audio_file_name` TEXT, `prompt` TEXT NOT NULL, `options` TEXT NOT NULL, `correct_answer` INTEGER NOT NULL, `prompt_translation` TEXT NOT NULL, `options_translation` TEXT NOT NULL, `script_translation` TEXT NOT NULL, `key_clue` TEXT NOT NULL, `option_explanations` TEXT NOT NULL, `difficulty` INTEGER NOT NULL DEFAULT 1, `tags` TEXT NOT NULL, `question_order` INTEGER NOT NULL DEFAULT 0, `version` INTEGER NOT NULL DEFAULT 1, `is_enabled` INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_test_results` (`id` TEXT NOT NULL, `part` TEXT NOT NULL, `mode` TEXT NOT NULL, `total_count` INTEGER NOT NULL, `correct_count` INTEGER NOT NULL, `timestamp_ms` INTEGER NOT NULL, `answers_json` TEXT NOT NULL, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_unlocked_questions` (`question_id` TEXT NOT NULL, `part` TEXT NOT NULL, `unlocked_at_ms` INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(`question_id`))")

                        // Seed legacy progress with 11 correct / 4 wrong
                        for (i in 1..11) {
                            db.execSQL("INSERT INTO `words` (`word`, `phonetic`, `translation`, `example`, `example_translation`, `level`, `difficulty`, `topic`, `subtopic`, `exam_tags`, `part_of_speech`) VALUES ('w_c_$i', '', '義', '', '', 'toeic_basic', 1, '', '', '', '')")
                            db.execSQL("INSERT INTO `word_progress` (`word`, `learned`, `correct_count`, `wrong_count`, `easiness_factor`, `interval_days`, `repetition_count`, `next_review_date`) VALUES ('w_c_$i', 1, 1, 0, 2.5, 6, 2, '2026-11-09')")
                        }
                        for (i in 1..4) {
                            db.execSQL("INSERT INTO `words` (`word`, `phonetic`, `translation`, `example`, `example_translation`, `level`, `difficulty`, `topic`, `subtopic`, `exam_tags`, `part_of_speech`) VALUES ('w_w_$i', '', '義', '', '', 'toeic_basic', 1, '', '', '', '')")
                            db.execSQL("INSERT INTO `word_progress` (`word`, `learned`, `correct_count`, `wrong_count`, `easiness_factor`, `interval_days`, `repetition_count`, `next_review_date`) VALUES ('w_w_$i', 1, 0, 1, 1.4, 1, 0, '2026-11-04')")
                        }
                    }

                    override fun onUpgrade(db: androidx.sqlite.db.SupportSQLiteDatabase, oldVersion: Int, newVersion: Int) {}
                })
                .build()
        )

        val realDb = openHelper.writableDatabase
        assertEquals(4, realDb.version)

        // Execute MIGRATION_4_5
        EnglishCoachDatabase.MIGRATION_4_5.migrate(realDb)
        realDb.version = 5

        // Verify quiz_sessions table exists and has legacy migration session
        val cursor = realDb.query("SELECT id, quiz_type, correct_count, wrong_count, total_count FROM quiz_sessions WHERE id = 'legacy_session_v4'")
        assertTrue("Legacy session must be present", cursor.moveToFirst())
        assertEquals("legacy_session_v4", cursor.getString(0))
        assertEquals("LEGACY_MIGRATION", cursor.getString(1))
        assertEquals(11, cursor.getInt(2))
        assertEquals(4, cursor.getInt(3))
        assertEquals(15, cursor.getInt(4))
        cursor.close()

        // Verify indices exist
        val indexCursor = realDb.query("SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'quiz_sessions'")
        val indexNames = mutableListOf<String>()
        while (indexCursor.moveToNext()) {
            indexNames.add(indexCursor.getString(0))
        }
        indexCursor.close()
        assertTrue("quiz_type index exists", indexNames.contains("index_quiz_sessions_quiz_type"))
        assertTrue("date index exists", indexNames.contains("index_quiz_sessions_date"))
        assertTrue("timestamp index exists", indexNames.contains("index_quiz_sessions_timestamp_ms"))

        realDb.close()
        dbFile.delete()
    }

    // 13. Legacy 73.3% + Daily Quiz in toeic_basic: Official accuracy is scoped strictly to Daily Quiz
    @Test
    fun test13_legacyPlusDailyQuizInBasic_officialAccuracyScopedToLevel() {
        // Step 1: Synthesize legacy session in database (11 correct / 4 wrong = 73.3%)
        for (i in 1..11) {
            val w = "legacy_word_c_$i"
            createMockWord(w, "toeic_advanced")
            database.wordProgressDao().insertOrUpdate(
                WordProgressEntity(word = w, learned = true, correctCount = 1, wrongCount = 0)
            )
        }
        for (i in 1..4) {
            val w = "legacy_word_w_$i"
            createMockWord(w, "toeic_advanced")
            database.wordProgressDao().insertOrUpdate(
                WordProgressEntity(word = w, learned = true, correctCount = 0, wrongCount = 1)
            )
        }
        val openHelper = database.openHelper.writableDatabase
        EnglishCoachDatabase.MIGRATION_4_5.migrate(openHelper)

        // Step 2: User completes Daily Quiz in toeic_basic: 9 correct, 1 wrong (90.0%)
        val dailyBasicAnswers = mutableListOf<QuizAnswer>()
        for (i in 1..9) {
            dailyBasicAnswers.add(QuizAnswer(i - 1, createMockWord("basic_daily_c_$i", "toeic_basic"), "correct", true))
        }
        dailyBasicAnswers.add(QuizAnswer(9, createMockWord("basic_daily_w_1", "toeic_basic"), "wrong", false))

        val commitSuccess = quizRepository.commitQuizSession(dailyBasicAnswers, targetLevel = ToeicTarget.BASIC)
        assertTrue(commitSuccess)

        // Step 3: Check Dashboard with target = ToeicTarget.BASIC
        learningPrefs.setUserLevel(ToeicTarget.BASIC.rawLevel)
        val vmBasic = createDashboardViewModel()
        val stateBasic = vmBasic.calculateDashboardState()

        assertEquals(10, stateBasic.totalAttempts)
        assertEquals(9, stateBasic.totalCorrect)
        assertEquals(1, stateBasic.totalWrong)
        assertEquals(90.0, stateBasic.accuracy ?: 0.0, 0.01)
        assertEquals("90.0%", stateBasic.accuracyDisplayText)
        assertEquals("正式測驗總體正確率", stateBasic.accuracySubTitle)

        // Legacy stats remain accessible independently
        assertTrue(stateBasic.hasLegacyStats)
        assertEquals("73.3%", stateBasic.legacyAccuracyDisplayText)
        assertEquals(15, stateBasic.legacyTotalAttempts)

        // Step 4: Switch target to ToeicTarget.ADVANCED (no official quiz has been taken in ADVANCED)
        learningPrefs.setUserLevel(ToeicTarget.ADVANCED.rawLevel)
        val vmAdvanced = createDashboardViewModel()
        val stateAdvanced = vmAdvanced.calculateDashboardState()

        assertEquals(0, stateAdvanced.totalAttempts)
        assertNull("Official accuracy for ADVANCED must be null because no official quiz was taken in ADVANCED", stateAdvanced.accuracy)
        assertEquals("--", stateAdvanced.accuracyDisplayText)
        assertEquals("尚無測驗紀錄", stateAdvanced.accuracySubTitle)
        // Legacy stats still accessible
        assertTrue(stateAdvanced.hasLegacyStats)
        assertEquals("73.3%", stateAdvanced.legacyAccuracyDisplayText)
    }

    // 14. Review Quiz with mixed levels: Properly split into per-level sessions with isolated accuracy
    @Test
    fun test14_reviewQuizMultiLevelSplit_isolatesAccuracyPerLevel() {
        val wordBasic1 = createMockWord("mix_basic_1", "toeic_basic")
        val wordBasic2 = createMockWord("mix_basic_2", "toeic_basic")
        val wordAdv1 = createMockWord("mix_adv_1", "toeic_advanced")
        val wordAdv2 = createMockWord("mix_adv_2", "toeic_advanced")

        val mixedAnswers = listOf(
            QuizAnswer(0, wordBasic1, "opt", true),
            QuizAnswer(1, wordBasic2, "opt", true),
            QuizAnswer(2, wordAdv1, "opt", true),
            QuizAnswer(3, wordAdv2, "opt", false)
        )

        val success = reviewRepository.commitReviewQuizSession(mixedAnswers, sessionId = "review_session_mixed_100")
        assertTrue(success)

        // Verify sub-sessions in Room database
        val basicSubSession = database.quizSessionDao().getSessionById("review_session_mixed_100_toeic_basic")
        assertNotNull(basicSubSession)
        assertEquals("toeic_basic", basicSubSession!!.levelId)
        assertEquals(2, basicSubSession.correctCount)
        assertEquals(0, basicSubSession.wrongCount)
        assertEquals(2, basicSubSession.totalCount)

        val advSubSession = database.quizSessionDao().getSessionById("review_session_mixed_100_toeic_advanced")
        assertNotNull(advSubSession)
        assertEquals("toeic_advanced", advSubSession!!.levelId)
        assertEquals(1, advSubSession.correctCount)
        assertEquals(1, advSubSession.wrongCount)
        assertEquals(2, advSubSession.totalCount)

        // Verify level-scoped summaries
        val basicSummary = database.quizSessionDao().getOfficialAccuracySummaryByLevel("toeic_basic")
        assertEquals(2, basicSummary.totalAttempts)
        assertEquals(2, basicSummary.totalCorrect)
        assertEquals(0, basicSummary.totalWrong)

        val advSummary = database.quizSessionDao().getOfficialAccuracySummaryByLevel("toeic_advanced")
        assertEquals(2, advSummary.totalAttempts)
        assertEquals(1, advSummary.totalCorrect)
        assertEquals(1, advSummary.totalWrong)

        val goldSummary = database.quizSessionDao().getOfficialAccuracySummaryByLevel("toeic_gold")
        assertEquals(0, goldSummary.totalAttempts)
    }

    // 15. Dashboard dynamically updates accuracy across TOEIC level switches
    @Test
    fun test15_dashboardDynamicLevelSwitching() {
        // Daily Quiz in BASIC: 10/10 correct = 100%
        val basicAnswers = (1..10).map {
            QuizAnswer(it - 1, createMockWord("switch_b_$it", "toeic_basic"), "opt", true)
        }
        quizRepository.commitQuizSession(basicAnswers, targetLevel = ToeicTarget.BASIC)

        // Daily Quiz in ADVANCED: 7 correct, 3 wrong = 70%
        val advAnswers = (1..7).map {
            QuizAnswer(it - 1, createMockWord("switch_a_c_$it", "toeic_advanced"), "opt", true)
        } + (1..3).map {
            QuizAnswer(7 + it - 1, createMockWord("switch_a_w_$it", "toeic_advanced"), "opt", false)
        }
        quizRepository.commitQuizSession(advAnswers, targetLevel = ToeicTarget.ADVANCED)

        val vm = createDashboardViewModel()

        // Target: BASIC -> 100.0%
        learningPrefs.setUserLevel(ToeicTarget.BASIC.rawLevel)
        var state = vm.calculateDashboardState()
        assertEquals(10, state.totalAttempts)
        assertEquals(10, state.totalCorrect)
        assertEquals("100.0%", state.accuracyDisplayText)
        assertEquals("正式測驗總體正確率", state.accuracySubTitle)

        // Target: ADVANCED -> 70.0%
        learningPrefs.setUserLevel(ToeicTarget.ADVANCED.rawLevel)
        state = vm.calculateDashboardState()
        assertEquals(10, state.totalAttempts)
        assertEquals(7, state.totalCorrect)
        assertEquals("70.0%", state.accuracyDisplayText)
        assertEquals("正式測驗總體正確率", state.accuracySubTitle)

        // Target: GOLD -> -- (no quizzes yet)
        learningPrefs.setUserLevel(ToeicTarget.GOLD.rawLevel)
        state = vm.calculateDashboardState()
        assertEquals(0, state.totalAttempts)
        assertEquals("--", state.accuracyDisplayText)
        assertEquals("尚無測驗紀錄", state.accuracySubTitle)
    }

    // 16. Repeated multi-level Review Quiz commit preserves idempotency
    @Test
    fun test16_reviewQuizMultiLevelIdempotency() {
        val word1 = createMockWord("multi_idem_1", "toeic_basic")
        val word2 = createMockWord("multi_idem_2", "toeic_advanced")
        val answers = listOf(
            QuizAnswer(0, word1, "opt", true),
            QuizAnswer(1, word2, "opt", false)
        )
        val fixedSessionId = "multi_review_idem_fixed_456"

        val firstCommit = reviewRepository.commitReviewQuizSession(answers, sessionId = fixedSessionId)
        assertTrue(firstCommit)
        val sessionCountAfterFirst = database.quizSessionDao().countSessions()
        assertEquals(2, sessionCountAfterFirst)

        val secondCommit = reviewRepository.commitReviewQuizSession(answers, sessionId = fixedSessionId)
        assertTrue(secondCommit)
        assertEquals("Sub-sessions count must not duplicate on repeated commit", 2, database.quizSessionDao().countSessions())
    }

    // 17. Real SQLite file migration v5 -> v6 compatibility
    @Test
    fun test17_realFileSqliteMigration_v5ToV6() {
        val dbFile = context.getDatabasePath("test_migration_v5_v6_real.db")
        dbFile.parentFile?.mkdirs()
        if (dbFile.exists()) dbFile.delete()

        val openHelper = androidx.sqlite.db.framework.FrameworkSQLiteOpenHelperFactory().create(
            androidx.sqlite.db.SupportSQLiteOpenHelper.Configuration.builder(context)
                .name(dbFile.name)
                .callback(object : androidx.sqlite.db.SupportSQLiteOpenHelper.Callback(5) {
                    override fun onCreate(db: androidx.sqlite.db.SupportSQLiteDatabase) {
                        // Create v5 schema
                        db.execSQL("CREATE TABLE IF NOT EXISTS `words` (`word` TEXT NOT NULL, `phonetic` TEXT NOT NULL, `translation` TEXT NOT NULL, `example` TEXT NOT NULL, `example_translation` TEXT NOT NULL, `level` TEXT NOT NULL, `difficulty` INTEGER NOT NULL, `topic` TEXT NOT NULL, `subtopic` TEXT NOT NULL, `exam_tags` TEXT NOT NULL, `part_of_speech` TEXT NOT NULL, PRIMARY KEY(`word`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `word_progress` (`word` TEXT NOT NULL, `learned` INTEGER NOT NULL DEFAULT 0, `learned_date` TEXT, `correct_count` INTEGER NOT NULL DEFAULT 0, `wrong_count` INTEGER NOT NULL DEFAULT 0, `easiness_factor` REAL NOT NULL DEFAULT 2.5, `interval_days` INTEGER NOT NULL DEFAULT 0, `repetition_count` INTEGER NOT NULL DEFAULT 0, `next_review_date` TEXT, PRIMARY KEY(`word`), FOREIGN KEY(`word`) REFERENCES `words`(`word`) ON UPDATE NO ACTION ON DELETE CASCADE)")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_audio_materials` (`id` TEXT NOT NULL, `part` TEXT NOT NULL, `title` TEXT NOT NULL, `context_description` TEXT, `audio_script` TEXT NOT NULL, `script_translation` TEXT NOT NULL, `audio_file_name` TEXT, `audio_duration_ms` INTEGER NOT NULL DEFAULT 0, `created_at` INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_questions` (`id` TEXT NOT NULL, `part` TEXT NOT NULL, `material_id` TEXT, `image_name` TEXT, `audio_script` TEXT NOT NULL, `audio_file_name` TEXT, `prompt` TEXT NOT NULL, `options` TEXT NOT NULL, `correct_answer` INTEGER NOT NULL, `prompt_translation` TEXT NOT NULL, `options_translation` TEXT NOT NULL, `script_translation` TEXT NOT NULL, `key_clue` TEXT NOT NULL, `option_explanations` TEXT NOT NULL, `difficulty` INTEGER NOT NULL DEFAULT 1, `tags` TEXT NOT NULL, `question_order` INTEGER NOT NULL DEFAULT 0, `version` INTEGER NOT NULL DEFAULT 1, `is_enabled` INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_test_results` (`id` TEXT NOT NULL, `part` TEXT NOT NULL, `mode` TEXT NOT NULL, `total_count` INTEGER NOT NULL, `correct_count` INTEGER NOT NULL, `timestamp_ms` INTEGER NOT NULL, `answers_json` TEXT NOT NULL, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `toeic_unlocked_questions` (`question_id` TEXT NOT NULL, `part` TEXT NOT NULL, `unlocked_at_ms` INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(`question_id`))")
                        db.execSQL("CREATE TABLE IF NOT EXISTS `quiz_sessions` (`id` TEXT NOT NULL, `quiz_type` TEXT NOT NULL, `timestamp_ms` INTEGER NOT NULL, `date` TEXT NOT NULL, `correct_count` INTEGER NOT NULL, `wrong_count` INTEGER NOT NULL, `total_count` INTEGER NOT NULL, PRIMARY KEY(`id`))")
                        db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_quiz_type` ON `quiz_sessions` (`quiz_type`)")
                        db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_date` ON `quiz_sessions` (`date`)")
                        db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_timestamp_ms` ON `quiz_sessions` (`timestamp_ms`)")

                        // Seed legacy session v4
                        db.execSQL("INSERT INTO `quiz_sessions` (`id`, `quiz_type`, `timestamp_ms`, `date`, `correct_count`, `wrong_count`, `total_count`) VALUES ('legacy_session_v4', 'LEGACY_MIGRATION', 0, 'legacy', 11, 4, 15)")
                    }

                    override fun onUpgrade(db: androidx.sqlite.db.SupportSQLiteDatabase, oldVersion: Int, newVersion: Int) {}
                })
                .build()
        )

        val realDb = openHelper.writableDatabase
        assertEquals(5, realDb.version)

        // Execute MIGRATION_5_6
        EnglishCoachDatabase.MIGRATION_5_6.migrate(realDb)
        realDb.version = 6

        // 1. Verify level_id column exists
        val tableInfo = realDb.query("PRAGMA table_info(quiz_sessions)")
        val columnNames = mutableListOf<String>()
        while (tableInfo.moveToNext()) {
            columnNames.add(tableInfo.getString(1))
        }
        tableInfo.close()
        assertTrue("level_id column must exist after v5 -> v6 migration", columnNames.contains("level_id"))

        // 2. Verify legacy session has level_id = NULL
        val cursor = realDb.query("SELECT id, quiz_type, correct_count, wrong_count, total_count, level_id FROM quiz_sessions WHERE id = 'legacy_session_v4'")
        assertTrue(cursor.moveToFirst())
        assertEquals("legacy_session_v4", cursor.getString(0))
        assertEquals("LEGACY_MIGRATION", cursor.getString(1))
        assertEquals(11, cursor.getInt(2))
        assertEquals(4, cursor.getInt(3))
        assertEquals(15, cursor.getInt(4))
        assertTrue("level_id for legacy record must be null", cursor.isNull(5))
        cursor.close()

        // 3. Verify new indices exist
        val indexCursor = realDb.query("SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'quiz_sessions'")
        val indexNames = mutableListOf<String>()
        while (indexCursor.moveToNext()) {
            indexNames.add(indexCursor.getString(0))
        }
        indexCursor.close()
        assertTrue("index_quiz_sessions_level_id exists", indexNames.contains("index_quiz_sessions_level_id"))
        assertTrue("index_quiz_sessions_level_id_quiz_type exists", indexNames.contains("index_quiz_sessions_level_id_quiz_type"))

        realDb.close()
        dbFile.delete()
    }
}
