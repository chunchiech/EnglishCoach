package com.andy.englishcoach

import android.content.Context
import android.speech.tts.TextToSpeech
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.audio.DefaultToeicAudioPlayer
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import com.andy.englishcoach.translation.DailyContextTranslationPreferences
import com.andy.englishcoach.translation.DailyContextWordSelector
import com.andy.englishcoach.ui.learning.DailyContextTranslationViewModel
import com.andy.englishcoach.ui.toeic.ToeicPracticeViewModel
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.runBlocking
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
import org.robolectric.shadows.ShadowLooper
import java.time.LocalDate
import java.util.Locale
import kotlin.random.Random

@RunWith(RobolectricTestRunner::class)
class M20ListeningTtsAndDailyContextTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
    }

    @After
    fun tearDown() {
        db.close()
    }

    @Test
    fun toeicPracticeViewModel_authorizesTtsOnPlaybackForFreeAndPro_andRevokesOnExit() {
        val trackingTts = object : TtsManager(context) {
            val spokenTexts = mutableListOf<String>()
            override fun speakAutoToeic(
                text: String,
                locale: Locale,
                onStart: (() -> Unit)?,
                onDone: (() -> Unit)?,
                onError: ((String?) -> Unit)?,
                onStop: (() -> Unit)?
            ): String? {
                val id = super.speakAutoToeic(text, locale, onStart, onDone, onError, onStop)
                if (id != null) {
                    spokenTexts.add(text)
                }
                return id
            }
        }
        val billing = FakeBillingRepository(PremiumEntitlement.Free)
        val usageManager = ToeicUsageManager.create(
            context = context,
            database = db,
            entitlementProvider = billing
        )
        val audioPlayer = DefaultToeicAudioPlayer(context, trackingTts)
        val repo = ToeicListeningRepository(context, db)
        val vm = ToeicPracticeViewModel(
            repository = repo,
            usageManager = usageManager,
            entitlementProvider = billing,
            audioPlayer = audioPlayer
        )

        // Initially unauthorized before entering ToeicPracticeScreen
        assertNull(trackingTts.speakAutoToeic("Should be blocked"))

        // Entering screen / user tap authorizes TOEIC TTS for Free account
        vm.authorizeToeic()
        assertNotNull(trackingTts.speakAutoToeic("Part 1 question"))
        assertEquals(listOf("Part 1 question"), trackingTts.spokenTexts)

        // Leaving screen revokes authorization
        vm.revokeToeic()
        assertNull(trackingTts.speakAutoToeic("Blocked after exit"))

        // PRO account also works when authorized
        val proBilling = FakeBillingRepository(PremiumEntitlement.Premium(PremiumProduct.LIFETIME))
        val proVm = ToeicPracticeViewModel(
            repository = repo,
            usageManager = ToeicUsageManager.create(context = context, database = db, entitlementProvider = proBilling),
            entitlementProvider = proBilling,
            audioPlayer = audioPlayer
        )
        proVm.authorizeToeic()
        assertNotNull(trackingTts.speakAutoToeic("PRO Part 2 question"))
        proVm.revokeToeic()
        trackingTts.shutdown()
    }

    @Test
    fun ttsManager_pendingSpeechRapidCalls_doNotLeakAndHandleInitError() {
        val tts = TtsManager(context)
        val id1 = tts.speakManuallyWithCallbacks("First sentence")
        val id2 = tts.speakManuallyWithCallbacks("Second sentence")
        assertNotNull(id1)
        assertNotNull(id2)
        assertEquals("Second sentence", tts.lastSpokenText)

        tts.onInit(TextToSpeech.ERROR)
        assertTrue(tts.isUnavailable)
        tts.shutdown()
    }

    @Test
    fun dailyContextPreferences_reusesSameWordWithinAsiaTaipeiDay_andRerollsNextDay() {
        val prefs = context.getSharedPreferences("test_daily_context_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().apply()

        var currentTaipeiDate = LocalDate.of(2026, 12, 9)
        val manager = DailyContextTranslationPreferences(
            prefs = prefs,
            taipeiDateProvider = { currentTaipeiDate }
        )

        val candidates = listOf(
            Word("negotiate", "/nɪˈɡoʊ.ʃi.eɪt/", "協商", "We need to negotiate a better deal.", "我們需要協商更好的條件。", "toeic_basic", 1, "Business", "Deals", "TOEIC", "v."),
            Word("budget", "/ˈbʌdʒ.ɪt/", "預算", "The department approved the annual budget.", "部門核准了年度預算。", "toeic_basic", 1, "Finance", "Budget", "TOEIC", "n."),
            Word("schedule", "/ˈskedʒ.uːl/", "時程", "Please check the project schedule today.", "請今天確認專案時程。", "toeic_basic", 1, "Office", "Planning", "TOEIC", "n.")
        )

        val firstPick = manager.selectOrReuseDailyWord(candidates, Random(42))
        assertNotNull(firstPick)

        // Re-entering on same Asia/Taipei date returns exact same word
        val secondPick = manager.selectOrReuseDailyWord(candidates, Random(99))
        assertEquals(firstPick?.word, secondPick?.word)
        assertEquals(firstPick?.example, secondPick?.example)
        assertEquals("2026-12-09", manager.getSavedDateKey())

        // Crossing midnight in Asia/Taipei triggers a fresh date key
        currentTaipeiDate = LocalDate.of(2026, 12, 10)
        val nextDayPick = manager.selectOrReuseDailyWord(candidates, Random(7))
        assertNotNull(nextDayPick)
        assertEquals("2026-12-10", manager.getSavedDateKey())
    }

    @Test
    fun dailyContextWordSelector_filtersInvalidBlankOrMismatchedExamples() {
        val invalidBlank = Word("", "", "", "", "", "toeic_basic", 1, "", "", "", "")
        val invalidNoContainment = Word("agenda", "/əˈdʒen.də/", "議程", "Let us start the meeting.", "我們開始開會吧。", "toeic_basic", 1, "Office", "Meeting", "TOEIC", "n.")
        val valid = Word("confirm", "/kənˈfɜːrm/", "確認", "Please confirm your flight reservation.", "請確認您的航班預訂。", "toeic_basic", 1, "Travel", "Booking", "TOEIC", "v.")

        val filtered = DailyContextWordSelector.validCandidates(listOf(invalidBlank, invalidNoContainment, valid))
        assertEquals(1, filtered.size)
        assertEquals("confirm", filtered.first().word)
        assertTrue(filtered.first().example.contains("confirm", ignoreCase = true))
    }

    @Test
    fun dailyContextViewModel_readsSm2ProgressWithoutMutatingDatabase() = runBlocking {
        val prefs = context.getSharedPreferences("test_daily_context_vm_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().apply()
        val manager = DailyContextTranslationPreferences(prefs) { LocalDate.of(2026, 12, 9) }

        val entity = VocabularyEntity(
            word = "deadline",
            phonetic = "/ˈded.laɪn/",
            translation = "截止日期",
            example = "We must meet the project deadline.",
            exampleTranslation = "我們必須趕上專案截止日期。",
            level = "toeic_basic",
            difficulty = 1,
            topic = "Business",
            subtopic = "Time",
            examTags = "TOEIC",
            partOfSpeech = "n."
        )
        db.vocabularyDao().insertAll(listOf(entity))

        val initialProgress = WordProgressEntity(
            word = "deadline",
            learned = true,
            easinessFactor = 2.65,
            intervalDays = 6,
            repetitionCount = 3,
            nextReviewDate = "2026-12-12"
        )
        db.wordProgressDao().insertOrUpdate(initialProgress)

        val vm = DailyContextTranslationViewModel(
            vocabularyDao = db.vocabularyDao(),
            wordProgressDao = db.wordProgressDao(),
            preferences = manager
        )
        vm.loadDailyWord()
        // Allow IO + Main coroutines to finish
        for (i in 0 until 40) {
            ShadowLooper.idleMainLooper()
            if (vm.dailyWord.value != null && !vm.isLoading.value) break
            Thread.sleep(25)
        }
        ShadowLooper.idleMainLooper()

        val afterProgress = db.wordProgressDao().getProgress("deadline")
        assertEquals("Contextual translation must never mutate SM-2 DB", initialProgress, afterProgress)
        assertEquals("deadline", vm.dailyWord.value?.word)
        assertEquals(2.65, vm.uiState.value.sm2EasinessFactor, 0.001)
        assertEquals(6, vm.uiState.value.sm2IntervalDays)
        assertEquals(3, vm.uiState.value.sm2RepetitionCount)
        assertEquals("2026-12-12", vm.uiState.value.sm2NextReviewDate)
        assertTrue(vm.uiState.value.hasSm2Record)
        assertNull(vm.uiState.value.translationError)
    }
}
