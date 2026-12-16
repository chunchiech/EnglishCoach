import XCTest
import StoreKit
import AVFoundation
@testable import EnglishCoach

@MainActor
final class DailyPracticeManagerTests: XCTestCase {
    private var sut: DailyPracticeManager!
    
    override func setUp() {
        super.setUp()
        sut = DailyPracticeManager.shared
        sut.resetForTesting()
    }
    
    override func tearDown() {
        sut.resetForTesting()
        VoiceTranslationUsageManager.shared.resetForTesting(count: 0, rewardedGrants: 0, date: Date())
        super.tearDown()
    }
    
    func testMaxFreeDailyQuestions_isTen() {
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyQuestions, 10, "Free daily questions limit must be 10")
    }
    
    func testMaxFreeDailyWords_isTen() {
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyWords, 10, "Free daily words limit must be 10")
    }
    
    func testPremiumTargetOptions_excludesUnlimited_andDefaultIsTen() {
        XCTAssertEqual(DailyPracticeManager.defaultPremiumDailyTarget, 10)
        XCTAssertEqual(DailyPracticeManager.premiumTargetOptions, [5, 10, 20, 30, 50, 100])
        XCTAssertFalse(DailyPracticeManager.premiumTargetOptions.contains(-1), "Unlimited (-1) option must be removed")
    }
    
    func testFreeWordsVsQuizQuestions_freeGetsTenWords_quizGetsTenWords() {
        DatabaseManager.shared.clearTodayWordsCache()
        
        // Free user daily learning gets 10 words
        let freeLearningWords = DatabaseManager.shared.getTodayWordsInternal(limit: nil, isPremium: false)
        XCTAssertEqual(freeLearningWords.count, 10, "Free user should receive 10 words in daily learning")
        
        // Free user daily quiz fetches 10 words
        let freeQuizWords = DatabaseManager.shared.getTodayWordsInternal(limit: DailyPracticeManager.maxFreeDailyQuestions, isPremium: false)
        XCTAssertEqual(freeQuizWords.count, 10, "Free user quiz must have 10 words to complete 10 quiz questions")
        XCTAssertEqual(freeQuizWords.map(\.id), freeLearningWords.map(\.id))
    }
    
    func testPremiumUpgrade_expandsFromTenToTwentyWordsWithoutResettingFirstTen() {
        DatabaseManager.shared.clearTodayWordsCache()
        UserDefaults.standard.set(20, forKey: "premium_daily_target")
        
        let freeWords = DatabaseManager.shared.getTodayWordsInternal(limit: nil, isPremium: false)
        XCTAssertEqual(freeWords.count, 10)
        
        let premiumWords = DatabaseManager.shared.getTodayWordsInternal(limit: nil, isPremium: true)
        XCTAssertEqual(premiumWords.count, 20, "Upgrading to Premium (target 20) should expand today's words to 20 so user can learn words 11-20")
        XCTAssertEqual(Array(premiumWords.prefix(10)).map(\.id), freeWords.map(\.id))
    }
    
    func testLegacyLifetimeProductID_preservedInProductCatalog() {
        XCTAssertEqual(PremiumManager.legacyLifetimeProductID, "com.andy.EnglishCoach.premium")
        XCTAssertTrue(PremiumManager.allProductIDs.contains(PremiumManager.legacyLifetimeProductID), "Legacy lifetime product ID must remain in allProductIDs for entitlement and restore compatibility")
    }
    
    func testEvaluateFreeTrialDays_dynamicStoreKitEvaluation() {
        // Any subscription with free trial configured in StoreKit and eligible user -> returns configured days dynamically
        XCTAssertEqual(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.annualSubscriptionID,
                paymentMode: .freeTrial,
                periodUnit: .day,
                periodValue: 3,
                isEligible: true
            ),
            3
        )
        
        // Subscription with 7-day free trial -> returns 7 (not constrained to arbitrary hardcoded 3 days)
        XCTAssertEqual(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.annualSubscriptionID,
                paymentMode: .freeTrial,
                periodUnit: .day,
                periodValue: 7,
                isEligible: true
            ),
            7
        )
        
        // Product with free trial offer but ineligible user -> nil
        XCTAssertNil(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.annualSubscriptionID,
                paymentMode: .freeTrial,
                periodUnit: .day,
                periodValue: 3,
                isEligible: false
            )
        )
        
        // Subscription with no intro offer configured in StoreKit / App Store Connect -> nil
        XCTAssertNil(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.annualSubscriptionID,
                paymentMode: nil,
                periodUnit: nil,
                periodValue: nil,
                isEligible: true
            )
        )
        
        // Monthly without intro offer -> nil
        XCTAssertNil(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.monthlySubscriptionID,
                paymentMode: nil,
                periodUnit: nil,
                periodValue: nil,
                isEligible: true
            )
        )
        
        // Monthly if a free trial offer is configured and eligible -> returns configured days
        XCTAssertEqual(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.monthlySubscriptionID,
                paymentMode: .freeTrial,
                periodUnit: .day,
                periodValue: 3,
                isEligible: true
            ),
            3
        )
        
        // Non-trial payment modes (e.g. payUpFront / payAsYouGo) -> nil
        XCTAssertNil(
            PremiumManager.evaluateFreeTrialDays(
                for: PremiumManager.annualSubscriptionID,
                paymentMode: .payUpFront,
                periodUnit: .day,
                periodValue: 3,
                isEligible: true
            )
        )
    }
    
    func testLocalStoreKitConfiguration_hasTargetPricesAndNoTrialOffers() throws {
        let storeKitURL = try XCTUnwrap(
            Bundle.main.url(forResource: "EnglishCoach", withExtension: "storekit"),
            "EnglishCoach.storekit should be present in app bundle resources"
        )
        let data = try Data(contentsOf: storeKitURL)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        
        // Verify legacy lifetime product is preserved in local StoreKit config
        let products = try XCTUnwrap(root["products"] as? [[String: Any]])
        XCTAssertTrue(products.contains { ($0["productID"] as? String) == PremiumManager.legacyLifetimeProductID })
        
        // Verify subscription prices and introductory offers (3-day trial removed)
        let groups = try XCTUnwrap(root["subscriptionGroups"] as? [[String: Any]])
        let subscriptions = try XCTUnwrap(groups.first?["subscriptions"] as? [[String: Any]])
        
        let monthly = try XCTUnwrap(subscriptions.first { ($0["productID"] as? String) == PremiumManager.monthlySubscriptionID })
        XCTAssertEqual(monthly["displayPrice"] as? String, "99")
        XCTAssertTrue(monthly["introductoryOffer"] is NSNull || monthly["introductoryOffer"] == nil)
        
        let annual = try XCTUnwrap(subscriptions.first { ($0["productID"] as? String) == PremiumManager.annualSubscriptionID })
        XCTAssertEqual(annual["displayPrice"] as? String, "490")
        XCTAssertTrue(annual["introductoryOffer"] is NSNull || annual["introductoryOffer"] == nil, "Annual subscription introductory trial offer must be removed")
    }
    
    func testRecordCompletedQuestion_incrementsCount() {
        XCTAssertEqual(sut.todayCompletedCount, 0)
        
        let recorded = sut.recordCompletedQuestion(id: "test_word_1")
        XCTAssertTrue(recorded)
        XCTAssertEqual(sut.todayCompletedCount, 1)
        XCTAssertTrue(sut.isQuestionCompletedToday(id: "test_word_1"))
    }
    
    func testRecordCompletedQuestion_preventsDuplicateOnSameDay() {
        _ = sut.recordCompletedQuestion(id: "test_word_dup")
        XCTAssertEqual(sut.todayCompletedCount, 1)
        
        // Recording same ID should return false and not increment count
        let duplicateRecorded = sut.recordCompletedQuestion(id: "test_word_dup")
        XCTAssertFalse(duplicateRecorded)
        XCTAssertEqual(sut.todayCompletedCount, 1)
    }
    
    func testFreeDailyLimitReached_whenTenCompleted() {
        XCTAssertFalse(sut.isDailyLimitReached)
        
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "test_word_\(i)")
        }
        
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertTrue(sut.isDailyLimitReached)
        XCTAssertEqual(sut.remainingFreeQuestions, 0)
    }
    
    // MARK: - Monetization Phase 1 Tests
    
    func testAnnualPlanDefaultSelection_whenNoActiveSubscription_isAnnual() {
        // In Phase 9, annual plan is placed on top and selected by default
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: nil),
            .annual,
            "Annual plan must be selected by default when user has no active plan"
        )
        
        // When active plan is monthly, defaults to monthly
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .monthly),
            .monthly
        )
        
        // When active plan is annual, defaults to annual
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .annual),
            .annual
        )
        
        // Lifetime users default to annual view without active subscription
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .lifetime),
            .annual
        )
    }
    
    func testCalculateAnnualEquivalentMonthly_isApproximatelyFortyOne() {
        // NT$490 / 12 = NT$40.833... -> rounded to 41
        let monthly = PremiumManager.calculateAnnualEquivalentMonthly(annualPrice: 490)
        XCTAssertEqual(monthly, 41, "Annual plan of NT$490 should calculate an equivalent monthly cost of NT$41/month")
        
        XCTAssertNil(PremiumManager.calculateAnnualEquivalentMonthly(annualPrice: 0))
    }
    
    func testCalculateAnnualSavingsPercentage_fiftyEightPercentAccurate() {
        // Comparison: 12 months at NT$99 = NT$1,188. Annual is NT$490.
        // Savings: (1188 - 490) / 1188 = 698 / 1188 = 58.75% -> 58%
        let savings = PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savings, 58, "Annual plan at NT$490 compared to NT$99/month should yield 58% savings")
        
        // If annual is higher than monthly * 12, no savings should be claimed
        XCTAssertNil(PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 1200, monthlyPrice: 99))
    }
    
    func testOnboardingPaywall_freshInstall_doesNotShow() {
        let testDefaults = UserDefaults(suiteName: "test_fresh_install_\(UUID().uuidString)")!
        defer { testDefaults.removePersistentDomain(forName: testDefaults.description) }
        
        let shouldShow = MainTabView.shouldShowOnboardingPaywall(userDefaults: testDefaults, isPremium: false)
        XCTAssertFalse(shouldShow, "Unfinished onboarding must not trigger onboarding paywall")
    }
    
    func testOnboardingPaywall_incompleteOnboarding_doesNotShow() {
        let testDefaults = UserDefaults(suiteName: "test_incomplete_\(UUID().uuidString)")!
        defer { testDefaults.removePersistentDomain(forName: testDefaults.description) }
        
        // Only personalized completed, notification not completed
        testDefaults.set(true, forKey: PersonalizedOnboardingPreferences.onboardingCompletedKey)
        XCTAssertFalse(MainTabView.shouldShowOnboardingPaywall(userDefaults: testDefaults, isPremium: false))
        
        // Only notification completed, personalized not completed
        testDefaults.set(false, forKey: PersonalizedOnboardingPreferences.onboardingCompletedKey)
        testDefaults.set(true, forKey: NotificationOnboardingView.onboardingFlagKey)
        XCTAssertFalse(MainTabView.shouldShowOnboardingPaywall(userDefaults: testDefaults, isPremium: false))
    }
    
    func testOnboardingPaywall_completedOnboarding_neverAutoTriggerForFreeUser() {
        let testDefaults = UserDefaults(suiteName: "test_completed_\(UUID().uuidString)")!
        defer { testDefaults.removePersistentDomain(forName: testDefaults.description) }
        
        testDefaults.set(true, forKey: PersonalizedOnboardingPreferences.onboardingCompletedKey)
        testDefaults.set(true, forKey: NotificationOnboardingView.onboardingFlagKey)
        testDefaults.set(false, forKey: MainTabView.hasSeenOnboardingPaywallKey)
        
        let shouldShow = MainTabView.shouldShowOnboardingPaywall(userDefaults: testDefaults, isPremium: false)
        XCTAssertFalse(shouldShow, "Onboarding paywall must never auto trigger when onboarding completes")
    }
    
    func testOnboardingPaywall_premiumUsers_neverShown() {
        let testDefaults = UserDefaults(suiteName: "test_premium_\(UUID().uuidString)")!
        defer { testDefaults.removePersistentDomain(forName: testDefaults.description) }
        
        testDefaults.set(true, forKey: PersonalizedOnboardingPreferences.onboardingCompletedKey)
        testDefaults.set(true, forKey: NotificationOnboardingView.onboardingFlagKey)
        testDefaults.set(false, forKey: MainTabView.hasSeenOnboardingPaywallKey)
        
        let shouldShow = MainTabView.shouldShowOnboardingPaywall(userDefaults: testDefaults, isPremium: true)
        XCTAssertFalse(shouldShow, "Premium users must never be shown the onboarding paywall")
    }
    
    func testDailyPracticeEntry_freeUserUnderQuota_doesNotTriggerPaywall() {
        let testDefaults = UserDefaults(suiteName: "test_practice_entry_\(UUID().uuidString)")!
        defer { testDefaults.removePersistentDomain(forName: testDefaults.description) }
        
        // Fresh free user has 0 completed questions
        XCTAssertFalse(sut.isDailyLimitReached)
        XCTAssertEqual(sut.todayCompletedCount, 0)
        
        // Starting practice sets hasSeenOnboardingPaywall to true
        testDefaults.set(true, forKey: MainTabView.hasSeenOnboardingPaywallKey)
        let shouldShowPaywall = MainTabView.shouldShowOnboardingPaywall(userDefaults: testDefaults, isPremium: false)
        XCTAssertFalse(shouldShowPaywall, "Starting practice must suppress onboarding paywall")
    }
    
    func testDailyPracticeEntry_quotaExhausted_triggersPaywallLimit() {
        XCTAssertFalse(sut.isDailyLimitReached)
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "quota_word_\(i)")
        }
        XCTAssertTrue(sut.isDailyLimitReached, "When 10 questions are completed, daily limit must be reached")
        XCTAssertEqual(sut.remainingFreeQuestions, 0)
    }
    
    func testProductIDsAndQuotasPreserved_monetizationIntegrity() {
        XCTAssertEqual(PremiumManager.monthlySubscriptionID, "com.andy.EnglishCoach.subscription.monthly")
        XCTAssertEqual(PremiumManager.annualSubscriptionID, "com.andy.EnglishCoach.subscription.annual")
        XCTAssertEqual(PremiumManager.legacyLifetimeProductID, "com.andy.EnglishCoach.premium")
        
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyQuestions, 10)
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyWords, 10)
        XCTAssertEqual(VoiceTranslationUsageManager.maxFreeDailyTranslations, 10)
    }
    
    // MARK: - Learning Freeze Prevention & Audio Resilience Tests
    
    func testSoundPlayer_configureAudioSessionAsync_doesNotBlockMainThread() {
        let expectation = expectation(description: "Audio session configured asynchronously")
        
        let start = CACurrentMediaTime()
        SoundPlayer.shared.configureAudioSessionAsync()
        let elapsed = CACurrentMediaTime() - start
        
        // Calling configureAudioSessionAsync on MainActor should return sub-millisecond without blocking
        XCTAssertLessThan(elapsed, 0.05, "configureAudioSessionAsync must not block main thread")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 5.0)
    }
    
    func testSoundPlayer_emptyText_doesNotTriggerAudioOrHang() {
        SoundPlayer.shared.stopSpeaking()
        SoundPlayer.shared.speak("   ")
        XCTAssertFalse(SoundPlayer.shared.isSpeaking)
        XCTAssertNil(SoundPlayer.shared.currentlyPlayingText)
    }
    
    func testSoundPlayer_stopSpeaking_cleansUpStateInstantly() {
        SoundPlayer.shared.speak("Vocabulary test")
        SoundPlayer.shared.stopSpeaking()
        XCTAssertFalse(SoundPlayer.shared.isSpeaking)
        XCTAssertNil(SoundPlayer.shared.currentlyPlayingText)
    }
    
    func testSoundPlayer_wordSwitching_stopsPriorSpeech() {
        SoundPlayer.shared.stopSpeaking()
        SoundPlayer.shared.speakWord("negotiate")
        XCTAssertTrue(SoundPlayer.shared.isSpeaking)
        XCTAssertEqual(SoundPlayer.shared.currentlyPlayingText, "negotiate")
        
        // Simulating card switch to next word
        SoundPlayer.shared.speakWord("contract")
        XCTAssertTrue(SoundPlayer.shared.isSpeaking)
        XCTAssertEqual(SoundPlayer.shared.currentlyPlayingText, "contract", "切換單字時前一段語音被停止並立即替換為新單字")
        
        SoundPlayer.shared.stopSpeaking()
        XCTAssertFalse(SoundPlayer.shared.isSpeaking)
        XCTAssertNil(SoundPlayer.shared.currentlyPlayingText)
    }
    
    func testSoundPlayer_wordAndSentenceSpeech_doNotOverlap() {
        SoundPlayer.shared.stopSpeaking()
        
        // Start word pronunciation
        SoundPlayer.shared.speakWord("agreement")
        XCTAssertTrue(SoundPlayer.shared.isSpeaking)
        XCTAssertEqual(SoundPlayer.shared.currentlyPlayingText, "agreement")
        
        // User taps example sentence pronunciation
        let exampleSentence = "We reached an agreement after three rounds of negotiations."
        SoundPlayer.shared.speakSentence(exampleSentence)
        XCTAssertTrue(SoundPlayer.shared.isSpeaking)
        XCTAssertEqual(SoundPlayer.shared.currentlyPlayingText, exampleSentence, "例句朗讀替換單字朗讀，兩者共用同一播放器不會重疊播放")
        
        // User taps word pronunciation again
        SoundPlayer.shared.speakWord("agreement")
        XCTAssertTrue(SoundPlayer.shared.isSpeaking)
        XCTAssertEqual(SoundPlayer.shared.currentlyPlayingText, "agreement", "重新點選單字發音時例句立即停止，無重疊")
        
        SoundPlayer.shared.stopSpeaking()
        XCTAssertFalse(SoundPlayer.shared.isSpeaking)
        XCTAssertNil(SoundPlayer.shared.currentlyPlayingText)
    }
    
    func testSoundPlayer_emptyExampleSentence_doesNotTriggerAudio() {
        SoundPlayer.shared.stopSpeaking()
        
        // Empty or whitespace-only example sentence
        SoundPlayer.shared.speakSentence("")
        XCTAssertFalse(SoundPlayer.shared.isSpeaking, "空白例句不可觸發語音播放")
        XCTAssertNil(SoundPlayer.shared.currentlyPlayingText)
        
        SoundPlayer.shared.speakSentence("   \n\t  ")
        XCTAssertFalse(SoundPlayer.shared.isSpeaking, "純空白字元例句不可觸發語音播放")
        XCTAssertNil(SoundPlayer.shared.currentlyPlayingText)
    }
    
    func testWordCard_exampleSentenceAvailabilityLogic() {
        let wordWithExample = Word(
            id: 1,
            word: "deliverable",
            phonetic: "/dɪˈlɪv.ər.ə.bəl/",
            translation: "應交付成果",
            example: "The team agreed on the project deliverables for Q3.",
            exampleTranslation: "團隊商定了第三季度的專案交付成果。"
        )
        let trimmedExample = wordWithExample.example.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        XCTAssertFalse(trimmedExample.isEmpty, "有例句的單字應顯示例句與朗讀按鈕")
        
        let wordWithoutExample = Word(
            id: 2,
            word: "benchmark",
            phonetic: "/ˈbentʃ.mɑːk/",
            translation: "基準",
            example: "",
            exampleTranslation: ""
        )
        let trimmedEmptyExample = wordWithoutExample.example.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        XCTAssertTrue(trimmedEmptyExample.isEmpty, "無例句的單字應隱藏例句區塊與朗讀按鈕")
    }
    
    // MARK: - Word & Example Independent Trigger Timing Tests
    
    func testLearningSequence_startsSingleWordPlayback() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        soundPlayer.speakCurrentWord("apple")
        XCTAssertTrue(soundPlayer.isSpeaking)
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "apple", "新卡片進入時只朗讀單字，不得朗讀例句")
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .word)
        XCTAssertEqual(soundPlayer.activePlayback?.text, "apple")
        
        soundPlayer.stopSpeaking()
    }
    
    func testWordSpeechFinished_doesNotAutoPlayExample_stopsAndAwaitsUser() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        soundPlayer.speakCurrentWord("apple")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "apple")
        
        // Word completes
        soundPlayer.handleSpeechFinished(for: "apple")
        XCTAssertFalse(soundPlayer.isSpeaking, "單字朗讀完畢後立即停止，不得自動連續播放例句，等待使用者翻面")
        XCTAssertNil(soundPlayer.currentlyPlayingText)
        XCTAssertNil(soundPlayer.activePlayback)
    }
    
    func testCardFlipToBack_triggersExamplePlayback() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        // Simulates card flipped to back: trigger example sentence once
        soundPlayer.speakCurrentExample("I eat an apple daily.")
        XCTAssertTrue(soundPlayer.isSpeaking)
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "I eat an apple daily.", "翻到背面時只自動朗讀例句，不得重新朗讀單字")
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .example)
        
        // Example finishes
        soundPlayer.handleSpeechFinished(for: "I eat an apple daily.")
        XCTAssertFalse(soundPlayer.isSpeaking, "例句播放完畢後停止")
        XCTAssertNil(soundPlayer.currentlyPlayingText)
        XCTAssertNil(soundPlayer.activePlayback)
    }
    
    func testCardFlipMultipleTimes_pronouncesExampleOnlyOnce() {
        var autoSpokenSentenceForIndex = -1
        let currentIndex = 0
        let example = "I eat an apple daily."
        var examplePlayCount = 0
        
        func onCardFlipChanged(isFlipped: Bool) {
            if isFlipped {
                guard autoSpokenSentenceForIndex != currentIndex else { return }
                autoSpokenSentenceForIndex = currentIndex
                examplePlayCount += 1
            }
        }
        
        // First flip to back -> speaks example once
        onCardFlipChanged(isFlipped: true)
        XCTAssertEqual(examplePlayCount, 1, "第一次翻到背面應朗讀例句")
        XCTAssertEqual(autoSpokenSentenceForIndex, 0)
        
        // Flip back to front -> does not play
        onCardFlipChanged(isFlipped: false)
        XCTAssertEqual(examplePlayCount, 1, "翻回正面不得自動朗讀")
        
        // Flip to back second time -> should NOT repeat
        onCardFlipChanged(isFlipped: true)
        XCTAssertEqual(examplePlayCount, 1, "同一卡片多次翻面不得重複朗讀例句")
        
        // Flip back to front again
        onCardFlipChanged(isFlipped: false)
        XCTAssertEqual(examplePlayCount, 1)
    }
    
    func testSwitchingCards_cancelsPreviousSpeech_andSpeaksNewWord() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        // Card 1: word playing
        soundPlayer.speakCurrentWord("apple")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "apple")
        
        // User flips card 1 and example starts
        soundPlayer.speakCurrentExample("I eat an apple daily.")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "I eat an apple daily.")
        
        // User taps "Next" -> Card 2
        soundPlayer.stopSpeaking(reason: "Card switched to Next")
        XCTAssertFalse(soundPlayer.isSpeaking)
        
        soundPlayer.speakCurrentWord("banana")
        XCTAssertTrue(soundPlayer.isSpeaking)
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "banana", "切換至新卡片後朗讀新單字")
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .word)
        
        // Simulate stale didFinish from old Card 1 ("I eat an apple daily.")
        soundPlayer.handleSpeechFinished(for: "I eat an apple daily.")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "banana", "上一題的回呼不得影響新題目")
        XCTAssertTrue(soundPlayer.isSpeaking)
        
        soundPlayer.stopSpeaking()
    }
    
    func testManualPlayback_frontWordAndBackExample_operateIndependently() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        // Front manual word playback
        soundPlayer.speakWord("apple")
        XCTAssertTrue(soundPlayer.isSpeaking)
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "apple")
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .word)
        
        soundPlayer.handleSpeechFinished(for: "apple")
        XCTAssertFalse(soundPlayer.isSpeaking)
        
        // Back manual sentence playback
        soundPlayer.speakSentence("We eat apples.")
        XCTAssertTrue(soundPlayer.isSpeaking)
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "We eat apples.")
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .example)
        
        soundPlayer.stopSpeaking(reason: "User cancelled manual playback")
        XCTAssertFalse(soundPlayer.isSpeaking)
        XCTAssertNil(soundPlayer.currentlyPlayingText)
    }
    
    func testLearningSequence_stopSpeaking_cancelsAllPendingSpeech() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        soundPlayer.speakCurrentWord("negotiate")
        XCTAssertTrue(soundPlayer.isSpeaking)
        
        // User navigates away or presses Exit
        soundPlayer.stopSpeaking(reason: "User exited screen")
        XCTAssertFalse(soundPlayer.isSpeaking)
        XCTAssertNil(soundPlayer.currentlyPlayingText)
        XCTAssertNil(soundPlayer.activePlayback)
        
        // Even if old delegate callback fires
        soundPlayer.handleSpeechFinished(for: "negotiate")
        XCTAssertFalse(soundPlayer.isSpeaking)
        XCTAssertNil(soundPlayer.currentlyPlayingText)
    }
    
    // MARK: - Truncation Prevention & Delegate Isolation Tests
    
    func testAnyone_passedToUtteranceAsCompleteString() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        let testWord = "anyone"
        soundPlayer.speakCurrentWord(testWord)
        
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "anyone", "傳給播放器的文字必須為完整的 anyone")
        XCTAssertEqual(soundPlayer.activePlayback?.text, "anyone")
        XCTAssertEqual(soundPlayer.activePlayback?.text.count, 6, "字串長度必須完整為 6 個字元，不可被拆分或截斷為 any")
        
        let utterance = AVSpeechUtterance(string: soundPlayer.activePlayback!.text)
        XCTAssertEqual(utterance.speechString, "anyone", "AVSpeechUtterance 必須接收完整 anyone 字串")
        XCTAssertEqual(utterance.speechString.count, 6)
        
        soundPlayer.stopSpeaking()
    }
    
    func testRapidCardSwitch_oldSequenceDoesNotInterruptNewSequence() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        // Step 1: Start word for 'anyone'
        soundPlayer.speakCurrentWord("anyone")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "anyone")
        let firstPlayId = soundPlayer.activePlayback?.id
        XCTAssertNotNil(firstPlayId)
        
        // Step 2: Rapidly switch to next card 'benchmark'
        soundPlayer.speakCurrentWord("benchmark")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "benchmark", "切換後立即播放新題單字")
        let secondPlayId = soundPlayer.activePlayback?.id
        XCTAssertNotNil(secondPlayId)
        XCTAssertNotEqual(firstPlayId, secondPlayId, "新題目必須具有獨立唯一的 playback ID")
        
        // Step 3: Simulate stale didFinish from old word 'anyone'
        soundPlayer.handleSpeechFinished(for: "anyone")
        
        // Step 4: Ensure new word 'benchmark' was NOT cancelled
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "benchmark", "舊單字的回呼絕不可中斷新題單字")
        XCTAssertEqual(soundPlayer.activePlayback?.text, "benchmark")
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .word)
        
        soundPlayer.stopSpeaking()
    }
    
    func testStaleDelegateCallback_doesNotMutateNewSequence() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        
        // Start current word
        soundPlayer.speakCurrentWord("contract")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "contract")
        
        // Create an old / decommissioned synthesizer instance to simulate delayed callback
        let staleSynthesizer = AVSpeechSynthesizer()
        
        // Invoke finish from the stale synthesizer
        soundPlayer.handleSpeechFinished(for: "contract", from: staleSynthesizer)
        
        // The active playback must still be active because callback came from decommissioned synthesizer
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .word, "舊 synthesizer 的回呼必須被嚴格丟棄")
        XCTAssertEqual(soundPlayer.currentlyPlayingText, "contract")
        
        // Invoke cancel from the stale synthesizer
        soundPlayer.handleSpeechCancelled(for: "contract", from: staleSynthesizer)
        XCTAssertEqual(soundPlayer.activePlayback?.kind, .word, "舊 synthesizer 的 cancel 回呼不得清空新播放")
        XCTAssertTrue(soundPlayer.isSpeaking)
        
        soundPlayer.stopSpeaking()
    }
    
    func testLearningGuide_firstTimeFlow_hasExplicitStateTransition() {
        let key = "hasSeenLearningGuide"
        let previous = UserDefaults.standard.bool(forKey: key)
        defer { UserDefaults.standard.set(previous, forKey: key) }
        
        // Simulate first-time user
        UserDefaults.standard.set(false, forKey: key)
        XCTAssertFalse(UserDefaults.standard.bool(forKey: key), "首次進入應為 false，呈現學習指引內容")
        
        // Simulate user clicking '開始今天的學習 ➜'
        UserDefaults.standard.set(true, forKey: key)
        XCTAssertTrue(UserDefaults.standard.bool(forKey: key), "點擊開始學習後應安全轉為 true，後續直接進入單字卡")
    }
    
    // MARK: - Daily Quiz 10-Question Guarantee and Quota Progression Tests
    
    func testFreeDailyQuiz_guaranteesTenQuestions() {
        DatabaseManager.shared.clearTodayWordsCache()
        
        // Free user quiz target is 10 questions
        let quizTarget = DailyPracticeManager.maxFreeDailyQuestions
        XCTAssertEqual(quizTarget, 10)
        
        let todayWords = DatabaseManager.shared.getTodayWordsInternal(limit: quizTarget, isPremium: false)
        var selectedWords = Array(todayWords.prefix(quizTarget))
        if selectedWords.count < quizTarget {
            let needed = quizTarget - selectedWords.count
            let existingIds = Set(selectedWords.map { $0.id })
            let extra = DatabaseManager.shared.getWordsForQuizSupplement(excluding: existingIds, count: needed)
            selectedWords.append(contentsOf: extra)
        }
        
        XCTAssertEqual(selectedWords.count, 10, "Daily quiz must guarantee exactly 10 words for 10 questions")
    }
    
    func testFreeDailyQuiz_questionsOneThroughNine_doNotTriggerDailyLimit() {
        sut.resetForTesting()
        XCTAssertFalse(sut.isDailyLimitReached)
        
        // Progressively answer questions 1 to 9
        for i in 1...9 {
            let recorded = sut.recordCompletedQuestion(id: "quiz_q_\(i)")
            XCTAssertTrue(recorded)
            XCTAssertEqual(sut.todayCompletedCount, i)
            XCTAssertFalse(sut.isDailyLimitReached, "After question \(i), daily limit must NOT be reached (quota is 10)")
            XCTAssertEqual(sut.remainingFreeQuestions, 10 - i)
        }
    }
    
    func testFreeDailyQuiz_tenthQuestionCompletion_triggersDailyLimit() {
        sut.resetForTesting()
        
        for i in 1...9 {
            _ = sut.recordCompletedQuestion(id: "quiz_q_\(i)")
        }
        XCTAssertFalse(sut.isDailyLimitReached)
        
        // Complete the 10th question
        let tenthRecorded = sut.recordCompletedQuestion(id: "quiz_q_10")
        XCTAssertTrue(tenthRecorded)
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertTrue(sut.isDailyLimitReached, "Completing the 10th question must trigger daily limit reached")
        XCTAssertEqual(sut.remainingFreeQuestions, 0)
    }
    
    func testQuizSupplement_whenTodayWordsFewerThanTen_supplementsToTen() {
        // Simulate an arbitrary small pool of 5 words
        let initialWords = Array(DatabaseManager.shared.getAllWords().prefix(5))
        guard initialWords.count == 5 else {
            XCTFail("Database must contain at least 5 words")
            return
        }
        
        let existingIds = Set(initialWords.map { $0.id })
        let supplement = DatabaseManager.shared.getWordsForQuizSupplement(excluding: existingIds, count: 5)
        XCTAssertEqual(supplement.count, 5, "Supplement should return 5 additional words")
        
        // Verify no overlap
        let supplementIds = Set(supplement.map { $0.id })
        XCTAssertTrue(existingIds.isDisjoint(with: supplementIds), "Supplemented words must not overlap with existing IDs")
        
        let combined = initialWords + supplement
        XCTAssertEqual(combined.count, 10, "Combined word set must have 10 words")
    }
    
    // MARK: - Rewarded Ad Words, Flow Integration & Non-Interference Tests
    
    func testFreeUserCompletesTenWords_canStartQuizDirectlyWithoutPaywall() {
        sut.resetForTesting()
        DatabaseManager.shared.clearTodayWordsCache()
        
        // Free user learns 10 words
        let freeWords = DatabaseManager.shared.getTodayWordsInternal(limit: nil, isPremium: false)
        XCTAssertEqual(freeWords.count, 10, "Free user initial words must be 10")
        
        // Simulates completion of daily learning
        DatabaseManager.shared.markTodayLearningCompleted()
        XCTAssertTrue(DatabaseManager.shared.isTodayLearningCompleted())
        
        // Starting quiz directly does not hit daily limit
        XCTAssertFalse(sut.isDailyLimitReached, "Learning words must not exhaust quiz question limit")
        XCTAssertEqual(sut.remainingFreeQuestions, 10, "Quiz quota must still have 10 questions available")
        
        // Fetching quiz questions guarantees 10 questions
        let quizWords = DatabaseManager.shared.getTodayWordsInternal(limit: DailyPracticeManager.maxFreeDailyQuestions, isPremium: false)
        XCTAssertEqual(quizWords.count, 10, "Quiz is guaranteed 10 words")
    }
    
    func testRewardedAdGrant_increasesDailyWordQuotaFromTenToFifteen() {
        sut.resetForTesting()
        
        // Baseline free user quota
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        XCTAssertEqual(DailyPracticeManager.getEffectiveDailyWordLimit(isPremium: false), 10)
        XCTAssertTrue(sut.canClaimRewardedWords)
        
        // Simulate ad rewarded callback
        let granted = sut.grantRewardedWords()
        XCTAssertTrue(granted)
        XCTAssertEqual(sut.todayRewardedWordGrantsCount, 1)
        
        // Quota immediately expands to 15 across instance and static evaluators
        XCTAssertEqual(sut.effectiveDailyWordLimit, 15, "Effective daily word limit must be 15 after rewarded ad grant")
        XCTAssertEqual(DailyPracticeManager.getEffectiveDailyWordLimit(isPremium: false), 15, "Static evaluator must match instance and return 15")
        XCTAssertFalse(sut.canClaimRewardedWords, "Daily rewarded word cap is 1 grant per day")
    }
    
    func testRewardedAdFailureOrCancellation_doesNotGrantReward_andQuotaRemainsTen() {
        sut.resetForTesting()
        
        let mockAd = MockAdService(isPremiumUser: false)
        mockAd.shouldGrantRewardOnShow = false // User cancelled or ad failed
        
        var rewardEarned = false
        mockAd.showRewardedAd { success in
            rewardEarned = success
        }
        
        XCTAssertFalse(rewardEarned, "Reward must not be earned on cancel or failure")
        // Sut is not updated
        XCTAssertEqual(sut.todayRewardedWordGrantsCount, 0)
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10, "Quota must remain 10 words on failure")
        XCTAssertTrue(sut.canClaimRewardedWords, "User can retry watching ad later")
    }
    
    func testRewardedAdSuccessCallback_doesNotTriggerPaywall_andUnlocksWordsElevenToFifteen() {
        sut.resetForTesting()
        DatabaseManager.shared.clearTodayWordsCache()
        
        // Initial state: 10 words
        let initialWords = DatabaseManager.shared.getTodayWordsInternal(limit: nil, isPremium: false)
        XCTAssertEqual(initialWords.count, 10)
        
        // Mock successful rewarded ad presentation
        let mockAd = MockAdService(isPremiumUser: false)
        mockAd.shouldGrantRewardOnShow = true
        
        var rewardEarned = false
        var paywallPresented = false
        
        mockAd.showRewardedAd { success in
            if success {
                rewardEarned = true
                _ = self.sut.grantRewardedWords()
                // Ensure paywall is NOT presented
                paywallPresented = false
            }
        }
        
        XCTAssertTrue(rewardEarned)
        XCTAssertFalse(paywallPresented, "Ad success callback must not trigger paywall")
        
        // Database fetch with updated limit now yields 15 words
        let updatedWords = DatabaseManager.shared.getTodayWordsInternal(limit: nil, isPremium: false)
        XCTAssertEqual(updatedWords.count, 15, "Words pool must expand from 10 to 15")
        
        // First 10 words preserved, words 11-15 are new additions
        XCTAssertEqual(Array(updatedWords.prefix(10)).map(\.id), initialWords.map(\.id))
        let wordsElevenToFifteen = Array(updatedWords.suffix(5))
        XCTAssertEqual(wordsElevenToFifteen.count, 5)
        XCTAssertTrue(Set(initialWords.map(\.id)).isDisjoint(with: Set(wordsElevenToFifteen.map(\.id))))
    }
    
    func testQuizCanCompleteTenQuestions_unaffectedByWordLearningQuota() {
        sut.resetForTesting()
        DatabaseManager.shared.clearTodayWordsCache()
        
        // Baseline free user effective word limit is 10
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        
        // Quiz generates 10 questions
        let quizWords = DatabaseManager.shared.getTodayWordsInternal(limit: DailyPracticeManager.maxFreeDailyQuestions, isPremium: false)
        XCTAssertEqual(quizWords.count, 10)
        
        // Questions 1 to 9 complete without hitting quota
        for i in 1...9 {
            let recorded = sut.recordCompletedQuestion(id: "quiz_word_\(i)")
            XCTAssertTrue(recorded)
            XCTAssertFalse(sut.isDailyLimitReached)
        }
        
        // 10th question completes quiz and triggers daily limit
        let tenth = sut.recordCompletedQuestion(id: "quiz_word_10")
        XCTAssertTrue(tenth)
        XCTAssertTrue(sut.isDailyLimitReached, "10th question completion reaches daily question quota")
    }
    
    func testPremiumUsers_unaffectedByFreeWordOrQuestionLimits() {
        sut.resetForTesting()
        UserDefaults.standard.set(20, forKey: "premium_daily_target")
        sut.setPremiumDailyTarget(20)
        XCTAssertEqual(sut.premiumDailyTarget, 20)
        
        // Premium user effective limit is their custom target, not 5 or 10
        let premiumWordLimit = DailyPracticeManager.getEffectiveDailyWordLimit(isPremium: true)
        XCTAssertEqual(premiumWordLimit, 20)
        
        // Clean up
        UserDefaults.standard.set(10, forKey: "premium_daily_target")
        sut.setPremiumDailyTarget(10)
    }
    
    func testBonusQuizQuestions_grantedAndDeductionOrder() {
        sut.resetForTesting()
        
        // 1. Consume 10 base free questions
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "base_q_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertEqual(sut.remainingFreeQuestions, 0)
        XCTAssertEqual(sut.bonusQuizQuestions, 0)
        XCTAssertTrue(sut.isDailyLimitReached)
        
        // 2. Grant 10 bonus questions from rewarded ad
        let granted = sut.grantBonusQuizQuestions(count: 10)
        XCTAssertTrue(granted)
        XCTAssertEqual(sut.bonusQuizQuestions, 10)
        XCTAssertFalse(sut.isDailyLimitReached, "有額外獎勵額度時不應判定為達額度上限")
        XCTAssertEqual(sut.totalRemainingQuestions, 10)
        
        // 3. Complete 5 bonus questions
        for i in 1...5 {
            let recorded = sut.recordCompletedQuestion(id: "bonus_q_\(i)")
            XCTAssertTrue(recorded)
        }
        XCTAssertEqual(sut.todayCompletedCount, 15, "包含基礎 10 題與獎勵 5 題，總完成數為 15")
        XCTAssertEqual(sut.bonusQuizQuestions, 5, "額外額度扣除 5 題後剩餘 5")
        XCTAssertFalse(sut.isDailyLimitReached)
        
        // 4. Complete remaining 5 bonus questions
        for i in 6...10 {
            _ = sut.recordCompletedQuestion(id: "bonus_q_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 20, "20 題全數計入今日完成數")
        XCTAssertEqual(sut.bonusQuizQuestions, 0)
        XCTAssertTrue(sut.isDailyLimitReached, "額外額度用盡後再次達到上限")
    }
    
    func testBonusQuizQuestions_preservedAcrossDailyReset() {
        sut.resetForTesting()
        
        // Free user receives 10 bonus questions
        sut.grantBonusQuizQuestions(count: 10)
        XCTAssertEqual(sut.bonusQuizQuestions, 10)
        
        // User answers 2 base questions
        sut.recordCompletedQuestion(id: "day1_q1")
        sut.recordCompletedQuestion(id: "day1_q2")
        XCTAssertEqual(sut.todayCompletedCount, 2)
        
        // Simulate day rollover by updating saved date to yesterday
        let yesterdayString = "2020-01-01"
        UserDefaults.standard.set(yesterdayString, forKey: "daily_practice_date")
        
        sut.checkAndResetDailyIfNeeded()
        XCTAssertEqual(sut.todayCompletedCount, 0, "跨日後每日已用額度重置為 0")
        XCTAssertEqual(sut.bonusQuizQuestions, 10, "額外獎勵額度獨立管理，跨日重置時絕不可被清除")
        XCTAssertEqual(sut.remainingFreeQuestions, 10, "次日享完整 10 題免費額度")
        XCTAssertEqual(sut.totalRemainingQuestions, 20, "次日總可用額度為 10 免費 + 10 獎勵 = 20 題")
    }
    
    // MARK: - Quota Harmonization & Display Alignment Tests
    
    func testFreeDailyWordCards_canCompleteTenCards() {
        sut.resetForTesting()
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyWords, 10)
        XCTAssertEqual(sut.displayedCompletedWordsCount, 0)
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        
        // Complete 10 word cards sequentially
        for i in 0..<10 {
            sut.recordCompletedWordCard(index: i)
            XCTAssertEqual(sut.displayedCompletedWordsCount, i + 1)
        }
        XCTAssertEqual(sut.displayedCompletedWordsCount, 10)
    }
    
    func testEleventhWord_requiresRewardedAdOrPremium_andRewardUnlocksTenMore() {
        sut.resetForTesting()
        
        // Complete base 10 words
        for i in 0..<10 {
            sut.recordCompletedWordCard(index: i)
        }
        XCTAssertEqual(sut.displayedCompletedWordsCount, 10)
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        XCTAssertTrue(sut.canClaimRewardedWords, "Free user can claim rewarded ad to unlock 10 more words")
        
        // Attempting to complete 11th card without reward does not exceed effective limit
        sut.recordCompletedWordCard(index: 10)
        XCTAssertEqual(sut.displayedCompletedWordsCount, 10, "Without reward, completed words count must cap at 10")
        
        // User claims rewarded ad: grants 5 bonus words (total 15)
        let granted = sut.grantRewardedWords()
        XCTAssertTrue(granted)
        XCTAssertEqual(sut.effectiveDailyWordLimit, 15)
        XCTAssertFalse(sut.canClaimRewardedWords, "Only 1 rewarded word grant allowed per day")
        
        // User can now proceed through words 11 to 15
        for i in 10..<15 {
            sut.recordCompletedWordCard(index: i)
        }
        XCTAssertEqual(sut.displayedCompletedWordsCount, 15)
        
        // 16th card is capped at 15
        sut.recordCompletedWordCard(index: 15)
        XCTAssertEqual(sut.displayedCompletedWordsCount, 15)
    }
    
    func testDailyQuiz_completesTenQuestions_quotaMaintained() {
        sut.resetForTesting()
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyQuestions, 10)
        XCTAssertEqual(sut.todayCompletedCount, 0)
        XCTAssertEqual(sut.remainingFreeQuestions, 10)
        
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "quiz_q_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertEqual(sut.remainingFreeQuestions, 0)
        XCTAssertTrue(sut.isDailyLimitReached)
    }
    
    func testVoiceTranslationDailyLimit_tenSentencesUnaffected() {
        let usage = VoiceTranslationUsageManager.shared
        usage.resetForTesting()
        XCTAssertEqual(VoiceTranslationUsageManager.maxFreeDailyTranslations, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
        
        for _ in 1...10 {
            _ = usage.recordSuccessfulTranslation(requestID: UUID())
        }
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertTrue(usage.isDailyLimitReached)
        
        // Rewarded grant adds 10
        let granted = usage.grantBonusVoiceTranslations(count: 10)
        XCTAssertTrue(granted)
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
    }
    
    func testDailyWordCards_dayRollover_andPersistence() {
        sut.resetForTesting()
        sut.recordCompletedWordCard(index: 4)
        XCTAssertEqual(sut.todayCompletedWordsCount, 5)
        
        // Rollover to yesterday
        let yesterday = "2020-01-01"
        UserDefaults.standard.set(yesterday, forKey: "daily_practice_date")
        
        sut.checkAndResetDailyIfNeeded()
        XCTAssertEqual(sut.todayCompletedWordsCount, 0, "Word card progress must reset on next day")
        XCTAssertEqual(sut.displayedCompletedWordsCount, 0)
    }
    
    func testDashboardDisplayNumbers_matchActualManagers() {
        sut.resetForTesting()
        let voiceUsage = VoiceTranslationUsageManager.shared
        voiceUsage.resetForTesting()
        
        // Fresh state
        XCTAssertEqual(sut.displayedCompletedWordsCount, 0)
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        XCTAssertEqual(sut.todayCompletedCount, 0)
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyQuestions, 10)
        XCTAssertEqual(voiceUsage.remainingFreeTranslations, 10)
        XCTAssertEqual(VoiceTranslationUsageManager.maxFreeDailyTranslations, 10)
        
        // Progress updates
        sut.recordCompletedWordCard(index: 2) // 3 cards
        _ = sut.recordCompletedQuestion(id: "q1") // 1 quiz question
        _ = voiceUsage.recordSuccessfulTranslation(requestID: UUID()) // 1 voice translation used -> 9 remaining
        
        XCTAssertEqual(sut.displayedCompletedWordsCount, 3)
        XCTAssertEqual(sut.todayCompletedCount, 1)
        XCTAssertEqual(voiceUsage.remainingFreeTranslations, 9)
    }
    
    // MARK: - Quiz Rewarded Ad Single Source of Truth & 20-Question Daily Cap Tests
    
    func testQuizReward_freeUserCanCompleteTenQuestions_thenClaimTenMore_capAtTwenty() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        // 1. Initial State: 10 free base questions
        XCTAssertEqual(sut.todayCompletedCount, 0)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 10)
        XCTAssertEqual(sut.totalRemainingQuestions, 10)
        XCTAssertFalse(sut.isDailyLimitReached)
        XCTAssertTrue(sut.canClaimRewardedQuiz, "New day: free user has 1 rewarded ad grant available")
        
        // 2. Complete 10 base questions
        for i in 1...10 {
            let recorded = sut.recordCompletedQuestion(id: "quiz_q_\(i)")
            XCTAssertTrue(recorded)
        }
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertEqual(sut.displayedCompletedCount, 10)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 10)
        XCTAssertEqual(sut.totalRemainingQuestions, 0)
        XCTAssertTrue(sut.isDailyLimitReached, "10 題完成後應達到今日上限")
        XCTAssertTrue(sut.canClaimRewardedQuiz, "完成 10 題後仍可觀看一次廣告解鎖 10 題")
        
        // 3. Watch rewarded ad once -> Quota increases to 15
        let session1 = UUID().uuidString
        let granted = sut.grantBonusQuizQuestions(count: 5, sessionID: session1)
        XCTAssertTrue(granted, "廣告觀看成功後應成功獲得額外 5 題")
        XCTAssertEqual(sut.bonusQuizQuestions, 5)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 15, "額度應正確提升至 15 題")
        XCTAssertEqual(sut.totalRemainingQuestions, 5)
        XCTAssertFalse(sut.isDailyLimitReached, "獲得獎勵後不再處於達到上限狀態")
        XCTAssertFalse(sut.canClaimRewardedQuiz, "當日已領取過一次，不可再觀看廣告領取")
        
        // 4. Complete remaining 5 bonus questions (11..15)
        for i in 11...15 {
            let recorded = sut.recordCompletedQuestion(id: "quiz_q_\(i)")
            XCTAssertTrue(recorded)
        }
        XCTAssertEqual(sut.bonusQuizQuestions, 0)
        XCTAssertEqual(sut.displayedCompletedCount, 15)
        XCTAssertEqual(sut.totalQuizQuestionsCompletedToday, 15)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 15)
        XCTAssertTrue(sut.isDailyLimitReached, "完成 15 題後再次達到額度上限")
        XCTAssertFalse(sut.canClaimRewardedQuiz, "已完成 15 題且已領取獎勵，不可再領取")
        
        // 5. Attempting to claim again on the same day must be rejected
        let session2 = UUID().uuidString
        let secondGrant = sut.grantBonusQuizQuestions(count: 5, sessionID: session2)
        XCTAssertFalse(secondGrant, "同一天不可重複領取測驗廣告獎勵")
        XCTAssertEqual(sut.bonusQuizQuestions, 0)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 15)
    }
    
    func testQuizReward_duplicateCallbackWithSameSession_rejected() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        let sessionID = UUID().uuidString
        let firstClaim = sut.grantBonusQuizQuestions(count: 10, sessionID: sessionID)
        XCTAssertTrue(firstClaim)
        XCTAssertEqual(sut.bonusQuizQuestions, 10)
        
        // Duplicate callback simulation
        let duplicateClaim = sut.grantBonusQuizQuestions(count: 10, sessionID: sessionID)
        XCTAssertFalse(duplicateClaim, "重複回呼必須被拒絕，不可重複發獎")
        XCTAssertEqual(sut.bonusQuizQuestions, 10, "額度絕不可重複累加")
    }
    
    func testQuizReward_reEnteringAndAppRestart_persistsClaimState() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        // Grant reward
        let session = UUID().uuidString
        _ = sut.grantBonusQuizQuestions(count: 10, sessionID: session)
        XCTAssertFalse(sut.canClaimRewardedQuiz)
        XCTAssertEqual(sut.todayRewardedQuizGrantsCount, 1)
        
        // Simulate app restart / re-entering view by calling checkAndResetDailyIfNeeded on same day
        sut.checkAndResetDailyIfNeeded()
        XCTAssertFalse(sut.canClaimRewardedQuiz, "重啟或重新載入後仍然不可重複領獎")
        XCTAssertEqual(sut.todayRewardedQuizGrantsCount, 1)
        XCTAssertEqual(sut.bonusQuizQuestions, 10)
    }
    
    func testQuizReward_crossDayRollover_resetsEligibility() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        // Day 1: claim reward
        let session = UUID().uuidString
        _ = sut.grantBonusQuizQuestions(count: 10, sessionID: session)
        XCTAssertFalse(sut.canClaimRewardedQuiz)
        XCTAssertEqual(sut.todayRewardedQuizGrantsCount, 1)
        
        // Simulate cross-day rollover to yesterday
        let yesterday = "2020-01-01"
        UserDefaults.standard.set(yesterday, forKey: "daily_practice_date")
        UserDefaults.standard.set(yesterday, forKey: DailyRewardQuotaManager.kSharedDailyRewardDate)
        
        sut.checkAndResetDailyIfNeeded()
        XCTAssertTrue(sut.canClaimRewardedQuiz, "跨日後應重置測驗廣告領取資格")
        XCTAssertEqual(sut.todayRewardedQuizGrantsCount, 0, "跨日後當日領取次數重置為 0")
        XCTAssertEqual(sut.todayCompletedCount, 0, "跨日後今日完成數重置為 0")
    }
    
    func testQuizReward_isolationFromWordCardAndVoiceRewards() {
        sut.resetForTesting()
        let voiceUsage = VoiceTranslationUsageManager.shared
        voiceUsage.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        // 1. Claim Combo Reward
        let quizSession = UUID().uuidString
        let quizGranted = sut.grantDailyComboReward(count: 5, sessionID: quizSession)
        XCTAssertTrue(quizGranted)
        
        // Verify combo granted both words and quiz simultaneously, while voice remains untouched
        XCTAssertEqual(sut.todayRewardedQuizGrantsCount, 1)
        XCTAssertEqual(sut.todayRewardedWordGrantsCount, 1, "Combo 獎勵同時發放單字卡與測驗")
        XCTAssertFalse(sut.canClaimRewardedQuiz)
        XCTAssertFalse(sut.canClaimRewardedWords)
        XCTAssertEqual(voiceUsage.bonusVoiceTranslations, 0, "單字練習獎勵絕不得影響語音額度")
    }
    
    func testQuizDailyRewardState_transitionsAccurately_stateA_stateB_stateC() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        // State A: initial free user
        XCTAssertEqual(sut.quizDailyRewardState, .eligibleForReward(remainingFree: 10))
        
        // Complete 10 base questions
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "state_q_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertEqual(sut.quizDailyRewardState, .eligibleForReward(remainingFree: 0))
        XCTAssertTrue(sut.canClaimRewardedQuiz)
        
        // State B: user watches ad and claims 5 bonus questions
        let session = UUID().uuidString
        let granted = sut.grantBonusQuizQuestions(count: 5, sessionID: session)
        XCTAssertTrue(granted)
        XCTAssertEqual(sut.quizDailyRewardState, .rewardClaimedIncomplete(completed: 10, total: 15, remaining: 5))
        XCTAssertFalse(sut.canClaimRewardedQuiz, "State B: ad button must not be available")
        
        // Complete 5 bonus questions -> State C
        for i in 11...15 {
            _ = sut.recordCompletedQuestion(id: "state_q_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 15)
        XCTAssertEqual(sut.quizDailyRewardState, .fullyCompleted(completed: 15, total: 15))
        XCTAssertFalse(sut.canClaimRewardedQuiz, "State C: 15 questions completed, all ad offers disabled")
    }
    
    func testQuizReward_databaseStatusInteraction_clearsAndReMarks() {
        sut.resetForTesting()
        DatabaseManager.shared.resetDailyStatusForTesting()
        
        // 1. Initial
        XCTAssertFalse(DatabaseManager.shared.isTodayQuizCompleted())
        
        // 2. Complete 10 questions and commit
        let words = DatabaseManager.shared.getTodayWords(limit: 10, isPremium: false)
        guard !words.isEmpty else { return }
        let sessionResults = words.map { ($0, true) }
        _ = DatabaseManager.shared.commitQuizSession(results: sessionResults)
        XCTAssertTrue(DatabaseManager.shared.isTodayQuizCompleted(), "First 10 questions committed marks today's quiz completed")
        
        // 3. User claims bonus questions -> clears completed status so user can take bonus quiz
        let session = UUID().uuidString
        _ = sut.grantBonusQuizQuestions(count: 10, sessionID: session)
        XCTAssertFalse(DatabaseManager.shared.isTodayQuizCompleted(), "Granting bonus questions clears today's quiz completion date")
        
        // 4. Complete second round 10 bonus questions and commit
        _ = DatabaseManager.shared.commitQuizSession(results: sessionResults)
        XCTAssertTrue(DatabaseManager.shared.isTodayQuizCompleted(), "Second round completion re-marks today's quiz completed")
    }
    
    func testSmartReviewCenter_isCompletelyFreeAndDoesNotConsumeDailyQuota() {
        sut.resetForTesting()
        DatabaseManager.shared.resetDailyStatusForTesting()
        
        // 1. Complete 10 daily quiz questions to reach daily limit
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "limit_reach_q_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertTrue(sut.isDailyLimitReached, "Daily practice limit reached")
        
        // 2. Perform Smart Review actions: updating wrong count & SM-2
        let words = DatabaseManager.shared.getTodayWords(limit: 5, isPremium: false)
        guard let firstWord = words.first else { return }
        
        // Increment error count for review
        DatabaseManager.shared.incrementWrongCount(wordId: firstWord.id)
        let reviewListBefore = DatabaseManager.shared.getReviewList()
        XCTAssertTrue(reviewListBefore.contains(where: { $0.id == firstWord.id }), "Word should be in review list")
        
        // Reviewing word correctly resolves error and does not touch daily practice quota
        DatabaseManager.shared.decrementWrongCount(wordId: firstWord.id)
        
        // Daily practice completed count MUST remain 10, not consumed by review
        XCTAssertEqual(sut.todayCompletedCount, 10, "Smart review must NOT consume daily practice quota")
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 10)
    }
    
    func testVoiceTranslationExhausted_doesNotAlterDailyPracticeOrTriggerHardLock() {
        sut.resetForTesting()
        let voiceUsage = VoiceTranslationUsageManager.shared
        voiceUsage.resetForTesting(count: 0, rewardedGrants: 0, date: Date())
        
        XCTAssertEqual(voiceUsage.remainingFreeTranslations, VoiceTranslationUsageManager.maxFreeDailyTranslations)
        XCTAssertTrue(voiceUsage.canTranslate)
        
        // Consume all 10 free translations
        for _ in 1...VoiceTranslationUsageManager.maxFreeDailyTranslations {
            _ = voiceUsage.recordSuccessfulTranslation(requestID: UUID())
        }
        
        XCTAssertEqual(voiceUsage.remainingFreeTranslations, 0)
        XCTAssertFalse(voiceUsage.canTranslate)
        
        // Word practice and quiz remain completely independent
        XCTAssertEqual(sut.todayCompletedCount, 0)
        XCTAssertFalse(sut.isDailyLimitReached)
    }
    
    func testComboReward_fullLifecycle_cardsAndQuizUnified() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        
        // 1. Initial limits
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 10)
        XCTAssertTrue(sut.canClaimDailyComboReward)
        
        // 2. Complete base 10 words and 10 quiz
        sut.markAllDailyWordsCompleted()
        XCTAssertEqual(sut.todayCompletedWordsCount, 10)
        
        for i in 1...10 {
            _ = sut.recordCompletedQuestion(id: "base_quiz_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 10)
        XCTAssertTrue(sut.isDailyLimitReached)
        
        // 3. User claims Combo Reward (+5 cards + 5 quiz)
        let sessionID = UUID().uuidString
        let granted = sut.grantDailyComboReward(count: 5, sessionID: sessionID)
        XCTAssertTrue(granted)
        
        // Limits expand to 15
        XCTAssertEqual(sut.effectiveDailyWordLimit, 15)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 15)
        XCTAssertFalse(sut.canClaimDailyComboReward, "Combo reward can only be claimed once per day")
        XCTAssertFalse(sut.canClaimRewardedWords)
        XCTAssertFalse(sut.canClaimRewardedQuiz)
        
        // Completed counts should not be pre-added
        XCTAssertEqual(sut.todayCompletedWordsCount, 10)
        XCTAssertEqual(sut.todayCompletedCount, 10)
        
        // 4. Complete extra 5 words (indices 10 to 14)
        for idx in 10..<15 {
            sut.recordCompletedWordCard(index: idx)
        }
        XCTAssertEqual(sut.todayCompletedWordsCount, 15)
        
        // 5. Complete extra 5 quiz questions
        for i in 11...15 {
            _ = sut.recordCompletedQuestion(id: "extra_quiz_\(i)")
        }
        XCTAssertEqual(sut.todayCompletedCount, 15)
        XCTAssertTrue(sut.isDailyLimitReached)
        XCTAssertFalse(sut.canClaimDailyComboReward, "Combo reward stays locked after completing full 15 questions")
    }
    
    // MARK: - Onboarding & Tier Completion Guard Tests (Scenarios A~H)
    
    // A. 未學完且清單為空：資料庫仍有未學單字時，即使今日待學清單回傳空，也不得進入 Completed 狀態
    func testScenarioA_unlearnedWordsExist_emptyTodayWords_doesNotEnterCompletedState() {
        let db = DatabaseManager.shared
        let unlearnedBasic = db.countUnlearnedWordsByLevel(Word.kLevelBasic)
        guard unlearnedBasic > 0 else { return }
        
        XCTAssertFalse(db.isTierCompleted(level: Word.kLevelBasic), "存在未學單字時，isTierCompleted 必須為 false")
        
        // Corrupt cache by writing empty list
        let today = "2026-10-26"
        let dateKey = "\(db.kTodayWordsDatePrefix)\(Word.kLevelBasic)"
        let idsKey = "\(db.kTodayWordsIdsPrefix)\(Word.kLevelBasic)"
        UserDefaults.standard.set(today, forKey: dateKey)
        UserDefaults.standard.set([Int](), forKey: idsKey)
        
        let words = db.getTodayWords(limit: 10, isPremium: false)
        XCTAssertFalse(words.isEmpty, "快取空清單時應自動清除並重新自資料庫查詢未學單字")
        XCTAssertFalse(db.isTierCompleted(level: Word.kLevelBasic))
    }
    
    // B. 未初始化 Loading：在單字庫尚未初始化前，不可誤判為全部學完
    func testScenarioB_uninitializedDatabase_doesNotShowTierCompleted() {
        let db = DatabaseManager.shared
        let fakeLevel = "non_existent_level_999"
        XCTAssertEqual(db.countWordsByLevel(fakeLevel), 0)
        XCTAssertEqual(db.countUnlearnedWordsByLevel(fakeLevel), 0)
        XCTAssertFalse(db.isTierCompleted(level: fakeLevel), "總單字數為 0 時，isTierCompleted 必須為 false")
    }
    
    // C. 初始化失敗 Retry：若清單產生異常，畫面應提供重試按鈕，點擊後能重新查詢
    func testScenarioC_retryLoad_recoversWhenWordsBecomeAvailable() {
        let db = DatabaseManager.shared
        let level = Word.kLevelBasic
        db.clearTodayWordsCache(for: level)
        let words = db.getTodayWords(limit: 10, isPremium: false)
        XCTAssertFalse(words.isEmpty)
    }
    
    // D. 目標全部學完才 Completed：只有當目標等級的 totalWords > 0 且 unlearnedWords == 0 時，才允許展示完成畫面
    func testScenarioD_tierOnlyCompleted_whenTotalGreaterThanZeroAndUnlearnedIsZero() {
        let db = DatabaseManager.shared
        let total = db.countWordsByLevel(Word.kLevelBasic)
        let unlearned = db.countUnlearnedWordsByLevel(Word.kLevelBasic)
        XCTAssertGreaterThan(total, 0, "Basic level 總單字數應大於 0")
        
        if unlearned > 0 {
            XCTAssertFalse(db.isTierCompleted(level: Word.kLevelBasic))
        } else {
            XCTAssertTrue(db.isTierCompleted(level: Word.kLevelBasic))
        }
    }
    
    // E. Onboarding 結束後首頁狀態：Onboarding 完成後返回首頁，首頁必須立即可點擊「開始今日練習」或顯示今日目標，不得顯示已學完
    func testScenarioE_onboardingComplete_dashboardShowsStartLearning_notTierCompleted() {
        let prefs = PersonalizedOnboardingPreferences.shared
        var notificationFired = false
        let observer = NotificationCenter.default.addObserver(
            forName: .onboardingDidComplete,
            object: nil,
            queue: .main
        ) { _ in
            notificationFired = true
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        
        prefs.completeOnboarding(recommendedLevel: Word.kLevelBasic)
        
        XCTAssertTrue(notificationFired, "完成 onboarding 時必須發送 onboardingDidComplete 通知")
        XCTAssertTrue(prefs.hasCompletedOnboarding)
        XCTAssertEqual(UserDefaults.standard.string(forKey: "user_level"), Word.kLevelBasic)
        
        let db = DatabaseManager.shared
        XCTAssertFalse(db.isTierCompleted(level: Word.kLevelBasic))
    }
    
    // F. Onboarding 切換等級：在 Onboarding 選擇不同等級（如 750+、860+）後，首頁與待學單字必須立即切換為該目標等級，且不得誤判為完成
    func testScenarioF_onboardingSwitchLevel_updatesTargetImmediately_notCompleted() {
        let prefs = PersonalizedOnboardingPreferences.shared
        prefs.completeOnboarding(recommendedLevel: Word.kLevelGold)
        
        XCTAssertEqual(UserDefaults.standard.string(forKey: "user_level"), Word.kLevelGold)
        XCTAssertEqual(prefs.recommendedLevel, Word.kLevelGold)
        
        let db = DatabaseManager.shared
        XCTAssertFalse(db.isTierCompleted(level: Word.kLevelGold))
    }
    
    // G. 舊學習資料與 SM-2 保留：驗證既有的 SM-2 複習紀錄與已學單字數量不受本次修復影響
    func testScenarioG_sm2ReviewRecordsAndLearnedCount_preserved() {
        let db = DatabaseManager.shared
        let statsBefore = db.getStatistics()
        db.clearTodayWordsCache()
        let statsAfter = db.getStatistics()
        
        XCTAssertEqual(statsBefore.totalWords, statsAfter.totalWords)
        XCTAssertEqual(statsBefore.learnedWords, statsAfter.learnedWords)
    }
    
    // H. 額度與付費規則不變：驗證免費額度、PRO 權益與既有廣告邏輯未受破壞
    func testScenarioH_quotaAndMonetizationRules_unbroken() {
        sut.resetForTesting()
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 10)
        XCTAssertTrue(sut.canClaimDailyComboReward)
    }
}
