package com.andy.englishcoach

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.christmas.ChristmasThemeManager
import com.andy.englishcoach.data.preference.SavedWordItem
import com.andy.englishcoach.data.preference.SavedWordsStore
import com.andy.englishcoach.phototranslation.PhotoTranslationUsageManager
import com.andy.englishcoach.toeic.usage.ToeicListeningWrongStore
import com.andy.englishcoach.translation.usage.TranslationPrivacyManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class M10ParityMigrationTest {

    private lateinit var context: Context

    @Before
    fun setup() {
        context = ApplicationProvider.getApplicationContext()
    }

    @Test
    fun christmasThemeManager_activatesOnlyInDecemberUnlessOverridden() {
        val prefs = context.getSharedPreferences("test_xmas", Context.MODE_PRIVATE).apply { edit().clear().commit() }
        val taipei = ZoneId.of("Asia/Taipei")

        val nov30 = ChristmasThemeManager(prefs, Clock.fixed(Instant.parse("2026-11-30T10:00:00Z"), taipei))
        assertFalse(nov30.isChristmasSeason)

        val dec01 = ChristmasThemeManager(prefs, Clock.fixed(Instant.parse("2026-12-01T10:00:00Z"), taipei))
        assertTrue(dec01.isChristmasSeason)

        val dec31 = ChristmasThemeManager(prefs, Clock.fixed(Instant.parse("2026-12-31T10:00:00Z"), taipei))
        assertTrue(dec31.isChristmasSeason)

        val jan01 = ChristmasThemeManager(prefs, Clock.fixed(Instant.parse("2027-01-01T10:00:00Z"), taipei))
        assertFalse(jan01.isChristmasSeason)

        jan01.setManualOverride(true)
        assertTrue(jan01.isChristmasSeason)

        jan01.unlockReadingViaShare()
        assertTrue(jan01.isReadingUnlockedPermanently())
    }

    @Test
    fun savedWordsStore_persistsAndAppliesSm2() {
        val prefs = context.getSharedPreferences("test_saved_words", Context.MODE_PRIVATE).apply { edit().clear().commit() }
        val taipei = ZoneId.of("Asia/Taipei")
        val store = SavedWordsStore(prefs, Clock.fixed(Instant.parse("2026-12-08T04:00:00Z"), taipei))

        store.saveWord(SavedWordItem(word = "agenda", translation = "議程", isToeicWord = true))
        assertTrue(store.containsWord("agenda"))
        assertEquals(1, store.getDueWords().size)

        store.recordReviewResult("agenda", isCorrect = true)
        val updated = store.getAllWords().first()
        assertEquals(1, updated.correctCount)
        assertEquals(1, updated.intervalDays)
        assertEquals("2026-12-09", updated.nextReviewDate)

        store.deleteWord("agenda")
        assertFalse(store.containsWord("agenda"))
    }

    @Test
    fun photoTranslationUsageManager_tracksFreeAndRewardedQuota() {
        val prefs = context.getSharedPreferences("test_photo_usage", Context.MODE_PRIVATE).apply { edit().clear().commit() }
        val billing = FakeBillingRepository()
        val taipei = ZoneId.of("Asia/Taipei")
        val manager = PhotoTranslationUsageManager(
            prefs = prefs,
            entitlementProvider = billing,
            clock = Clock.fixed(Instant.parse("2026-12-08T04:00:00Z"), taipei)
        )

        assertEquals(10, manager.remainingTranslations)
        repeat(10) { manager.recordUsage() }
        assertEquals(0, manager.remainingTranslations)
        assertFalse(manager.canTranslate())

        assertTrue(manager.grantRewardedAdBonus("sess_1"))
        assertFalse(manager.grantRewardedAdBonus("sess_1")) // deduplicated
        assertEquals(10, manager.remainingTranslations)
        assertTrue(manager.canTranslate())

        billing.setEntitlementForTesting(
            com.andy.englishcoach.billing.PremiumEntitlement.Premium(PremiumProduct.MONTHLY)
        )
        assertTrue(manager.isPremium)
        assertTrue(manager.canTranslate())
    }

    @Test
    fun toeicListeningWrongStore_tracksAndRemovesOnCorrect() {
        val prefs = context.getSharedPreferences("test_listening_wrong", Context.MODE_PRIVATE).apply { edit().clear().commit() }
        val store = ToeicListeningWrongStore(prefs)

        store.recordAnswer("p1_01", isCorrect = false)
        store.recordAnswer("p1_01", isCorrect = false) // no duplicate
        store.recordAnswer("p2_05", isCorrect = false)
        assertEquals(2, store.getWrongCount())

        store.recordAnswer("p1_01", isCorrect = true)
        assertEquals(listOf("p2_05"), store.getWrongQuestionIds())
    }

    @Test
    fun translationPrivacyManager_grantsAndRevokes() {
        val prefs = context.getSharedPreferences("test_privacy", Context.MODE_PRIVATE).apply { edit().clear().commit() }
        val mgr = TranslationPrivacyManager(prefs)
        assertFalse(mgr.isConsentGranted)
        mgr.grantConsent()
        assertTrue(mgr.isConsentGranted)
        mgr.revokeConsent()
        assertFalse(mgr.isConsentGranted)
    }
}
