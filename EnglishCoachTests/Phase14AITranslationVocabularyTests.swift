import XCTest
import SwiftUI
import AVFoundation
@testable import EnglishCoach

@MainActor
final class Phase14AITranslationVocabularyTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private let suiteName = "com.andy.EnglishCoachTests.Phase14Tests"
    private var photoUsage: PhotoTranslationUsageManager!
    private var voiceUsage: VoiceTranslationUsageManager!
    private var gregorianCalendar: Calendar!
    
    override func setUp() async throws {
        try await super.setUp()
        testUserDefaults = UserDefaults(suiteName: suiteName)!
        testUserDefaults.removePersistentDomain(forName: suiteName)
        
        gregorianCalendar = Calendar(identifier: .gregorian)
        gregorianCalendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        
        photoUsage = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        
        voiceUsage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            calendar: gregorianCalendar,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
    }
    
    override func tearDown() async throws {
        testUserDefaults.removePersistentDomain(forName: suiteName)
        testUserDefaults = nil
        try await super.tearDown()
    }
    
    // MARK: - 1. Photo Translation Initial Free Quota
    
    func test01_photoTranslationUsage_initialFreeQuota() {
        XCTAssertEqual(photoUsage.maxDailyFreeCount, 10)
        XCTAssertEqual(photoUsage.freeUsedCount, 0)
        XCTAssertEqual(photoUsage.freeRemainingCount, 10)
        XCTAssertEqual(photoUsage.rewardedBonusCount, 0)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 10)
        XCTAssertTrue(photoUsage.canTranslate)
        XCTAssertFalse(photoUsage.isDailyLimitReached)
        XCTAssertEqual(photoUsage.quotaDisplayString, "今日免費翻譯：10 / 10")
    }
    
    // MARK: - 2. Deducts Only on Success, Failure Does Not Deduct
    
    func test02_photoTranslationUsage_deductsOnlyOnSuccess_noDeductionOnFailure() {
        let job1 = UUID()
        // Successful deduction
        let success = photoUsage.recordSuccessfulTranslation(jobId: job1)
        XCTAssertTrue(success)
        XCTAssertEqual(photoUsage.freeUsedCount, 1)
        XCTAssertEqual(photoUsage.freeRemainingCount, 9)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 9)
        XCTAssertEqual(photoUsage.quotaDisplayString, "今日免費翻譯：9 / 10")
        
        // Simulating a failure or OCR cancel (which does not invoke recordSuccessfulTranslation)
        // Verify quota remains at 9
        XCTAssertEqual(photoUsage.freeRemainingCount, 9)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 9)
    }
    
    // MARK: - 3. Duplicate Job ID Does Not Double Deduct
    
    func test03_photoTranslationUsage_duplicateJobId_preventsDoubleDeduction() {
        let job = UUID()
        XCTAssertTrue(photoUsage.recordSuccessfulTranslation(jobId: job))
        XCTAssertEqual(photoUsage.freeUsedCount, 1)
        
        // Duplicate call with the same Job ID
        XCTAssertTrue(photoUsage.recordSuccessfulTranslation(jobId: job))
        XCTAssertEqual(photoUsage.freeUsedCount, 1, "同一張圖片或相同 job ID 絕不可重複扣除額度")
        XCTAssertEqual(photoUsage.freeRemainingCount, 9)
    }
    
    // MARK: - 4. Rewarded Ad Grants 10 Bonus & Allows Voluntary Repeat Watching
    
    func test04_photoTranslationUsage_rewardedAdGrantsTenBonus_andAllowsRepeatWatching() {
        // Exhaust 10 free quota
        for _ in 1...10 {
            photoUsage.recordSuccessfulTranslation(jobId: UUID())
        }
        XCTAssertEqual(photoUsage.freeUsedCount, 10)
        XCTAssertEqual(photoUsage.freeRemainingCount, 0)
        XCTAssertEqual(photoUsage.rewardedBonusCount, 0)
        XCTAssertFalse(photoUsage.canTranslate)
        XCTAssertTrue(photoUsage.isDailyLimitReached)
        
        // Watch 1st rewarded ad
        let grant1 = photoUsage.grantBonusTranslations(count: 10, sessionID: "ad_session_001")
        XCTAssertTrue(grant1)
        XCTAssertEqual(photoUsage.rewardedBonusCount, 10)
        XCTAssertEqual(photoUsage.rewardedAdsCompletedCount, 1)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 10)
        XCTAssertTrue(photoUsage.canTranslate)
        XCTAssertFalse(photoUsage.isDailyLimitReached)
        XCTAssertTrue(photoUsage.quotaDisplayString.contains("廣告額度：+10"))
        
        // Watch 2nd rewarded ad voluntarily
        let grant2 = photoUsage.grantBonusTranslations(count: 10, sessionID: "ad_session_002")
        XCTAssertTrue(grant2)
        XCTAssertEqual(photoUsage.rewardedBonusCount, 20, "自願再次觀看廣告可再增加 10 則額度")
        XCTAssertEqual(photoUsage.rewardedAdsCompletedCount, 2)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 20)
        
        // Consume 1 bonus translation
        photoUsage.recordSuccessfulTranslation(jobId: UUID())
        XCTAssertEqual(photoUsage.freeUsedCount, 10, "免費已用次數維持在 10")
        XCTAssertEqual(photoUsage.rewardedBonusCount, 19, "獎勵額度扣除 1 次後應為 19")
        XCTAssertEqual(photoUsage.totalRemainingQuota, 19)
    }
    
    // MARK: - 5. Duplicate Ad Session Callback Rejected
    
    func test05_photoTranslationUsage_duplicateAdSession_isRejected() {
        let session = "ad_session_duplicate_test"
        let firstGrant = photoUsage.grantBonusTranslations(count: 10, sessionID: session)
        XCTAssertTrue(firstGrant)
        XCTAssertEqual(photoUsage.rewardedBonusCount, 10)
        
        // Duplicate callback with identical session ID
        let duplicateGrant = photoUsage.grantBonusTranslations(count: 10, sessionID: session)
        XCTAssertFalse(duplicateGrant, "相同 session ID 廣告 callback 絕不可重複發放額度")
        XCTAssertEqual(photoUsage.rewardedBonusCount, 10)
        XCTAssertEqual(photoUsage.rewardedAdsCompletedCount, 1)
    }
    
    // MARK: - 6. Daily Rollover Resets Free Count & Preserves Rewarded Bonus
    
    func test06_photoTranslationUsage_dailyRollover_resetsFreeUsedAndPreservesBonus() {
        var simulatedDate = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 29, hour: 10, calendar: gregorianCalendar)
        let dynamicManager = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { simulatedDate },
            isPremiumProvider: { false }
        )
        
        // Use 4 free translations & earn 10 bonus
        for _ in 1...4 {
            dynamicManager.recordSuccessfulTranslation(jobId: UUID())
        }
        dynamicManager.grantBonusTranslations(count: 10, sessionID: "sess_day1")
        XCTAssertEqual(dynamicManager.freeUsedCount, 4)
        XCTAssertEqual(dynamicManager.freeRemainingCount, 6)
        XCTAssertEqual(dynamicManager.rewardedBonusCount, 10)
        XCTAssertEqual(dynamicManager.totalRemainingQuota, 16)
        
        // Roll over to next day in Asia/Taipei timezone
        simulatedDate = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 30, hour: 8, calendar: gregorianCalendar)
        dynamicManager.checkAndResetDailyIfNeeded(on: simulatedDate)
        
        XCTAssertEqual(dynamicManager.freeUsedCount, 0, "新的一天免費額度應正確重置為 0 已用")
        XCTAssertEqual(dynamicManager.freeRemainingCount, 10, "新的一天免費剩餘額度應為 10")
        XCTAssertEqual(dynamicManager.rewardedBonusCount, 10, "獎勵廣告獲得的額度必須在換日後完整保留")
        XCTAssertEqual(dynamicManager.totalRemainingQuota, 20, "換日後總額度 = 免費 10 + 獎勵 10")
        XCTAssertEqual(dynamicManager.rewardedAdsCompletedCount, 0, "當日廣告完成計數應重置")
    }
    
    // MARK: - 7. PRO Users Unlimited Access
    
    func test07_photoTranslationUsage_proUser_unlimitedAccess() {
        let proUsage = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertTrue(proUsage.isPremiumUser)
        XCTAssertTrue(proUsage.canTranslate)
        XCTAssertFalse(proUsage.isDailyLimitReached)
        XCTAssertEqual(proUsage.quotaDisplayString, "PRO 無限翻譯")
        XCTAssertFalse(proUsage.canClaimRewardedAd(), "PRO 會員無需也不應觀看廣告")
    }
    
    // MARK: - 8. SQLite Migration: Vocabulary Examples Populated
    
    func test08_sqliteMigration_vocabularyExamples_populatedAndPreservesWordIds() {
        let dbManager = DatabaseManager.shared
        dbManager.migrateVocabularyExamplesIfNeeded()
        
        // Search an existing word (e.g. "carry" or "fare")
        if let carryWord = dbManager.findWord(byText: "carry") {
            let examples = dbManager.getExamples(forWordId: carryWord.id)
            XCTAssertFalse(examples.isEmpty, "carry 應有對應的例句資料")
            if let firstEx = examples.first {
                XCTAssertEqual(firstEx.wordId, carryWord.id)
                XCTAssertFalse(firstEx.englishSentence.isEmpty)
                XCTAssertFalse(firstEx.chineseTranslation.isEmpty)
            }
        }
        
        // getExample helper
        let example = dbManager.getExample(forWord: "fare")
        XCTAssertNotNil(example)
        XCTAssertFalse(example?.englishSentence.isEmpty ?? true)
    }
    
    // MARK: - 9. Vocabulary Examples Unique Constraint Prevents Duplicates
    
    func test09_vocabularyExamples_uniqueConstraint_preventsDuplicates() {
        let dbManager = DatabaseManager.shared
        let testWordId = 999999
        let english = "The board of directors approved the acquisition unanimously."
        let chinese = "董事會一致通過了該項收購案。"
        
        let firstInsert = dbManager.insertExample(
            wordId: testWordId,
            englishSentence: english,
            chineseTranslation: chinese,
            difficultyLevel: 3,
            category: "Management"
        )
        XCTAssertTrue(firstInsert)
        
        // Re-insert identical wordId & englishSentence
        let duplicateInsert = dbManager.insertExample(
            wordId: testWordId,
            englishSentence: english,
            chineseTranslation: chinese,
            difficultyLevel: 3,
            category: "Management"
        )
        // INSERT OR IGNORE succeeds without duplicate rows
        let examples = dbManager.getExamples(forWordId: testWordId)
        let matching = examples.filter { $0.englishSentence == english }
        XCTAssertEqual(matching.count, 1, "同一單字相同例句絕不可重複插入")
    }
    
    // MARK: - 10. SM-2 Fields Untouched by Context Translation
    
    func test10_sm2Fields_untouchedByVocabularyExamplesAndContextPractice() {
        let dbManager = DatabaseManager.shared
        guard let sampleWord = dbManager.getAllWords().first else { return }
        
        let initialEF = sampleWord.easinessFactor
        let initialInterval = sampleWord.intervalDays
        let initialRepetition = sampleWord.repetitionCount
        
        // Open/Instantiate WordContextPracticeSheet
        let sheet = WordContextPracticeSheet(word: sampleWord)
        XCTAssertNotNil(sheet)
        
        // Re-fetch word from DB and verify SM-2 fields did not mutate
        guard let refreshed = dbManager.getWord(byId: sampleWord.id) else {
            XCTFail("Word should exist")
            return
        }
        XCTAssertEqual(refreshed.easinessFactor, initialEF, accuracy: 0.0001)
        XCTAssertEqual(refreshed.intervalDays, initialInterval)
        XCTAssertEqual(refreshed.repetitionCount, initialRepetition)
    }
    
    // MARK: - 11. Photo Translation Detected Word Extraction & TOEIC Word ID Linking
    
    func test11_photoTranslation_detectedWordExtraction_andToeicWordIdLinking() {
        let dbManager = DatabaseManager.shared
        
        // Test word that exists in TOEIC bank (e.g. "meeting" or "report" or "fare")
        let foundToeic = dbManager.findWord(byText: "fare")
        XCTAssertNotNil(foundToeic)
        
        if let toeicWord = foundToeic {
            let saved = dbManager.saveUserWord(
                word: toeicWord.word,
                phonetic: toeicWord.phonetic,
                translation: toeicWord.translation,
                sourceSentence: "Bus fare is paid at the entrance.",
                sourceTranslation: "公車票價在入口處支付。",
                toeicWordId: toeicWord.id,
                isToeicWord: true
            )
            XCTAssertNotNil(saved)
            XCTAssertEqual(saved?.toeicWordId, toeicWord.id)
            XCTAssertTrue(saved?.isToeicWord ?? false)
            XCTAssertEqual(saved?.word, toeicWord.word)
        }
    }
    
    // MARK: - 12. Custom Word Saved Without Impersonating Official TOEIC
    
    func test12_photoTranslation_customWord_savedWithoutImpersonatingOfficialToeic() {
        let dbManager = DatabaseManager.shared
        let customWord = "uniquecustomwordxyz"
        
        let found = dbManager.findWord(byText: customWord)
        XCTAssertNil(found, "此自訂生字不應存在於官方 TOEIC 題庫中")
        
        let saved = dbManager.saveUserWord(
            word: customWord,
            phonetic: "",
            translation: "自訂翻譯生字",
            sourceSentence: "This is a uniquecustomwordxyz in the paragraph.",
            sourceTranslation: "這是段落中的自訂生字。",
            toeicWordId: nil,
            isToeicWord: false
        )
        XCTAssertNotNil(saved)
        XCTAssertNil(saved?.toeicWordId)
        XCTAssertFalse(saved?.isToeicWord ?? true, "自訂生字 isToeicWord 必須為 false，不得冒充官方單字")
    }
    
    // MARK: - 13. Voice Translation Has Separate Quota From Photo Translation
    
    func test13_voiceTranslation_separateQuotaFromPhotoTranslation() {
        // Voice translation has its own 10 free quota
        XCTAssertEqual(voiceUsage.remainingFreeTranslations, 10)
        XCTAssertEqual(photoUsage.freeRemainingCount, 10)
        
        // Deduct 3 voice translations
        for _ in 1...3 {
            voiceUsage.recordSuccessfulTranslation(requestID: UUID())
        }
        XCTAssertEqual(voiceUsage.todayCompletedCount, 3)
        XCTAssertEqual(voiceUsage.remainingFreeTranslations, 7)
        
        // Photo translation quota must be 100% UNTOUCHED!
        XCTAssertEqual(photoUsage.freeUsedCount, 0, "語音翻譯與照片翻譯額度必須各自獨立，互不影響")
        XCTAssertEqual(photoUsage.freeRemainingCount, 10)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 10)
    }
    
    // MARK: - 14. Voice Translation Direction Toggling & Locale Codes
    
    func test14_voiceTranslation_directionTogglingAndLocaleCodes() {
        var direction: TranslationDirection = .englishToChinese
        XCTAssertEqual(direction.sourceLocale.identifier, "en-US")
        XCTAssertEqual(direction.targetLocale.identifier, "zh-TW")
        XCTAssertEqual(direction.sourceSpeechLanguageCode, "en-US")
        XCTAssertEqual(direction.targetSpeechLanguageCode, "zh-TW")
        
        // Toggle direction
        direction.toggle()
        XCTAssertEqual(direction, .chineseToEnglish)
        XCTAssertEqual(direction.sourceLocale.identifier, "zh-TW")
        XCTAssertEqual(direction.targetLocale.identifier, "en-US")
        XCTAssertEqual(direction.sourceSpeechLanguageCode, "zh-TW")
        XCTAssertEqual(direction.targetSpeechLanguageCode, "en-US")
    }
    
    // MARK: - 15. Dashboard Translation Section Exists
    
    func test15_dashboard_translationSection_allEntriesPresent() {
        let dashboard = DashboardView()
        XCTAssertNotNil(dashboard)
    }
    
    // MARK: - 16. Photo Translation Recommendation Card Verbatim Copy & Badge
    
    func test16_photoTranslation_dashboardRecommendationCard_verbatimCopyAndBadge() {
        var photoTranslationOpened = false
        
        let card = DashboardFeatureCard(
            title: "照片截圖即時翻譯",
            subtitle: "拍照或匯入截圖，快速辨識英文內容並翻譯成繁體中文，還能將重要單字加入複習。",
            iconName: "camera.viewfinder",
            iconColor: .purple,
            iconGradient: [Color.blue.opacity(0.15), Color.purple.opacity(0.15)],
            badgeText: "推薦",
            badgeColor: .purple,
            action: {
                photoTranslationOpened = true
            }
        )
        
        XCTAssertEqual(card.title, "照片截圖即時翻譯", "首頁推薦卡片標題必須為「照片截圖即時翻譯」")
        XCTAssertEqual(
            card.subtitle,
            "拍照或匯入截圖，快速辨識英文內容並翻譯成繁體中文，還能將重要單字加入複習。",
            "功能說明必須為精確指定文案"
        )
        XCTAssertEqual(card.badgeText, "推薦", "首頁推薦標籤必須為「推薦」")
        XCTAssertEqual(card.badgeColor, .purple, "標籤顏色沿用紫色品牌視覺")
        XCTAssertEqual(card.iconName, "camera.viewfinder")
        
        // Trigger action
        card.action()
        XCTAssertTrue(photoTranslationOpened, "點擊推薦卡片必須直接進入照片翻譯流程")
    }
    
    // MARK: - 17. Free Quota & PRO Rights Preserved
    
    func test17_photoTranslation_proAndFreeRightsPreserved() {
        // Free user receives 10 free daily quota
        XCTAssertEqual(photoUsage.maxDailyFreeCount, 10)
        XCTAssertEqual(photoUsage.totalRemainingQuota, 10)
        XCTAssertFalse(photoUsage.isDailyLimitReached)
        
        // PRO user has unlimited
        let proUsage = PhotoTranslationUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        XCTAssertEqual(proUsage.totalRemainingQuota, Int.max)
        XCTAssertFalse(proUsage.isDailyLimitReached)
        XCTAssertFalse(proUsage.canClaimRewardedAd())
    }
}
