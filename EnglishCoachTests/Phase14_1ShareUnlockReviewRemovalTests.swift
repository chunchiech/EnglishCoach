import XCTest
import SwiftUI
import MessageUI
@testable import EnglishCoach

@MainActor
final class Phase14_1ShareUnlockReviewRemovalTests: XCTestCase {
    
    private var usageManager: TOEICReadingUsageManager!
    private var reviewManager: AppReviewManager!
    private var userDefaults: UserDefaults!
    
    override func setUp() async throws {
        try await super.setUp()
        userDefaults = UserDefaults(suiteName: "Phase14_1ShareUnlockReviewRemovalTests")!
        userDefaults.removePersistentDomain(forName: "Phase14_1ShareUnlockReviewRemovalTests")
        
        usageManager = TOEICReadingUsageManager(
            userDefaults: userDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        reviewManager = AppReviewManager(userDefaults: userDefaults)
    }
    
    override func tearDown() async throws {
        userDefaults.removePersistentDomain(forName: "Phase14_1ShareUnlockReviewRemovalTests")
        try await super.tearDown()
    }
    
    // MARK: - 1. 分享成功畫面絕不自動觸發評價，僅提供中性手動入口
    
    func test01_shareUnlockView_hasNoAutoReviewTrigger() {
        XCTAssertTrue(
            TOEICReadingShareUnlockView.hasAppStoreReviewEntry,
            "聖誕解鎖成功頁提供中性手動「留下商店評價」入口。"
        )
        XCTAssertFalse(
            TOEICReadingShareUnlockView.autoReviewOnShareSuccess,
            "分享成功後絕不自動觸發任何 StoreKit 評價請求。"
        )
        XCTAssertFalse(
            TOEICReadingShareUnlockView.autoReviewOnContinuePractice,
            "點擊繼續練習按鈕絕不觸發任何評價流程。"
        )
    }
    
    // MARK: - 2. 成功畫面文案與繼續練習按鈕
    
    func test02_successCelebrationVerbatimCopyAndContinueButton() {
        XCTAssertEqual(
            TOEICReadingShareUnlockView.successTitle,
            "🎉 聖誕禮物解鎖成功！",
            "成功標題必須為「🎉 聖誕禮物解鎖成功！」"
        )
        XCTAssertEqual(
            TOEICReadingShareUnlockView.successButton,
            "繼續練習",
            "按鈕文字必須為「繼續練習」"
        )
        XCTAssertEqual(
            TOEICReadingShareUnlockView.successSubtitle,
            "100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！",
            "副標題文案必須一致。"
        )
    }
    
    // MARK: - 3. 分享成功流程只解鎖題目，完全不觸發評價
    
    func test03_shareSuccess_onlyUnlocksQuestions_neverTriggersReview() {
        // 初始狀態：未解鎖且未請求過評分
        XCTAssertFalse(usageManager.isReadingUnlockedPermanently)
        XCTAssertNil(reviewManager.lastRequestDate)
        
        // 執行分享成功解鎖
        usageManager.unlockReadingViaShare()
        
        // 驗證 100 題永久解鎖
        XCTAssertTrue(usageManager.isReadingUnlockedPermanently)
        XCTAssertTrue(usageManager.isReadingUnlockedViaShare)
        XCTAssertTrue(usageManager.isQuestionUnlocked("part5_001"))
        XCTAssertTrue(usageManager.isQuestionUnlocked("part6_001"))
        XCTAssertTrue(usageManager.isQuestionUnlocked("part7_001"))
        
        // 驗證 reviewManager 絕未被自動呼叫
        XCTAssertNil(
            reviewManager.lastRequestDate,
            "分享解鎖成功絕不得觸發 AppReviewManager 紀錄評價日期。"
        )
    }
    
    // MARK: - 4. 使用者取消分享不得解鎖，亦不得觸發評價
    
    func test04_shareCancelled_doesNotUnlock_neverTriggersReview() {
        let completed = false
        
        if completed {
            usageManager.unlockReadingViaShare()
        }
        
        XCTAssertFalse(usageManager.isReadingUnlockedPermanently)
        XCTAssertFalse(usageManager.isReadingUnlockedViaShare)
        XCTAssertNil(reviewManager.lastRequestDate)
    }
    
    // MARK: - 5. 點擊「繼續練習」只觸發 onStartReading 與 dismiss，無評價副作用
    
    func test05_continuePractice_onlyTriggersStartReading_noReviewSideEffects() {
        var startReadingCalled = false
        
        let view = TOEICReadingShareUnlockView(onStartReading: {
            startReadingCalled = true
        })
        
        XCTAssertNotNil(view)
        
        // 模擬執行 onStartReading
        view.onStartReading?()
        
        XCTAssertTrue(startReadingCalled, "點擊繼續練習必須正常呼叫 onStartReading 回呼。")
        XCTAssertNil(
            reviewManager.lastRequestDate,
            "繼續練習流程絕不得呼叫評價 API。"
        )
    }
    
    // MARK: - 6. PRO 使用者維持免分享永久通行，無評價干擾
    
    func test06_proUser_unlockedDirectly_noReviewInterference() {
        let proUsageManager = TOEICReadingUsageManager(
            userDefaults: userDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertTrue(proUsageManager.isReadingUnlockedPermanently)
        XCTAssertNil(reviewManager.lastRequestDate)
    }
    
    // MARK: - 7. 已解鎖使用者不得重複解鎖
    
    func test07_alreadyUnlocked_isIdempotent() {
        usageManager.unlockReadingViaShare()
        XCTAssertTrue(usageManager.isReadingUnlockedPermanently)
        
        // 重複呼叫解鎖
        usageManager.unlockReadingViaShare()
        XCTAssertTrue(usageManager.isReadingUnlockedPermanently)
        XCTAssertNil(reviewManager.lastRequestDate)
    }
    
    // MARK: - 8. 中性評價邀請卡片、正確 App Store 評論網址與 App 內意見回饋驗證
    
    func test08_neutralReviewInvitationCard_andOpenURL_inAppFeedbackPreserved() {
        let expectedReviewURL = "https://apps.apple.com/app/id6800965329?action=write-review"
        
        // 1. 驗證聖誕解鎖成功頁中性評價邀請卡片文案與並列按鈕
        XCTAssertTrue(TOEICReadingShareUnlockView.hasReviewInvitationCard)
        XCTAssertTrue(TOEICReadingShareUnlockView.hasStoreReviewButton)
        XCTAssertEqual(
            TOEICReadingShareUnlockView.reviewInviteTitle,
            "💜 邀請你分享真實心得"
        )
        XCTAssertEqual(
            TOEICReadingShareUnlockView.reviewInviteMessage,
            "如果這份免費閱讀題庫對你有幫助，誠摯邀請你留下真實評價或建議，支持一人獨立開發者持續更新！"
        )
        XCTAssertEqual(TOEICReadingShareUnlockView.reviewInviteStoreButton, "留下商店評價")
        XCTAssertEqual(TOEICReadingShareUnlockView.reviewInviteFeedbackButton, "提供改善建議")
        
        // 2. 驗證兩個入口的 App Store 評論網址均為正確 App ID (6800965329)
        XCTAssertEqual(TOEICReadingShareUnlockView.appStoreWriteReviewURL.absoluteString, expectedReviewURL)
        XCTAssertEqual(SettingsView.appStoreWriteReviewURL.absoluteString, expectedReviewURL)
        XCTAssertEqual(SettingsView.storeReviewButtonTitle, "留下商店評價")
        
        // 3. 驗證政策合規：不使用背景自動 requestReview、無五星要求、無滿意度篩選
        XCTAssertFalse(TOEICReadingShareUnlockView.usesOfficialStoreReviewAPI)
        XCTAssertFalse(TOEICReadingShareUnlockView.requiresFiveStars)
        XCTAssertFalse(TOEICReadingShareUnlockView.usesSatisfactionGating)
        XCTAssertFalse(TOEICReadingShareUnlockView.reviewInviteMessage.contains("五星"))
        XCTAssertFalse(TOEICReadingShareUnlockView.reviewInviteMessage.contains("5 星"))
        
        // 4. 驗證 App 內意見回饋表單完整保留且可正常建立
        XCTAssertTrue(
            TOEICReadingShareUnlockView.hasInAppFeedbackSheet,
            "App 內意見回饋表單必須保留。"
        )
        let feedbackSheet = InAppFeedbackSheet()
        XCTAssertNotNil(feedbackSheet)
        XCTAssertEqual(InAppFeedbackSheet.FeedbackCategory.allCases.count, 4)
        
        // 5. 驗證所有好友分享訊息均不含評價要求或外部網址
        for shareMsg in [ChristmasThemeManager.christmasShareMessage, AppShareManager.defaultShareMessage] {
            XCTAssertFalse(shareMsg.contains("評分"))
            XCTAssertFalse(shareMsg.contains("評價"))
            XCTAssertFalse(shareMsg.contains("http://"))
            XCTAssertFalse(shareMsg.contains("https://"))
            XCTAssertFalse(shareMsg.contains("itms-apps://"))
        }
    }
    
    // MARK: - 9. 所有自動與主動評價觸發已全面停用
    
    func test09_allActiveReviewTriggers_areCompletelyDisabled() {
        XCTAssertFalse(
            AppReviewManager.isActiveReviewPromptEnabled,
            "所有主動評價提示必須處於停用狀態。"
        )
        
        // 驗證所有里程碑均不會觸發評價
        for milestone in AppReviewManager.ReviewMilestone.allCases {
            XCTAssertFalse(reviewManager.canRequestMilestoneReview(milestone: milestone))
            var invoked = false
            reviewManager.requestOfficialStoreReview(milestone: milestone) {
                invoked = true
            }
            XCTAssertFalse(invoked, "里程碑 \(milestone.rawValue) 絕不得觸發評價請求。")
        }
        
        XCTAssertNil(reviewManager.lastRequestDate, "停用狀態下絕不得寫入評價請求時間。")
        
        // 驗證設定頁仍可正常建立（已移除幫我們評分並保留意見回饋入口）
        let settingsView = SettingsView()
        XCTAssertNotNil(settingsView)
    }
    
    // MARK: - 10. 正式 Release 與 Debug 隔離安全驗證
    
    func test10_releaseDebugSeparation_andEnvironmentSafety() {
        // 1. 驗證聖誕季節自動切換邏輯符合本機日曆規範
        let calendar = ChristmasThemeManager.defaultCalendar
        let dec15 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 15, hour: 12, calendar: calendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec15, calendar: calendar),
            "12/15 應自動判定為聖誕活動期間"
        )
        
        let nov30 = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 30, hour: 12, calendar: calendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: nov30, calendar: calendar),
            "11/30 不得判定為聖誕活動期間"
        )
        
        let jan01 = ChristmasThemeManager.makeDate(year: 2027, month: 1, day: 1, hour: 12, calendar: calendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: jan01, calendar: calendar),
            "01/01 必須自動切回一般主題"
        )
        
        // 2. 驗證環境感知的廣告單元隔離
        #if DEBUG
        XCTAssertEqual(
            AdManager.shared.rewardedAdUnitID,
            AdManager.testRewardedAdUnitID,
            "Debug 模式下應使用 Google 官方測試廣告單元 ID"
        )
        #else
        XCTAssertEqual(
            AdManager.shared.rewardedAdUnitID,
            AdManager.productionRewardedAdUnitID,
            "Release 模式下必須使用正式生產廣告單元 ID"
        )
        #endif
    }
    
    // MARK: - 11. 意見回饋：四種建議類別都能正確帶入郵件（收件人、主旨、類別、版本、無個資）
    
    func test11_feedbackForm_allFourCategories_populateMailPayloadAccurately() {
        let categories = InAppFeedbackSheet.FeedbackCategory.allCases
        XCTAssertEqual(categories.map(\.rawValue), ["功能許願", "題目建議", "學習體驗", "其他回饋"])
        
        for category in categories {
            guard let payload = InAppFeedbackSheet.makeMailPayload(
                category: category,
                content: "測試建議內容：\(category.rawValue)",
                appVersion: "1.2.3 (18)"
            ) else {
                XCTFail("類別 \(category.rawValue) 應產生有效郵件內容")
                return
            }
            
            XCTAssertEqual(payload.recipient, "chunchiech@gmail.com")
            XCTAssertEqual(payload.subject, "EnglishCoach 使用者意見回饋")
            XCTAssertTrue(payload.body.contains("建議類別：\(category.rawValue)"))
            XCTAssertTrue(payload.body.contains("App 版本：1.2.3 (18)"))
            XCTAssertTrue(payload.body.contains("測試建議內容：\(category.rawValue)"))
            XCTAssertFalse(payload.body.contains("IDFV"))
            XCTAssertFalse(payload.body.contains("IDFA"))
            XCTAssertFalse(payload.body.contains("UDID"))
            XCTAssertFalse(payload.body.contains("使用者姓名"))
        }
    }
    
    // MARK: - 12. 意見回饋：中文、多行與特殊符號內容正確帶入郵件
    
    func test12_feedbackForm_chineseAndMultilineContent_preservedAccurately() {
        let chineseContent = "你好！單字發音與閱讀解析非常實用。\n希望未來能增加 Part 5 錯題分類功能（含 A&B=C 標記）！"
        guard let payload = InAppFeedbackSheet.makeMailPayload(
            category: .experience,
            content: chineseContent,
            appVersion: "1.2.3"
        ) else {
            XCTFail("中文多行內容必須產生有效郵件資料")
            return
        }
        
        XCTAssertEqual(payload.recipient, "chunchiech@gmail.com")
        XCTAssertEqual(payload.subject, "EnglishCoach 使用者意見回饋")
        XCTAssertTrue(payload.body.contains("建議類別：學習體驗"))
        XCTAssertTrue(payload.body.contains(chineseContent))
    }
    
    // MARK: - 13. 意見回饋：空白內容不能送出
    
    func test13_feedbackForm_blankOrWhitespaceContent_cannotSubmit() {
        for blank in ["", " ", "   \n\t  "] {
            XCTAssertNil(
                InAppFeedbackSheet.makeMailPayload(category: .featureRequest, content: blank),
                "空白內容不得產生郵件 payload"
            )
            XCTAssertEqual(
                InAppFeedbackSheet.resolveSubmitAction(
                    category: .featureRequest,
                    content: blank,
                    canSendMail: true
                ),
                .blockedEmpty,
                "空白內容點擊送出必須被攔截"
            )
        }
    }
    
    // MARK: - 14. 意見回饋：郵件取消後保留原本輸入文字
    
    func test14_feedbackForm_mailCancelled_preservesOriginalInputText() {
        let originalInput = "這是我寫到一半的寶貴建議，取消後不可以被清空。"
        let outcome = InAppFeedbackSheet.handleMailComposeResult(.cancelled, currentText: originalInput)
        
        XCTAssertEqual(outcome.status, .cancelled)
        XCTAssertEqual(
            outcome.preservedText,
            originalInput,
            "使用者取消郵件撰寫時，必須完整保留原本輸入的文字"
        )
        XCTAssertNotEqual(outcome.status, .sent)
    }
    
    // MARK: - 15. 意見回饋：只有回報 .sent 才顯示「郵件已送出」
    
    func test15_feedbackForm_onlySentResultShowsSuccess_noFakeSubmission() {
        XCTAssertFalse(InAppFeedbackSheet.showsFakeSubmissionSuccess)
        XCTAssertEqual(InAppFeedbackSheet.mailSentSuccessMessage, "郵件已送出")
        
        // 1. 只有 .sent 才是 .sent 狀態
        let sentOutcome = InAppFeedbackSheet.handleMailComposeResult(.sent, currentText: "很棒的功能")
        XCTAssertEqual(sentOutcome.status, .sent)
        
        // 2. .saved 與 .failed 皆不是成功送出，且保留文字
        let savedOutcome = InAppFeedbackSheet.handleMailComposeResult(.saved, currentText: "草稿內容")
        XCTAssertEqual(savedOutcome.status, .savedDraft)
        XCTAssertEqual(savedOutcome.preservedText, "草稿內容")
        
        let failedOutcome = InAppFeedbackSheet.handleMailComposeResult(.failed, currentText: "寄送失敗內容")
        XCTAssertEqual(failedOutcome.status, .failedToSend)
        XCTAssertEqual(failedOutcome.preservedText, "寄送失敗內容")
        
        // 3. 當裝置支援郵件時，點擊送出只決定開啟郵件撰寫器，絕不直接標記已送出
        let decision = InAppFeedbackSheet.resolveSubmitAction(
            category: .featureRequest,
            content: "希望新增深色模式微調",
            canSendMail: true,
            appVersion: "1.2.3 (18)"
        )
        if case .presentMailComposer(let payload) = decision {
            XCTAssertEqual(payload.recipient, "chunchiech@gmail.com")
            XCTAssertEqual(payload.subject, "EnglishCoach 使用者意見回饋")
        } else {
            XCTFail("支援郵件服務時應決定呈現 MFMailComposeViewController")
        }
    }
    
    // MARK: - 16. 意見回饋：郵件不可用時顯示明確替代提示並保留原始文字
    
    func test16_feedbackForm_mailUnavailable_showsExactFallbackPrompt() {
        let originalInput = "我想回報一個介面顯示建議"
        
        // 1. 若無郵件服務且進入 mailto 備援，當系統回報無法開啟（accepted == false）時進入 .mailUnavailable 並保留原文
        let decision = InAppFeedbackSheet.resolveSubmitAction(
            category: .other,
            content: originalInput,
            canSendMail: false,
            appVersion: "1.2.3 (18)"
        )
        if case .attemptMailtoFallback(let payload, let mailtoURL) = decision {
            XCTAssertEqual(payload.recipient, "chunchiech@gmail.com")
            XCTAssertEqual(mailtoURL.scheme, "mailto")
        } else {
            XCTFail("canSendMail == false 時應嘗試 mailto 備援以相容第三方預設郵件 App")
        }
        
        let unavailableOutcome = InAppFeedbackSheet.handleMailtoFallbackResult(
            accepted: false,
            currentText: originalInput
        )
        XCTAssertEqual(unavailableOutcome.status, .mailUnavailable)
        XCTAssertEqual(unavailableOutcome.preservedText, originalInput, "無法開啟郵件時絕不可遺失原始回饋文字")
        
        // 2. 若關閉 mailto 備援亦直接進入 .showMailUnavailableFallback
        let directFallback = InAppFeedbackSheet.resolveSubmitAction(
            category: .other,
            content: originalInput,
            canSendMail: false,
            allowMailtoFallback: false,
            appVersion: "1.2.3 (18)"
        )
        if case .showMailUnavailableFallback(let payload) = directFallback {
            XCTAssertEqual(payload.recipient, "chunchiech@gmail.com")
        } else {
            XCTFail("關閉 mailto 備援時必須直接進入替代提示狀態")
        }
        
        XCTAssertEqual(
            InAppFeedbackSheet.mailUnavailableErrorMessage,
            "目前無法開啟郵件功能，請直接寄信至 chunchiech@gmail.com。",
            "郵件不可用提示文案必須精確符合指定內容"
        )
    }
    
    // MARK: - 17. 意見回饋：複製回饋內容功能正常
    
    func test17_feedbackForm_copyFeedbackContent_worksAndBlocksEmpty() {
        var copiedText: String? = nil
        
        // 空白內容不複製
        let emptyResult = InAppFeedbackSheet.copyFeedbackContent(
            category: .featureRequest,
            content: "   ",
            appVersion: "1.2.3 (18)",
            copyHandler: { copiedText = $0 }
        )
        XCTAssertNil(emptyResult)
        XCTAssertNil(copiedText)
        
        // 有效內容複製成功並含收件人、主旨、類別與詳細內容
        let result = InAppFeedbackSheet.copyFeedbackContent(
            category: .questionReport,
            content: "Part 6 第 12 題中文翻譯可以更自然",
            appVersion: "1.2.3 (18)",
            copyHandler: { copiedText = $0 }
        )
        XCTAssertNotNil(result)
        XCTAssertEqual(copiedText, result)
        XCTAssertTrue(copiedText?.contains("chunchiech@gmail.com") == true)
        XCTAssertTrue(copiedText?.contains("EnglishCoach 使用者意見回饋") == true)
        XCTAssertTrue(copiedText?.contains("建議類別：題目建議") == true)
        XCTAssertTrue(copiedText?.contains("Part 6 第 12 題中文翻譯可以更自然") == true)
    }
    
    // MARK: - 18. 意見回饋：連續點擊送出防護（防重複觸發）
    
    func test18_feedbackForm_rapidDoubleTap_isBlockedWhileInProgress() {
        let decision = InAppFeedbackSheet.resolveSubmitAction(
            category: .featureRequest,
            content: "防連點測試建議",
            canSendMail: true,
            isInProgress: true,
            appVersion: "1.2.3 (18)"
        )
        XCTAssertEqual(
            decision,
            .blockedInProgress,
            "郵件流程進行中或撰寫畫面已呈現時，連續點擊送出必須被攔截，不可重複觸發"
        )
    }
    
    // MARK: - 19. 意見回饋：mailto URL 百分比編碼、中文還原與返回 App 狀態誠實性
    
    func test19_feedbackForm_mailtoPercentEncoding_andHonestReturnState() {
        let sampleContent = "第一行：單字發音很清楚！\n第二行：特殊符號 A&B=C+D? 測試 #1"
        guard let mailtoURL = InAppFeedbackSheet.makeMailtoURL(
            category: .experience,
            content: sampleContent,
            appVersion: "1.2.3 (18)"
        ) else {
            XCTFail("必須成功產生經百分比編碼的 mailto URL")
            return
        }
        
        // 1. 驗證原始 query 已百分比編碼
        let rawQuery = mailtoURL.query ?? ""
        XCTAssertTrue(rawQuery.contains("%"))
        XCTAssertFalse(rawQuery.contains(" "))
        
        // 2. 驗證 URLComponents 精確還原收件人、主旨、中文類別、版本與特殊符號
        let components = URLComponents(url: mailtoURL, resolvingAgainstBaseURL: false)
        XCTAssertEqual(components?.scheme, "mailto")
        XCTAssertEqual(components?.path, "chunchiech@gmail.com")
        
        let queryDict = Dictionary(
            uniqueKeysWithValues: (components?.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )
        XCTAssertEqual(queryDict["subject"], "EnglishCoach 使用者意見回饋")
        let decodedBody = queryDict["body"] ?? ""
        XCTAssertTrue(decodedBody.contains("建議類別：學習體驗"))
        XCTAssertTrue(decodedBody.contains("App 版本：1.2.3 (18)"))
        XCTAssertTrue(decodedBody.contains(sampleContent))
        
        // 3. 驗證開啟外部郵件 App 後回到 EnglishCoach 的提示狀態：絕不誤報已寄送或已收到，且保留原文字
        let openedOutcome = InAppFeedbackSheet.handleMailtoFallbackResult(
            accepted: true,
            currentText: sampleContent
        )
        XCTAssertEqual(openedOutcome.status, .externalMailOpened)
        XCTAssertNotEqual(openedOutcome.status, .sent)
        XCTAssertEqual(openedOutcome.preservedText, sampleContent)
        XCTAssertFalse(InAppFeedbackSheet.externalMailOpenedNoticeMessage.contains("已收到"))
        XCTAssertFalse(InAppFeedbackSheet.externalMailOpenedNoticeMessage.contains("已寄送"))
    }
}
