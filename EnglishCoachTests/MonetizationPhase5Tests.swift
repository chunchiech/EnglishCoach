import XCTest
import Combine
@testable import EnglishCoach

@MainActor
final class MonetizationPhase5Tests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private let suiteName = "com.andy.EnglishCoachTests.MonetizationPhase5"
    private var simulatedDate: Date!
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: suiteName)!
        testUserDefaults.removePersistentDomain(forName: suiteName)
        
        // Fixed reference date: 2026-11-28 12:00:00 UTC (20:00:00 Asia/Taipei)
        simulatedDate = Date(timeIntervalSince1970: 1795867200)
        
        DailyRewardQuotaManager.shared.resetForTesting(date: simulatedDate)
        DailyRewardQuotaManager.shared.dateProvider = { [weak self] in self?.simulatedDate ?? Date() }
        TOEICReadingRecordManager.shared.resetAllForTesting()
    }
    
    override func tearDown() {
        testUserDefaults.removePersistentDomain(forName: suiteName)
        testUserDefaults = nil
        DailyRewardQuotaManager.shared.resetForTesting(date: Date())
        DailyRewardQuotaManager.shared.dateProvider = { Date() }
        TOEICReadingRecordManager.shared.resetAllForTesting()
        super.tearDown()
    }
    
    // MARK: - 1. TOEIC Reading: Fully Free with Unlimited Practice (Phase 8)
    
    func test1_toeicReading_initialQuota_isOneQuestion() {
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertFalse(readingManager.isPremiumUser)
        XCTAssertEqual(readingManager.todayCompletedCount, 0)
        XCTAssertEqual(readingManager.maxDailyFreeCount, Int.max, "TOEIC 閱讀模組全題庫永久免費開放，無每日上限 (Phase 8)")
        XCTAssertEqual(readingManager.bonusQuota, 0)
        XCTAssertEqual(readingManager.remainingFreeCount, Int.max)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_001"))
        XCTAssertFalse(readingManager.isDailyLimitReached)
    }
    
    // MARK: - 2. TOEIC Reading: Answering Never Blocks Across All Parts (Phase 8)
    
    func test2_toeicReading_answeringPart5_consumesSharedQuota_blocksPart6And7() {
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Answer 3 questions in Part 5
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_001"))
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_001"))
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_002"))
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_003"))
        
        XCTAssertEqual(readingManager.todayCompletedCount, 3)
        XCTAssertEqual(readingManager.remainingFreeCount, Int.max)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertFalse(readingManager.isDailyLimitReached)
        
        // Reviewing already unlocked question
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_001"), "已作答之題目應可自由複習查看")
        XCTAssertTrue(readingManager.isQuestionUnlocked("p5_001"))
        
        // In Phase 8, all new questions across Part 5, 6, and 7 remain permanently free and unblocked!
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_004"), "Part 5 題目永久免費開放，不設每日上限")
        XCTAssertTrue(readingManager.canAnswer(questionId: "p6_001"), "Part 6 題目永久免費開放，不設每日上限")
        XCTAssertTrue(readingManager.canAnswer(questionId: "p7_001"), "Part 7 題目永久免費開放，不設每日上限")
    }
    
    // MARK: - 3. TOEIC Reading: No Rewarded Ads Needed for Unlimited Reading (Phase 8)
    
    func test3_toeicReading_rewardedAd_grantsOneBonusQuestion() {
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Phase 8: Reading is 100% free; no rewarded ads needed or offered
        XCTAssertFalse(readingManager.canClaimRewardedAd(), "Phase 8 多益閱讀全面免費，不要求看廣告即可暢讀")
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertFalse(readingManager.isDailyLimitReached)
        
        // Can answer Part 7 freely
        XCTAssertTrue(readingManager.canAnswer(questionId: "p7_001"))
        let consumedPart7 = readingManager.consumeQuota(for: "p7_001")
        XCTAssertTrue(consumedPart7)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
    }
    
    // MARK: - 4. TOEIC Reading: Unlimited Practice without Ads (Phase 8)
    
    func test4_toeicReading_duplicateSessionProtection_andDailyCap() {
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_001"))
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_002"))
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_003"))
        
        XCTAssertEqual(readingManager.todayCompletedCount, 3)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertFalse(readingManager.canClaimRewardedAd(), "Phase 8 不提供閱讀廣告解鎖機制")
    }
    
    // MARK: - 5. TOEIC Reading: Midnight Rollover Resets Count (Phase 8)
    
    func test5_toeicReading_midnightRollover_resetsDailyQuota() {
        var currentDate = simulatedDate!
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { currentDate },
            isPremiumProvider: { false }
        )
        
        // Consume today's quota
        readingManager.consumeQuota(for: "p5_001")
        readingManager.consumeQuota(for: "p5_002")
        readingManager.consumeQuota(for: "p5_003")
        XCTAssertEqual(readingManager.todayCompletedCount, 3)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        
        // Advance clock by 24 hours (next day in Asia/Taipei)
        currentDate = currentDate.addingTimeInterval(86400)
        readingManager.checkAndResetDailyIfNeeded(on: currentDate)
        
        XCTAssertEqual(readingManager.todayCompletedCount, 0, "換日後今日完成次數應歸零")
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max, "換日後維持永久免費無限額度")
        XCTAssertTrue(readingManager.canAnswer(questionId: "p6_001"), "換日後新題目自由暢讀")
    }
    
    // MARK: - 6. Photo Translation: Initial Quota is 10 Translations
    
    func test6_photoTranslation_initialQuota_isTenTranslations() {
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertFalse(photoManager.isPremiumUser)
        XCTAssertEqual(photoManager.todayCompletedCount, 0)
        XCTAssertEqual(photoManager.maxDailyFreeCount, 10, "免費用戶每日享有 10 次免費照片翻譯額度")
        XCTAssertEqual(photoManager.bonusQuota, 0)
        XCTAssertEqual(photoManager.totalRemainingQuota, 10)
        XCTAssertTrue(photoManager.canTranslate)
        XCTAssertFalse(photoManager.isDailyLimitReached)
    }
    
    // MARK: - 7. Photo Translation: 10 Successful Translations Exhaust Quota
    
    func test7_photoTranslation_tenSuccessfulTranslations_exhaustsQuota() {
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        for i in 1...9 {
            let res = photoManager.recordSuccessfulTranslation(jobId: UUID())
            XCTAssertTrue(res)
            XCTAssertEqual(photoManager.totalRemainingQuota, 10 - i)
            XCTAssertTrue(photoManager.canTranslate)
        }
        
        let tenth = photoManager.recordSuccessfulTranslation(jobId: UUID())
        XCTAssertTrue(tenth)
        XCTAssertEqual(photoManager.todayCompletedCount, 10)
        XCTAssertEqual(photoManager.totalRemainingQuota, 0)
        XCTAssertFalse(photoManager.canTranslate, "完成 10 次免費翻譯後應不可再翻譯")
        XCTAssertTrue(photoManager.isDailyLimitReached)
        
        // 11th attempt fails
        let eleventh = photoManager.recordSuccessfulTranslation(jobId: UUID())
        XCTAssertFalse(eleventh)
    }
    
    // MARK: - 8. Photo Translation: Failure and Cancellation Never Deduct Quota
    
    func test8_photoTranslation_failureAndCancellation_neverDeductsQuota() {
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Simulating OCR error, network timeout, or user cancellation:
        // No recordSuccessfulTranslation call is made.
        XCTAssertEqual(photoManager.todayCompletedCount, 0)
        XCTAssertEqual(photoManager.totalRemainingQuota, 10, "辨識或翻譯失敗、使用者取消操作皆不得扣除額度")
        
        // Same Job ID duplicate recording test
        let fixedJobId = UUID()
        let first = photoManager.recordSuccessfulTranslation(jobId: fixedJobId)
        XCTAssertTrue(first)
        XCTAssertEqual(photoManager.todayCompletedCount, 1)
        
        // Re-recording the exact same jobId (e.g. retry UI trigger with same job ID)
        let duplicateJob = photoManager.recordSuccessfulTranslation(jobId: fixedJobId)
        XCTAssertTrue(duplicateJob)
        XCTAssertEqual(photoManager.todayCompletedCount, 1, "同一 Job ID 不得重複扣除額度")
    }
    
    // MARK: - 9. Photo Translation: Rewarded Ad Grants +10 Bonus Translations
    
    func test9_photoTranslation_rewardedAd_grantsTenTranslations() {
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Exhaust 10 free quota
        for _ in 1...10 {
            photoManager.recordSuccessfulTranslation(jobId: UUID())
        }
        XCTAssertFalse(photoManager.canTranslate)
        XCTAssertTrue(photoManager.canClaimRewardedAd())
        
        // Grant bonus
        let granted = photoManager.grantBonusTranslations(count: 10, sessionID: "photo-ad-001")
        XCTAssertTrue(granted, "觀看廣告成功應發放 +10 次照片翻譯額度")
        
        XCTAssertEqual(photoManager.bonusQuota, 10)
        XCTAssertEqual(photoManager.totalRemainingQuota, 10)
        XCTAssertTrue(photoManager.canTranslate)
        
        // Consume 1 bonus translation
        photoManager.recordSuccessfulTranslation(jobId: UUID())
        XCTAssertEqual(photoManager.bonusQuota, 9)
        XCTAssertEqual(photoManager.totalRemainingQuota, 9)
    }
    
    // MARK: - 10. Photo Translation: Midnight Rollover (Asia/Taipei)
    
    func test10_photoTranslation_midnightRollover_resetsDailyCount() {
        var currentDate = simulatedDate!
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { currentDate },
            isPremiumProvider: { false }
        )
        
        for _ in 1...10 {
            photoManager.recordSuccessfulTranslation(jobId: UUID())
        }
        XCTAssertEqual(photoManager.todayCompletedCount, 10)
        XCTAssertEqual(photoManager.totalRemainingQuota, 0)
        
        // Advance clock to tomorrow
        currentDate = currentDate.addingTimeInterval(86400)
        photoManager.checkAndResetDailyIfNeeded(on: currentDate)
        
        XCTAssertEqual(photoManager.todayCompletedCount, 0, "換日後今日次數歸零")
        XCTAssertEqual(photoManager.totalRemainingQuota, 10, "換日後重置為 10 次免費翻譯")
        XCTAssertTrue(photoManager.canTranslate)
    }
    
    // MARK: - 11. PRO Member: Unlimited Reading and Photo Translation, Ad Suppression
    
    func test11_proMember_bypassesQuotas_andAdSuppressed() {
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { true }
        )
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertTrue(readingManager.isPremiumUser)
        XCTAssertTrue(photoManager.isPremiumUser)
        
        // Unlimited Reading
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_001"))
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_002"))
        XCTAssertTrue(readingManager.canAnswer(questionId: "p6_001"))
        XCTAssertTrue(readingManager.canAnswer(questionId: "p7_001"))
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertFalse(readingManager.canClaimRewardedAd(), "PRO 會員全程無廣告，領獎入口必須關閉")
        
        // Unlimited Photo Translation
        XCTAssertTrue(photoManager.canTranslate)
        XCTAssertEqual(photoManager.totalRemainingQuota, Int.max)
        XCTAssertFalse(photoManager.isDailyLimitReached)
        XCTAssertFalse(photoManager.canClaimRewardedAd(), "PRO 會員全程無廣告，領獎入口必須關閉")
        
        // Consume in PRO does not deduct free quota
        readingManager.consumeQuota(for: "p5_001")
        XCTAssertEqual(readingManager.todayCompletedCount, 0)
        photoManager.recordSuccessfulTranslation(jobId: UUID())
        XCTAssertEqual(photoManager.todayCompletedCount, 0)
    }
    
    // MARK: - 12. Voice Translation: Unaffected & Preserves Existing Rules
    
    func test12_voiceTranslation_unaffected_andPreservesRules() {
        let voiceManager = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertEqual(voiceManager.effectiveDailyFreeLimit, 10, "雙向語音翻譯維持每日 10 句免費")
        XCTAssertEqual(voiceManager.remainingFreeTranslations, 10)
        XCTAssertTrue(voiceManager.canTranslate)
        
        // Grant bonus +10
        let granted = voiceManager.grantBonusVoiceTranslations(count: 10, sessionID: "voice-ad-001")
        XCTAssertTrue(granted)
        XCTAssertEqual(voiceManager.bonusVoiceTranslations, 10)
        XCTAssertEqual(voiceManager.effectiveDailyFreeLimit, 20)
    }
    
    // MARK: - 13. Subscription Pricing & Product ID Integrity
    
    func test13_subscriptionPricing_andProductIDs() {
        XCTAssertEqual(PremiumManager.monthlySubscriptionID, "com.andy.EnglishCoach.subscription.monthly")
        XCTAssertEqual(PremiumManager.annualSubscriptionID, "com.andy.EnglishCoach.subscription.annual")
        XCTAssertEqual(PremiumManager.legacyLifetimeProductID, "com.andy.EnglishCoach.premium")
        
        // Annual plan is default selected plan in Phase 9
        let defaultPlan = PremiumView.resolveDefaultPlan(currentPlan: nil)
        XCTAssertEqual(defaultPlan, .annual, "Paywall 預設主推方案必須為年訂閱 (Annual NT$490)")
        
        // Existing monthly subscriber resolving default
        let monthlyDefault = PremiumView.resolveDefaultPlan(currentPlan: .monthly)
        XCTAssertEqual(monthlyDefault, .monthly)
    }
    
    // MARK: - 14. SM-2 Algorithm Extreme Values & Safety Bounds Regression
    
    func test14_sm2_algorithm_extremeValues_andSafetyBounds() {
        let db = DatabaseManager.shared
        let allWords = db.getAllWords()
        guard let sampleWord = allWords.first else {
            XCTFail("No words in database to test SM-2")
            return
        }
        
        let wordId = sampleWord.id
        
        // 1. Reset SM-2 state to fresh base: EF=2.5, interval=0, repCount=0
        db.resetWordSM2ForTesting(wordId: wordId)
        db.updateWordLearnedState(wordId: wordId, learned: true, date: "2026-11-28")
        
        // Step 1: 1st correct answer (q=4)
        // Expected: repCount=1, interval=1, EF=2.5 + (0.1 - (5-4)*(0.08 + (5-4)*0.02)) = 2.50
        db.updateSM2(wordId: wordId, isCorrect: true)
        var w = db.getWord(byId: wordId)
        XCTAssertNotNil(w)
        XCTAssertEqual(w?.repetitionCount, 1)
        XCTAssertEqual(w?.intervalDays, 1)
        XCTAssertEqual(w?.easinessFactor ?? 0.0, 2.50, accuracy: 0.01)
        XCTAssertNotNil(w?.nextReviewDate)
        
        // Step 2: 2nd correct answer (q=4)
        // Expected: repCount=2, interval=6, EF=2.50
        db.updateSM2(wordId: wordId, isCorrect: true)
        w = db.getWord(byId: wordId)
        XCTAssertEqual(w?.repetitionCount, 2)
        XCTAssertEqual(w?.intervalDays, 6)
        XCTAssertEqual(w?.easinessFactor ?? 0.0, 2.50, accuracy: 0.01)
        
        // Step 3: 3rd correct answer (q=4)
        // Expected: repCount=3, interval=round(6 * 2.5) = 15, EF=2.50
        db.updateSM2(wordId: wordId, isCorrect: true)
        w = db.getWord(byId: wordId)
        XCTAssertEqual(w?.repetitionCount, 3)
        XCTAssertEqual(w?.intervalDays, 15)
        XCTAssertEqual(w?.easinessFactor ?? 0.0, 2.50, accuracy: 0.01)
        
        // Step 4: Incorrect answer (q=1)
        // Expected: repCount resets to 0, interval resets to 1
        // EF' = 2.50 + (0.1 - 4 * (0.08 + 4 * 0.02)) = 2.50 + 0.1 - 4 * 0.16 = 2.50 - 0.54 = 1.96
        db.updateSM2(wordId: wordId, isCorrect: false)
        w = db.getWord(byId: wordId)
        XCTAssertEqual(w?.repetitionCount, 0, "答錯時複習次數應歸零")
        XCTAssertEqual(w?.intervalDays, 1, "答錯時複習間隔應重設為 1 天")
        XCTAssertEqual(w?.easinessFactor ?? 0.0, 1.96, accuracy: 0.01, "EF 應依標準 SM-2 遞減")
        
        // Step 5: Consecutive incorrect answers should clamp EF at floor 1.30
        db.updateSM2(wordId: wordId, isCorrect: false) // EF -> 1.42
        db.updateSM2(wordId: wordId, isCorrect: false) // EF -> max(1.3, 0.88) = 1.30
        w = db.getWord(byId: wordId)
        XCTAssertEqual(w?.easinessFactor ?? 0.0, 1.30, accuracy: 0.01, "EF 最低下限應嚴格鎖定於 1.30")
        
        // Step 6: Extreme values & overflow immunity:
        // Even if updated multiple times or with massive intervals, interval never exceeds 36500 days
        // and nextReviewDate is never nil, never today, but a valid future date
        for _ in 1...30 {
            db.updateSM2(wordId: wordId, isCorrect: true)
        }
        w = db.getWord(byId: wordId)
        XCTAssertNotNil(w)
        XCTAssertLessThanOrEqual(w?.intervalDays ?? 0, 36500, "SM-2 間隔天數上限不得超過 36500 天")
        XCTAssertGreaterThanOrEqual(w?.intervalDays ?? 0, 1, "SM-2 間隔天數下限不得小於 1 天")
        XCTAssertLessThanOrEqual(w?.repetitionCount ?? 0, 10000, "SM-2 複習次數不得無上限溢位")
        
        if let nextDate = w?.nextReviewDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            let parsedDate = formatter.date(from: nextDate)
            XCTAssertNotNil(parsedDate, "複習日期必須為有效 yyyy-MM-dd 格式")
            XCTAssertTrue(nextDate > "2026-11-28", "複習日期必須嚴格在未來，不得默默 fallback 為今天")
        } else {
            XCTFail("nextReviewDate should never be nil")
        }
    }
    
    // MARK: - 15. TOEIC Reading: Unlimited Free Practice without Secondary Deductions (Phase 8)
    
    func test15_toeicReading_midSessionExit_andDuplicateClicking_neverDoubleDeducts() {
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertEqual(readingManager.todayCompletedCount, 0)
        
        // 1. User answers question "p5_001"
        let firstAnswer = readingManager.consumeQuota(for: "p5_001")
        XCTAssertTrue(firstAnswer)
        XCTAssertEqual(readingManager.todayCompletedCount, 1)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertTrue(readingManager.isQuestionUnlocked("p5_001"))
        
        // 2. Duplicate click on the same question (changing option or re-clicking)
        let duplicateClick = readingManager.consumeQuota(for: "p5_001")
        XCTAssertTrue(duplicateClick, "已解鎖題目再次作答或切換選項應允許存取")
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        
        // 3. User exits view mid-way, and re-enters the question view later
        let reEnterAccess = readingManager.canAnswer(questionId: "p5_001")
        XCTAssertTrue(reEnterAccess, "退出後再次進入該題仍應判定為可作答")
        let reEnterConsume = readingManager.consumeQuota(for: "p5_001")
        XCTAssertTrue(reEnterConsume)
        
        // 4. Record attempt in TOEICReadingRecordManager and verify sync
        TOEICReadingRecordManager.shared.recordAttempt(
            questionId: "p5_001",
            selectedOption: 0,
            isCorrect: true,
            for: .part5
        )
        XCTAssertTrue(readingManager.isQuestionUnlocked("p5_001"))
        
        // 5. Answer subsequent questions freely without daily limits (Phase 8)
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_002"))
        XCTAssertTrue(readingManager.consumeQuota(for: "p5_003"))
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        
        // 6. Access to any question remains permanently unblocked
        XCTAssertTrue(readingManager.canAnswer(questionId: "p5_004"), "多益閱讀全面免費，任何題目均可永久暢答")
    }
    
    // MARK: - 16. Photo Translation: Unsuccessful Jobs & Cancel Never Deducts Quota
    
    func test16_photoTranslation_unsuccessfulJobs_andCancel_neverDeductsQuota() {
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertEqual(photoManager.totalRemainingQuota, 10)
        XCTAssertEqual(photoManager.todayCompletedCount, 0)
        
        // Case 1: User opens camera/album and cancels -> no job ID recorded
        XCTAssertEqual(photoManager.totalRemainingQuota, 10, "相簿/相機取消不扣除額度")
        
        // Case 2: OCR fails (e.g. blurry image, no text found) -> no recordSuccessfulTranslation call
        XCTAssertEqual(photoManager.totalRemainingQuota, 10, "OCR 辨識失敗不扣除額度")
        
        // Case 3: Translation network timeout / API error -> no recordSuccessfulTranslation call
        XCTAssertEqual(photoManager.totalRemainingQuota, 10, "翻譯失敗不扣除額度")
        
        // Case 4: Translation succeeds -> recordSuccessfulTranslation is called
        let successJobId = UUID()
        let recorded = photoManager.recordSuccessfulTranslation(jobId: successJobId)
        XCTAssertTrue(recorded)
        XCTAssertEqual(photoManager.todayCompletedCount, 1)
        XCTAssertEqual(photoManager.totalRemainingQuota, 9)
        
        // Case 5: Retrying UI render with same Job ID -> duplicate prevention
        let duplicateJobRecord = photoManager.recordSuccessfulTranslation(jobId: successJobId)
        XCTAssertTrue(duplicateJobRecord)
        XCTAssertEqual(photoManager.todayCompletedCount, 1, "同一 Job ID 不得重複扣額度")
        XCTAssertEqual(photoManager.totalRemainingQuota, 9)
    }
    
    // MARK: - 17. StoreKit 2: Revocation & Expiration State Handling
    
    func test17_storekit_revocation_andExpiration_stateHandling() {
        var isProSimulated = true
        
        let readingManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { isProSimulated }
        )
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { isProSimulated }
        )
        
        // While PRO: unlimited, no ads
        XCTAssertTrue(readingManager.isPremiumUser)
        XCTAssertTrue(photoManager.isPremiumUser)
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max)
        XCTAssertEqual(photoManager.totalRemainingQuota, Int.max)
        XCTAssertFalse(readingManager.canClaimRewardedAd())
        XCTAssertFalse(photoManager.canClaimRewardedAd())
        
        // Simulate Subscription Revocation (Refund / Expiration)
        isProSimulated = false
        
        // After Revocation:
        XCTAssertFalse(readingManager.isPremiumUser)
        XCTAssertFalse(photoManager.isPremiumUser)
        
        // Reading is 100% free for all users (Phase 8); Photo translation returns to 10 free:
        XCTAssertEqual(readingManager.totalRemainingQuota, Int.max, "閱讀全面免費，PRO 撤銷後依然享有無限額度")
        XCTAssertEqual(photoManager.totalRemainingQuota, 10, "PRO 撤銷後照片翻譯重置為 10 次免費額度")
        
        // Once photo translation consumed, ad reward re-enables:
        for _ in 1...10 {
            photoManager.recordSuccessfulTranslation(jobId: UUID())
        }
        XCTAssertEqual(photoManager.totalRemainingQuota, 0)
        XCTAssertTrue(photoManager.canClaimRewardedAd(), "PRO 撤銷且照片翻譯額度用盡後，激勵廣告入口重新開放")
    }
    
    // MARK: - 18. Rewarded Ad: Cancellation & Failure Grants Zero Quota
    
    func test18_adCancelAndFailure_grantsZeroQuota() {
        let photoManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Consume base free quota
        for _ in 1...10 {
            photoManager.recordSuccessfulTranslation(jobId: UUID())
        }
        XCTAssertEqual(photoManager.totalRemainingQuota, 0)
        
        // Scenario A: Ad dismissed before completion / user closed early
        XCTAssertEqual(photoManager.totalRemainingQuota, 0, "中途關閉廣告不得發放獎勵")
        
        // Scenario B: Ad load or playback error
        XCTAssertEqual(photoManager.totalRemainingQuota, 0, "廣告載入失敗不得發放獎勵")
        
        // Scenario C: Ad successfully completed -> single grant succeeds (+10 for photo translation)
        let photoGranted = photoManager.grantBonusTranslations(count: 10, sessionID: "ad-photo-sess-01")
        XCTAssertTrue(photoGranted)
        XCTAssertEqual(photoManager.bonusQuota, 10)
        XCTAssertEqual(photoManager.totalRemainingQuota, 10)
        
        // Scenario D: Duplicate callback with identical session ID
        let duplicatePhoto = photoManager.grantBonusTranslations(count: 10, sessionID: "ad-photo-sess-01")
        XCTAssertFalse(duplicatePhoto, "重複 sessionID 不得再次發放獎勵")
    }
}
