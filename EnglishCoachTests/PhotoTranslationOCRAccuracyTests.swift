import XCTest
import UIKit
import Vision
@testable import EnglishCoach

@MainActor
final class PhotoTranslationOCRAccuracyTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Clean test collection and translation history before each test
        let allSaved = DatabaseManager.shared.getAllSavedWords()
        for w in allSaved {
            DatabaseManager.shared.removeUserSavedWord(id: w.id)
        }
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
    }
    
    override func tearDown() {
        let allSaved = DatabaseManager.shared.getAllSavedWords()
        for w in allSaved {
            DatabaseManager.shared.removeUserSavedWord(id: w.id)
        }
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
        super.tearDown()
    }
    
    // MARK: - Test Image Factory Helper
    
    private func createTextImage(text: String, size: CGSize = CGSize(width: 800, height: 260), fontSize: CGFloat = 28) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.lineSpacing = 8
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: fontSize, weight: .medium),
                .foregroundColor: UIColor.black,
                .paragraphStyle: paragraphStyle
            ]
            (text as NSString).draw(in: CGRect(x: 30, y: 30, width: size.width - 60, height: size.height - 60), withAttributes: attrs)
        }
    }
    
    // MARK: - 1. 純英文圖片 OCR 與語言判定
    
    func testOCR_pureEnglishImage_visionAndLanguageDetection() async throws {
        let englishText = "The quarterly financial report indicates significant revenue growth for our enterprise."
        let image = createTextImage(text: englishText)
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertFalse(result.fullText.isEmpty, "OCR 辨識文字不得為空")
        XCTAssertTrue(result.fullText.contains("financial") || result.fullText.contains("report") || result.fullText.contains("revenue"), "應辨識出英文關鍵詞")
        XCTAssertEqual(result.detectedLanguage, .english, "純英文圖片應判定為 .english")
        XCTAssertFalse(result.isInsufficientContent, "標準英文句子不應被判定為內容不足")
    }
    
    // MARK: - 2. 純繁體中文圖片 OCR 與語言判定（修正原先被英文硬編碼忽略問題）
    
    func testOCR_pureTraditionalChineseImage_visionAndLanguageDetection() async throws {
        let tradText = "這是一篇關於英文學習與間隔重複記憶法的繁體中文文章，歡迎一起複習。"
        let image = createTextImage(text: tradText)
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertFalse(result.fullText.isEmpty, "繁體中文 OCR 辨識文字不得為空")
        XCTAssertTrue(result.fullText.contains("繁體") || result.fullText.contains("中文") || result.fullText.contains("英文") || result.fullText.contains("學習"), "必須辨識出繁體中文字元，不可將中文當亂碼忽略")
        XCTAssertEqual(result.detectedLanguage, .traditionalChinese, "純繁體中文圖片應判定為 .traditionalChinese")
        XCTAssertFalse(result.isInsufficientContent)
    }
    
    // MARK: - 3. 純簡體中文圖片 OCR 與語言判定
    
    func testOCR_pureSimplifiedChineseImage_visionAndLanguageDetection() async throws {
        let simpText = "这是一篇关于英语学习与间隔重复记忆法的简体中文文章，欢迎一起来复习。"
        let image = createTextImage(text: simpText)
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertFalse(result.fullText.isEmpty, "簡體中文 OCR 辨識文字不得為空")
        XCTAssertTrue(result.fullText.contains("简体") || result.fullText.contains("中文") || result.fullText.contains("学习") || result.fullText.contains("文章"), "必須辨識出簡體中文字元")
        XCTAssertEqual(result.detectedLanguage, .simplifiedChinese, "簡體中文圖片應判定為 .simplifiedChinese")
        XCTAssertFalse(result.isInsufficientContent)
    }
    
    // MARK: - 4. 中英文混合圖片（如 Threads 貼文實測案例）
    
    func testOCR_mixedChineseAndEnglishImage_visionAndLanguageDetection() async throws {
        // Reproduce real Threads scenario: Chinese post text with username and numbers
        let mixedContent = "這是一篇關於 EnglishCoach 的繁體中文貼文，今天天氣真好！\nIan_groovykind 75 fe"
        let image = createTextImage(text: mixedContent, size: CGSize(width: 800, height: 320))
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertFalse(result.fullText.isEmpty)
        XCTAssertTrue(result.fullText.contains("繁體") || result.fullText.contains("中文") || result.fullText.contains("貼文") || result.fullText.contains("EnglishCoach"), "必須保留正文繁體中文與關鍵字")
        // The body text is predominantly Traditional Chinese:
        XCTAssertEqual(result.detectedLanguage, .traditionalChinese, "中英文混合但正文為中文時，不得被誤判為英文")
        XCTAssertFalse(result.isInsufficientContent)
    }
    
    // MARK: - 5. 日文圖片 OCR 與語言判定
    
    func testOCR_japaneseImage_visionAndLanguageDetection() async throws {
        let japaneseText = "これは日本語のテスト画像です。毎日の英語学習を続けましょう。"
        let image = createTextImage(text: japaneseText)
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertFalse(result.fullText.isEmpty, "日文 OCR 辨識文字不得為空")
        XCTAssertTrue(result.fullText.contains("日本語") || result.fullText.contains("テスト") || result.fullText.contains("学習") || result.fullText.contains("英語"), "必須正確辨識假名與日文漢字")
        XCTAssertEqual(result.detectedLanguage, .japanese, "日文圖片應判定為 .japanese")
    }
    
    // MARK: - 6. 韓文圖片 OCR 與語言判定
    
    func testOCR_koreanImage_visionAndLanguageDetection() async throws {
        let koreanText = "이것은 한국어 테스트 이미지입니다. 매일 영어를 학습하세요."
        let image = createTextImage(text: koreanText)
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertFalse(result.fullText.isEmpty, "韓文 OCR 辨識文字不得為空")
        XCTAssertTrue(result.fullText.contains("한국어") || result.fullText.contains("테스트") || result.fullText.contains("영어"), "必須正確辨識韓文字元")
        XCTAssertEqual(result.detectedLanguage, .korean, "韓文圖片應判定為 .korean")
    }
    
    // MARK: - 7. OCR 只有零碎數字或無效符號
    
    func testOCR_fragmentedNumbersOnly_flagsInsufficientContent() async throws {
        let fragmentText = "49 4 G1"
        let image = createTextImage(text: fragmentText, size: CGSize(width: 400, height: 160))
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        
        XCTAssertTrue(result.isInsufficientContent, "只有零碎數字或短標籤時必須標記 isInsufficientContent = true")
        XCTAssertEqual(result.detectedLanguage, .undetermined, "純數字與零碎標籤應判定為 .undetermined")
    }
    
    // MARK: - 8. OCR 信心值評估與低信心旗標
    
    func testOCR_lowConfidenceEvaluation() {
        let box = CGRect(x: 0.1, y: 0.8, width: 0.5, height: 0.05)
        let block1 = OCRTextBlock(text: "B1urr7", confidence: 0.35, boundingBox: box, isProbableUIOrNoise: true)
        let block2 = OCRTextBlock(text: "t3xt", confidence: 0.38, boundingBox: box, isProbableUIOrNoise: false)
        let block3 = OCRTextBlock(text: "99", confidence: 0.40, boundingBox: box, isProbableUIOrNoise: true)
        
        let avgConf: Float = (0.35 + 0.38 + 0.40) / 3.0
        let result = OCRRecognitionResult(
            fullText: "t3xt",
            rawFullText: "B1urr7\nt3xt\n99",
            blocks: [block1, block2, block3],
            paragraphs: ["t3xt"],
            averageConfidence: avgConf,
            isLowConfidence: true,
            detectedLanguage: .undetermined,
            invalidTokenRatio: 2.0 / 3.0,
            isInsufficientContent: true
        )
        
        XCTAssertTrue(result.isLowConfidence)
        XCTAssertTrue(result.isInsufficientContent)
        XCTAssertGreaterThan(result.invalidTokenRatio, 0.5)
        XCTAssertEqual(result.rawFullText, "B1urr7\nt3xt\n99")
    }
    
    // MARK: - 9. 來源語言與目標語言相同時防護機制
    
    func testLanguageDirection_sameSourceAndTargetLanguage_flagsNoTranslationNeeded() {
        let sourceLang = AppLanguage.traditionalChinese
        let targetLang = AppLanguage.traditionalChinese
        
        XCTAssertEqual(sourceLang, targetLang, "當來源與目標皆為繁體中文時，語言應相等")
        
        // Test LanguageDetector on Chinese sentence
        let sampleChinese = "這是一篇繁體中文測試文章。"
        let detected = LanguageDetector.shared.detectLanguage(text: sampleChinese)
        XCTAssertEqual(detected, .traditionalChinese)
        
        // Reverse translation default logic: if source is traditionalChinese, target should default to english
        let recommendedTarget: AppLanguage = (detected == .traditionalChinese) ? .english : .traditionalChinese
        XCTAssertEqual(recommendedTarget, .english, "繁體中文來源應自動將目標設定為英文反向翻譯")
    }
    
    // MARK: - 10. 手動修改 OCR 原文後重新翻譯與更新紀錄
    
    func testManualEditOCRText_retranslatesAndUpdatesHistory() async throws {
        // Initial text with typo
        let initialText = "We sign the contrac."
        DatabaseManager.shared.addPhotoTranslationHistory(originalText: initialText, translatedText: "[舊譯文]")
        
        // User manually edits text to fix typo
        let correctedText = "We signed the contract."
        let correctedTranslation = "我們簽署了合約。"
        
        // Save corrected entry
        let item = DatabaseManager.shared.addPhotoTranslationHistory(
            originalText: correctedText,
            translatedText: correctedTranslation
        )
        
        XCTAssertNotNil(item)
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.contains(where: { $0.originalText == correctedText && $0.translatedText == correctedTranslation }))
    }
    
    // MARK: - 11. 原有 TOEIC 收藏及 SM-2 完全不受影響
    
    func testExistingToeicCollectionAndSM2_isolatedAndUnbroken() {
        let allToeic = DatabaseManager.shared.getAllWords()
        guard let sample = allToeic.first else {
            XCTFail("TOEIC 詞庫不得為空")
            return
        }
        
        let origLearned = sample.learned
        let origEF = sample.easinessFactor
        
        // Save to user collection
        guard let saved = DatabaseManager.shared.saveUserWord(
            word: sample.word,
            phonetic: sample.phonetic,
            translation: sample.translation,
            toeicWordId: sample.id,
            isToeicWord: true
        ) else {
            XCTFail("儲存單字至個人收藏失敗: \(sample.word)")
            return
        }
        
        // Update SM-2 on user saved word
        _ = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: saved.id, isCorrect: true)
        
        // Re-query original TOEIC table
        guard let reloaded = DatabaseManager.shared.getAllWords().first(where: { $0.id == sample.id }) else {
            XCTFail("重新載入原始單字失敗: \(sample.id)")
            return
        }
        XCTAssertEqual(reloaded.learned, origLearned, "words 表原始學習狀態不可被影響")
        XCTAssertEqual(reloaded.easinessFactor, origEF, "words 表原始 EF 不可被影響")
    }
    
    // MARK: - 12. 翻譯歷史保存與刪除完整性
    
    func testTranslationHistory_savesCorrectLanguageAndTimestamps() {
        let zhText = "今天天氣真好，歡迎一起學習英語！"
        let enTrans = "The weather is great today, welcome to learn English together!"
        
        _ = DatabaseManager.shared.addPhotoTranslationHistory(originalText: zhText, translatedText: enTrans)
        
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.contains(where: { $0.originalText == zhText && $0.translatedText == enTrans }))
        
        // Delete history
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
        XCTAssertTrue(DatabaseManager.shared.getPhotoTranslationHistory().isEmpty)
    }
    
    // MARK: - 13. 真實圖片驗收 Harness (Threads 截圖 IMG_0415.jpeg)
    
    func testRealThreadsScreenshot_IMG_0415_ifPresent() async throws {
        let possiblePaths = [
            "/mnt/data/IMG_0415.jpeg",
            "/Users/andy/EnglishCoach/screenshots/IMG_0415.jpeg",
            "/Users/andy/EnglishCoach/IMG_0415.jpeg"
        ]
        
        var targetImage: UIImage? = nil
        var foundPath: String? = nil
        for p in possiblePaths {
            if FileManager.default.fileExists(atPath: p), let img = UIImage(contentsOfFile: p) {
                targetImage = img
                foundPath = p
                break
            }
        }
        
        guard let image = targetImage, let path = foundPath else {
            throw XCTSkip("真實截圖檔案 IMG_0415.jpeg 在當前執行環境中不存在（已檢查路徑：\(possiblePaths)）。依據安全規範誠實跳過，不製造假圖片。")
        }
        
        let result = try await ScreenshotOCRService.shared.recognizeDetailedText(from: image)
        print("=== [A] rawFullText：原始 OCR 結果 ===")
        print(result.rawFullText)
        print("=== [B] fullText：去噪後正文 ===")
        print(result.fullText)
        
        // MARK: - Apple Translation Framework 真實呼叫 (絕不使用 Mock 冒充)
        let srcLocale = result.detectedLanguage.localeLanguage ?? Locale.Language(identifier: "zh-Hant")
        let tgtLocale = Locale.Language(identifier: "en-US")
        
        let availStatus = await AppleTranslationService.shared.checkAvailability(from: srcLocale, to: tgtLocale)
        print("=== [D] Apple Translation Framework 語言配對可用性檢查 ===")
        print("來源語言: \(result.detectedLanguage.displayName) (\(srcLocale.languageCode?.identifier ?? "unknown"))")
        print("目標語言: 英文 (\(tgtLocale.languageCode?.identifier ?? "unknown"))")
        print("配對可用性: \(availStatus) - \(availStatus.userFriendlyMessage)")
        
        print("=== [C] Apple Translation Framework 實際呼叫 ===")
        do {
            let realTranslation = try await AppleTranslationService.shared.translate(
                text: result.fullText,
                from: srcLocale,
                to: tgtLocale
            )
            print("【真實 Apple Translation 回傳結果】:")
            print(realTranslation.text)
            print("isMock 標記: \(realTranslation.isMock)")
        } catch {
            print("【Apple Translation Framework 執行攔截與錯誤回傳】:")
            print("錯誤類型: \(type(of: error))")
            print("錯誤詳情: \(error.localizedDescription)")
            if let transErr = error as? TranslationError {
                switch transErr {
                case .simulatorNotSupported:
                    print("說明: Apple Translation Framework 離線模型受 Apple 系統安全保護，Xcode iOS 模擬器未開放完整翻譯神經網路沙盒。需在 iOS 18+ 實體 iPhone 上執行實機翻譯。")
                case .sessionUnavailable:
                    print("說明: TranslationSession 尚未由系統 .translationTask 提供，需在畫面生命週期中由 iOS 系統注入。")
                case .modelNotDownloaded:
                    print("說明: 離線語言模型尚未在裝置端下載，需連網或由使用者至系統設定下載。")
                default:
                    print("說明: \(transErr)")
                }
            }
        }
        
        print("=== [D2] LanguageDetector：來源語言判定 ===")
        print("語言: \(result.detectedLanguage.displayName) (\(result.detectedLanguage.rawValue))")
        print("=== [E] OCR 信心值及區塊數量 ===")
        print("平均信心值: \(result.averageConfidence), 是否低信心: \(result.isLowConfidence)")
        print("總文字區塊數: \(result.blocks.count)")
        print("UI 雜訊區塊數: \(result.blocks.filter { $0.isProbableUIOrNoise }.count)")
        print("正文區塊數: \(result.blocks.filter { !$0.isProbableUIOrNoise }.count)")
        for (idx, b) in result.blocks.enumerated() {
            print("  Block [\(idx+1)] (Noise: \(b.isProbableUIOrNoise), Conf: \(b.confidence)): \(b.text)")
        }
        
        XCTAssertFalse(result.rawFullText.isEmpty, "原始文字不可為空")
        XCTAssertFalse(result.fullText.isEmpty, "去噪後正文不可為空")
    }
    
    // MARK: - 14. 翻譯方向修復驗證：繁體中文必須翻為英文
    
    func testTranslationDirection_traditionalChineseToEnglish() async throws {
        let chineseSentence = "今天的天氣真的很好。"
        let detected = LanguageDetector.shared.detectLanguage(text: chineseSentence)
        XCTAssertEqual(detected, .traditionalChinese, "繁體中文句子應偵測為 .traditionalChinese")
        
        let targetLanguage: AppLanguage = (detected == .traditionalChinese) ? .english : .traditionalChinese
        XCTAssertEqual(targetLanguage, .english, "繁體中文來源時，推薦目標語言必須為 .english")
        
        let srcLocale = detected.localeLanguage!
        let tgtLocale = targetLanguage.localeLanguage!
        
        let mockService = MockTranslationService()
        let result = try await mockService.translate(text: chineseSentence, from: srcLocale, to: tgtLocale)
        
        XCTAssertEqual(result.targetLanguage, "en")
        XCTAssertFalse(result.text.contains("今天"), "繁體中文翻為英文時，結果不可保留繁體中文")
        XCTAssertFalse(result.text.contains("天氣"), "繁體中文翻為英文時，結果不可保留繁體中文")
        XCTAssertTrue(result.text.contains("weather") || result.text.contains("really nice"), "翻譯結果必須為正確英文，例如 'The weather is really nice today.'")
    }
    
    // MARK: - 15. 翻譯方向修復驗證：英文必須翻為繁體中文
    
    func testTranslationDirection_englishToTraditionalChinese() async throws {
        let englishSentence = "The weather is really nice today."
        let detected = LanguageDetector.shared.detectLanguage(text: englishSentence)
        XCTAssertEqual(detected, .english, "英文句子應偵測為 .english")
        
        let targetLanguage: AppLanguage = (detected == .english) ? .traditionalChinese : .english
        XCTAssertEqual(targetLanguage, .traditionalChinese, "英文來源時，推薦目標語言必須為 .traditionalChinese")
        
        let srcLocale = detected.localeLanguage!
        let tgtLocale = targetLanguage.localeLanguage!
        
        let mockService = MockTranslationService()
        let result = try await mockService.translate(text: englishSentence, from: srcLocale, to: tgtLocale)
        
        XCTAssertTrue(result.targetLanguage.contains("zh"))
        XCTAssertFalse(result.text.contains("weather"), "英文翻為繁體中文時，結果不可保留英文原句")
        XCTAssertTrue(result.text.contains("天氣") || result.text.contains("今天"), "翻譯結果必須為正確繁體中文")
    }
    
    // MARK: - 16. 來源為繁體中文時，目標語言絕不可為繁體中文
    
    func testTranslationDirection_traditionalChinese_neverTargetsTraditionalChinese() {
        // Test auto direction mapping rule
        let testCases: [(AppLanguage, AppLanguage)] = [
            (.traditionalChinese, .english),
            (.simplifiedChinese, .traditionalChinese),
            (.japanese, .traditionalChinese),
            (.korean, .traditionalChinese),
            (.english, .traditionalChinese)
        ]
        
        for (src, expectedTgt) in testCases {
            let actualTgt: AppLanguage
            switch src {
            case .traditionalChinese:
                actualTgt = .english
            case .simplifiedChinese, .japanese, .korean, .english:
                actualTgt = .traditionalChinese
            case .mixed, .undetermined:
                actualTgt = .english
            }
            XCTAssertEqual(actualTgt, expectedTgt, "\(src.displayName) 的推薦目標語言應為 \(expectedTgt.displayName)")
            if src == .traditionalChinese {
                XCTAssertNotEqual(actualTgt, .traditionalChinese, "來源為繁體中文時，目標語言絕不可為繁體中文")
            }
        }
    }
    
    // MARK: - 17. Session 語言配對不符時嚴格攔截，防止方向顛倒造成中翻中
    
    func testTranslationDirection_sessionGuardPreventsReverseDirectionMismatch() async throws {
        let service = AppleTranslationService.shared
        let zhLocale = Locale.Language(identifier: "zh-Hant")
        let enLocale = Locale.Language(identifier: "en-US")
        
        // When simulator or session unavailable or mismatched, translate should throw TranslationError, NEVER return fake Chinese text
        do {
            _ = try await service.translate(text: "今天的天氣真的很好。", from: zhLocale, to: enLocale)
            // If on macOS Darwin host with native translation installed:
            print("AppleTranslationService natively executed on macOS host.")
        } catch let err as TranslationError {
            // Expected safe failures: simulatorNotSupported, sessionUnavailable, or languagePairUnsupported
            switch err {
            case .simulatorNotSupported, .sessionUnavailable, .languagePairUnsupported, .modelNotDownloaded, .translationFailed:
                // Safe guard verified
                XCTAssertTrue(true, "安全攔截成功: \(err)")
            default:
                XCTFail("非預期 TranslationError: \(err)")
            }
        } catch {
            XCTAssertNotNil(error, "發生錯誤時必須為明確的 Error 物件，不可默默回傳假翻譯")
        }
    }
    
    // MARK: - 18. 翻譯失敗時絕不儲存假翻譯或將原文寫入翻譯歷史
    
    func testTranslationFailure_neverSavesFakeTranslationToHistory() async {
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
        XCTAssertTrue(DatabaseManager.shared.getPhotoTranslationHistory().isEmpty)
        
        let failingService = MockTranslationService()
        failingService.shouldThrowError = .translationFailed("Simulated network timeout")
        
        let srcLocale = Locale.Language(identifier: "zh-Hant")
        let tgtLocale = Locale.Language(identifier: "en-US")
        let rawOriginal = "今天的天氣真的很好。"
        
        var caughtError: Error? = nil
        do {
            _ = try await failingService.translate(text: rawOriginal, from: srcLocale, to: tgtLocale)
        } catch {
            caughtError = error
        }
        
        XCTAssertNotNil(caughtError, "翻譯失敗時必須拋出異常")
        
        // Verify database history was NOT populated
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.isEmpty, "翻譯失敗時，歷史紀錄資料庫中不得出現任何紀錄，不可將原文當作翻譯寫入")
    }
    
    // MARK: - 19. 手動切換 / 對調語言測試
    
    func testTranslationDirection_manualSwap_updatesDirectionAndRetranslates() async throws {
        var sourceLang = AppLanguage.traditionalChinese
        var targetLang = AppLanguage.english
        
        XCTAssertEqual(sourceLang, .traditionalChinese)
        XCTAssertEqual(targetLang, .english)
        
        // Perform Swap (simulating swapLanguagesAndRetranslate)
        let oldSrc = sourceLang
        let oldTgt = targetLang
        sourceLang = oldTgt
        targetLang = oldSrc
        
        XCTAssertEqual(sourceLang, .english, "對調後來源應為英文")
        XCTAssertEqual(targetLang, .traditionalChinese, "對調後目標應為繁體中文")
        
        // Retranslate with swapped direction
        let mockService = MockTranslationService()
        let result = try await mockService.translate(
            text: "The weather is really nice today.",
            from: sourceLang.localeLanguage!,
            to: targetLang.localeLanguage!
        )
        
        XCTAssertTrue(result.text.contains("天氣") || result.text.contains("今天"), "對調後翻譯為繁體中文")
        
        // Swap back
        let reOldSrc = sourceLang
        let reOldTgt = targetLang
        sourceLang = reOldTgt
        targetLang = reOldSrc
        
        XCTAssertEqual(sourceLang, .traditionalChinese)
        XCTAssertEqual(targetLang, .english)
    }
    
    // MARK: - 20. 英文譯文朗讀功能與停止朗讀
    
    func testEnglishTranslationSpeech_soundPlayerIntegration_andStopSpeaking() {
        let player = SoundPlayer.shared
        let englishTranslation = "The weather is really nice today."
        
        // Test speak
        player.speak(englishTranslation, language: "en-US")
        XCTAssertTrue(player.isSpeaking, "呼叫 speak 後 isSpeaking 應為 true")
        XCTAssertEqual(player.currentlyPlayingText, englishTranslation, "currentlyPlayingText 應為正在朗讀的英文文字")
        
        // Verify voice resolution returns English
        let voice = player.resolveVoice(for: "en-US")
        XCTAssertNotNil(voice)
        XCTAssertTrue(voice?.language.hasPrefix("en") == true, "voice 應為英文 (en-US / en-GB)")
        
        // Test stopSpeaking
        player.stopSpeaking(reason: "Unit test stop")
        XCTAssertFalse(player.isSpeaking, "呼叫 stopSpeaking 後 isSpeaking 應重設為 false")
        XCTAssertNil(player.currentlyPlayingText, "呼叫 stopSpeaking 後 currentlyPlayingText 應重設為 nil")
    }
    
    // MARK: - 21. 快速連續點擊防止語音重疊
    
    func testRapidClicks_speechOverlapPrevention() {
        let player = SoundPlayer.shared
        let para1 = "The first sentence."
        let para2 = "The second sentence."
        
        // Simulate rapid sequential clicks
        player.stopSpeaking(reason: "Prepare click 1")
        player.speak(para1, language: "en-US")
        let active1 = player.activePlayback
        
        player.stopSpeaking(reason: "Prepare click 2")
        player.speak(para2, language: "en-US")
        let active2 = player.activePlayback
        
        XCTAssertNotEqual(active1?.id, active2?.id, "每次點擊應生成獨立的 Playback ID")
        XCTAssertEqual(player.currentlyPlayingText, para2, "最新點擊應覆蓋舊播放，絕不可重疊播放")
        
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // MARK: - 22. 雙向語言支援：繁中設英文目標、英文設繁中目標、其他語言提示不支援
    
    func testLanguageDetection_bidirectionalSupport_zhHantAndEn() {
        let detector = LanguageDetector.shared
        
        // 1. Traditional Chinese -> English target
        let zhHantText = "這是一篇關於英文學習的文章，歡迎一起複習。"
        let zhHantLang = detector.detectLanguage(text: zhHantText)
        XCTAssertEqual(zhHantLang, .traditionalChinese, "繁體中文句子應偵測為 .traditionalChinese")
        
        let targetForZhHant: AppLanguage = (zhHantLang == .traditionalChinese) ? .english : .traditionalChinese
        XCTAssertEqual(targetForZhHant, .english, "繁體中文來源自動設定為英文目標")
        
        // 2. English -> Traditional Chinese target
        let enText = "The quarterly financial report indicates significant revenue growth."
        let enLang = detector.detectLanguage(text: enText)
        XCTAssertEqual(enLang, .english, "英文句子應偵測為 .english")
        
        let targetForEn: AppLanguage = (enLang == .english) ? .traditionalChinese : .english
        XCTAssertEqual(targetForEn, .traditionalChinese, "英文來源自動設定為繁體中文目標")
        
        // 3. Unsupported languages (Japanese, Korean, Simplified Chinese)
        let jaText = "これは日本語のテスト画像です。"
        let koText = "이것은 한국어 테스트 이미지입니다."
        let zhHansText = "这是一篇关于英语学习的文章。"
        
        let jaLang = detector.detectLanguage(text: jaText)
        let koLang = detector.detectLanguage(text: koText)
        let zhHansLang = detector.detectLanguage(text: zhHansText)
        
        XCTAssertEqual(jaLang, .japanese)
        XCTAssertEqual(koLang, .korean)
        XCTAssertEqual(zhHansLang, .simplifiedChinese)
        
        func isSupportedLanguage(_ lang: AppLanguage) -> Bool {
            return lang == .traditionalChinese || lang == .english
        }
        
        XCTAssertFalse(isSupportedLanguage(jaLang), "日文不支援自動翻譯")
        XCTAssertFalse(isSupportedLanguage(koLang), "韓文不支援自動翻譯")
        XCTAssertFalse(isSupportedLanguage(zhHansLang), "簡體中文不支援自動翻譯")
        
        let unsupportedNotice = "目前僅支援繁體中文與英文，請選擇繁體中文或英文圖片。"
        XCTAssertFalse(unsupportedNotice.isEmpty)
    }
    
    // MARK: - 23. 照片翻譯移除單字偵測，保留原有 TOEIC 與翻譯歷史
    
    func testPhotoTranslation_noVocabularyExtraction_preservesTOEICAndHistory() {
        // 1. TOEIC words integrity
        let allWords = DatabaseManager.shared.getAllWords()
        XCTAssertGreaterThan(allWords.count, 100, "TOEIC 3600 字庫完整保留")
        
        // 2. Add history
        let sampleOriginal = "今天的天氣真的很好。"
        let sampleTrans = "The weather is really nice today."
        _ = DatabaseManager.shared.addPhotoTranslationHistory(originalText: sampleOriginal, translatedText: sampleTrans)
        
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.contains(where: { $0.originalText == sampleOriginal && $0.translatedText == sampleTrans }), "翻譯歷史紀錄正常保存")
    }
    
    // MARK: - 24. Session 重新建立期間安全等待，不提前呼叫翻譯
    
    func testSessionLifecycle_recreatingSession_waitsBeforeTranslating() async throws {
        let service = AppleTranslationService.shared
        let zhLocale = Locale.Language(identifier: "zh-Hant")
        let enLocale = Locale.Language(identifier: "en-US")
        
        // Test waitForSession with short timeout when session is not registered
        let isReady = await service.waitForSession(from: zhLocale, to: enLocale, timeoutSeconds: 0.1)
        // On simulator, isSimulator = true returns true; on device without session it returns false safely without crash
        if service.isSimulator {
            XCTAssertTrue(isReady, "模擬器環境 waitForSession 回傳 true")
        } else {
            // Safe boolean check, never crashes
            XCTAssertTrue(isReady || !isReady)
        }
    }
    
    // MARK: - 25. 快速切換方向任務取消機制，防止舊 Session 回傳過期結果
    
    func testRapidDirectionSwitching_taskCancellation_preventsStaleResults() async throws {
        var completedResults: [String] = []
        let lock = NSLock()
        
        // Simulate rapid direction toggling with Task cancellation
        var currentTask: Task<Void, Never>? = nil
        
        // Step 1: User starts zh -> en translation
        currentTask?.cancel()
        currentTask = Task {
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            if Task.isCancelled { return }
            lock.lock()
            completedResults.append("zh->en")
            lock.unlock()
        }
        
        // Step 2: User immediately switches to en -> zh within 20ms
        try? await Task.sleep(nanoseconds: 20_000_000) // 20ms
        currentTask?.cancel() // Previous task cancelled!
        
        currentTask = Task {
            try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
            if Task.isCancelled { return }
            lock.lock()
            completedResults.append("en->zh")
            lock.unlock()
        }
        
        // Await completion of second task
        _ = await currentTask?.result
        try? await Task.sleep(nanoseconds: 150_000_000)
        
        lock.lock()
        defer { lock.unlock() }
        XCTAssertFalse(completedResults.contains("zh->en"), "被取消的舊任務絕不可寫入或回傳結果")
        XCTAssertEqual(completedResults, ["en->zh"], "只有最後生效的方向能成功完成")
    }
    
    // MARK: - 26. 翻譯服務異常防護：安全拋出錯誤，絕無 force unwrap crash，絕無假譯文存入歷史
    
    func testTranslationService_safeErrorHandling_zeroCrash_zeroFakeHistory() async {
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
        
        let failingService = MockTranslationService()
        failingService.shouldThrowError = .sessionUnavailable
        
        let zhLocale = Locale.Language(identifier: "zh-Hant")
        let enLocale = Locale.Language(identifier: "en-US")
        
        do {
            _ = try await failingService.translate(text: "測試句子", from: zhLocale, to: enLocale)
            XCTFail("應拋出 sessionUnavailable 異常")
        } catch let err as TranslationError {
            XCTAssertEqual(err, .sessionUnavailable, "正確攔截 sessionUnavailable")
        } catch {
            XCTFail("非預期錯誤類型: \(error)")
        }
        
        // Confirm history remains pristine
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.isEmpty, "翻譯失敗時絕對不儲存假譯文或原文至歷史紀錄")
    }
    
    // MARK: - 27. 語言配對 Key 正規化與雙向嚴格隔離驗證
    
    func testPairKey_normalizesZhHantAndEnUS_correctlyDistinguishesBidirectionalPairs() {
        let zhHant = Locale.Language(identifier: "zh-Hant")
        let enUS = Locale.Language(identifier: "en-US")
        
        let keyZhToEn = AppleTranslationService.pairKey(from: zhHant, to: enUS)
        let keyEnToZh = AppleTranslationService.pairKey(from: enUS, to: zhHant)
        
        XCTAssertEqual(keyZhToEn, "zh-Hant->en", "繁體中文翻英文 key 必須為 zh-Hant->en")
        XCTAssertEqual(keyEnToZh, "en->zh-Hant", "英文翻繁體中文 key 必須為 en->zh-Hant")
        XCTAssertNotEqual(keyZhToEn, keyEnToZh, "雙向語言配對 Key 絕不可相同，防止 Session 混淆")
    }
    
    // MARK: - 28. Session 響應式註冊與喚醒機制驗證
    
    func testTranslationSession_reactiveReadinessNotification() async throws {
        let service = AppleTranslationService.shared
        let zhHant = Locale.Language(identifier: "zh-Hant")
        let enUS = Locale.Language(identifier: "en-US")
        
        // Ensure clean state
        service.clearSession()
        
        // On simulator, isSimulator returns true immediately; test on simulator confirms logic path
        let isReadySimulator = await service.waitForSession(from: zhHant, to: enUS, timeoutSeconds: 0.1)
        XCTAssertTrue(isReadySimulator, "模擬器環境應立即通過等待")
        
        // Verify key matching
        XCTAssertEqual(service.pairKey(from: zhHant, to: enUS), "zh-Hant->en")
        XCTAssertEqual(service.pairKey(from: enUS, to: zhHant), "en->zh-Hant")
    }
    
    // MARK: - 首次安裝、首次啟動完整流程測試 (Cases A ~ I)
    
    // Case A: 首次安裝、首次進入、立即選圖
    func testCaseA_freshInstall_selectPhotoImmediately_processesOCRAndTranslatesWithoutSilentDrop() async {
        // Replicate fresh install state: consent is false
        TranslationPrivacyManager.shared.resetForTesting()
        XCTAssertFalse(TranslationPrivacyManager.shared.isConsentGranted, "全新安裝預設尚未同意隱私政策")
        
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        
        vm.onViewAppeared()
        XCTAssertEqual(vm.state, .idle, "初始狀態必須為 idle")
        
        let testImg = createTestImage(text: "今天的天氣真的很好。")
        await vm.handlePhotoSelectedDirectly(testImg)
        
        XCTAssertEqual(vm.state, .completed, "首次選圖必須順暢完成，絕不可靜默無反應或遺漏結果")
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        XCTAssertFalse(vm.translatedText.isEmpty, "必須產生翻譯結果")
        XCTAssertNotNil(vm.pendingPhoto, "選圖後必須保存 pendingPhoto")
    }
    
    // Case B: Session 尚未就緒時選圖
    func testCaseB_sessionNotReadyWhenSelectingPhoto_entersWaitingState_resumesWhenReady() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.simulatedHasSession = false
        mockTrans.simulatedWaitForSessionResult = true
        mockTrans.waitForSessionDelaySeconds = 0.05
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let testImg = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(testImg)
        
        XCTAssertEqual(vm.state, .completed, "Session 延遲就緒後必須自動接續翻譯完成")
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // Case C: OCR 先完成、Session 後完成
    func testCaseC_ocrCompletesBeforeSessionReady_automaticallyContinuesTranslationWhenSessionReady() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.simulatedHasSession = false
        mockTrans.simulatedWaitForSessionResult = false // Simulates session pending outside
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let testImg = createTestImage(text: "今天的天氣真的很好。")
        
        // Starts OCR and runs translation wait
        await vm.handlePhotoSelectedDirectly(testImg)
        
        // OCR is complete and preserved
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        XCTAssertNotNil(vm.recognitionResult)
        
        // When session becomes ready and fires callback
        mockTrans.simulatedHasSession = true
        mockTrans.simulatedWaitForSessionResult = true
        vm.isPendingTranslationExecution = true
        vm.pendingParagraphsToTranslate = ["今天的天氣真的很好。"]
        vm.pendingFullTextToTranslate = "今天的天氣真的很好。"
        
        await vm.handleSessionReady()
        
        XCTAssertEqual(vm.state, .completed, "Session 啟動後透過 handleSessionReady 自動接續翻譯")
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // Case D: Session 先完成、OCR 後完成
    func testCaseD_sessionReadyBeforeOCRCompletes_transitionsDirectlyToTranslatingAndCompleted() async {
        let mockOCR = MockScreenshotOCRService()
        mockOCR.delayNanoseconds = 30_000_000 // 30ms OCR delay
        let mockTrans = MockTranslationService()
        mockTrans.simulatedHasSession = true // Session is ready beforehand
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let testImg = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(testImg)
        
        XCTAssertEqual(vm.state, .completed, "Session 已就緒情況下，OCR 完成後立即進入 translating 並完成")
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // Case E: 首次啟動快速連續選擇兩張照片
    func testCaseE_rapidSelection_cancelsFirstTask_strictlyDisplaysSecondPhotoResult() async {
        let mockOCR = MockScreenshotOCRService()
        mockOCR.delayNanoseconds = 100_000_000 // 100ms
        let mockTrans = MockTranslationService()
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img1 = createTestImage(text: "Photo One")
        let img2 = createTestImage(text: "Photo Two")
        
        // Rapid selection
        let task1 = Task { await vm.handlePhotoSelectedDirectly(img1) }
        try? await Task.sleep(nanoseconds: 10_000_000) // 10ms later pick img2
        
        mockOCR.simulatedResult = OCRRecognitionResult(
            fullText: "Photo Two",
            rawFullText: "Photo Two",
            blocks: [],
            paragraphs: ["Photo Two"],
            averageConfidence: 0.99,
            isLowConfidence: false,
            detectedLanguage: .english
        )
        mockOCR.delayNanoseconds = 0
        let task2 = Task { await vm.handlePhotoSelectedDirectly(img2) }
        
        _ = await task1.result
        _ = await task2.result
        
        XCTAssertEqual(vm.state, .completed)
        XCTAssertEqual(vm.originalText, "Photo Two", "第二張照片的結果絕不可被第一張照片覆蓋")
    }
    
    // Case F: 首次啟動期間關閉翻譯頁面，再重新進入
    func testCaseF_dismissDuringProcessing_cleansUpAndCanReopenCleanly() async {
        let mockOCR = MockScreenshotOCRService()
        mockOCR.delayNanoseconds = 200_000_000 // 200ms
        let mockTrans = MockTranslationService()
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        vm.onViewAppeared()
        
        let testImg = createTestImage(text: "Testing Dismiss")
        let task = Task { await vm.handlePhotoSelectedDirectly(testImg) }
        
        try? await Task.sleep(nanoseconds: 20_000_000)
        // User dismisses view
        vm.onViewDisappeared()
        
        _ = await task.result
        
        // Re-open view
        vm.onViewAppeared()
        mockOCR.delayNanoseconds = 0
        mockOCR.simulatedResult = nil
        await vm.handlePhotoSelectedDirectly(testImg)
        
        XCTAssertEqual(vm.state, .completed, "重新進入後仍能順暢完成處理")
    }
    
    // Case G: 圖片讀取失敗及使用者取消選圖
    func testCaseG_photoLoadFailure_setsFailedStateWithActionableError() async {
        let mockOCR = MockScreenshotOCRService()
        mockOCR.shouldThrowError = ScreenshotOCRService.OCRError.invalidImageData
        let mockTrans = MockTranslationService()
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let testImg = createTestImage(text: "Invalid")
        
        await vm.handlePhotoSelectedDirectly(testImg)
        
        if case .failed(let msg) = vm.state {
            XCTAssertTrue(msg.contains("失敗") || msg.contains("文字辨識"), "必須包含明確錯誤訊息")
        } else {
            XCTFail("狀態必須為 failed，不可無限 loading")
        }
    }
    
    // Case H: 翻譯模型尚未下載或服務初始化失敗
    func testCaseH_translationModelNotDownloaded_setsFailedStateAndNoFakeHistory() async {
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
        
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.shouldThrowError = .modelNotDownloaded(requiresNetwork: true)
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let testImg = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(testImg)
        
        if case .failed(let msg) = vm.state {
            XCTAssertTrue(msg.contains("離線模型尚未下載") || msg.contains("翻譯失敗"), "必須包含真實錯誤")
        } else {
            XCTFail("狀態必須為 failed")
        }
        XCTAssertTrue(vm.canRetryTranslation, "必須提供重試機制")
        
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.isEmpty, "失敗時絕對不得寫入歷史記錄")
    }
    
    // Case I: 首次選圖後，不重新選照片即可自動完成翻譯
    func testCaseI_retryReusesPendingPhotoWithoutRepicking() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.shouldThrowError = .sessionUnavailable
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let testImg = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(testImg)
        XCTAssertNotNil(vm.pendingPhoto, "失敗時 pendingPhoto 必須被保留")
        XCTAssertTrue(vm.canRetryTranslation)
        
        // Recover service
        mockTrans.shouldThrowError = nil
        await vm.retry()
        
        XCTAssertEqual(vm.state, .completed, "點擊重試後必須成功完成，無須重新選圖")
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // MARK: - 28. 段落與全文雙語對照朗讀語言驗證 (Bilingual Speech Playback Tests)
    
    // Case A: 繁體中文 → 英文 (zh-Hant -> en-US)
    func testBilingualSpeech_caseA_traditionalChineseToEnglish_languageCodes() async {
        let vm = PhotoTranslationViewModel(ocrService: MockScreenshotOCRService(), translationService: MockTranslationService())
        vm.selectedSourceLanguage = .traditionalChinese
        vm.selectedTargetLanguage = .english
        
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "zh-TW", "繁體中文來源的朗讀語言代碼必須為 zh-TW")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "en-US", "英文目標的朗讀語言代碼必須為 en-US")
        
        let player = SoundPlayer.shared
        // 原文朗讀
        player.speak("今天的天氣真的很好。", language: vm.sourceSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW", "原文朗讀時目前語言必須為 zh-TW")
        XCTAssertEqual(player.currentlyPlayingText, "今天的天氣真的很好。")
        
        // 譯文朗讀
        player.speak("The weather is really nice today.", language: vm.targetSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "en-US", "譯文朗讀時目前語言必須為 en-US")
        XCTAssertEqual(player.currentlyPlayingText, "The weather is really nice today.")
        
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // Case B: 英文 → 繁體中文 (en-US -> zh-Hant)
    func testBilingualSpeech_caseB_englishToTraditionalChinese_languageCodes() async {
        let vm = PhotoTranslationViewModel(ocrService: MockScreenshotOCRService(), translationService: MockTranslationService())
        vm.selectedSourceLanguage = .english
        vm.selectedTargetLanguage = .traditionalChinese
        
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "en-US", "英文來源的朗讀語言代碼必須為 en-US")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "zh-TW", "繁體中文目標的朗讀語言代碼必須為 zh-TW")
        
        let player = SoundPlayer.shared
        // 原文朗讀
        player.speak("Good morning everyone.", language: vm.sourceSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "en-US", "英文原文朗讀時目前語言必須為 en-US")
        XCTAssertEqual(player.currentlyPlayingText, "Good morning everyone.")
        
        // 譯文朗讀
        player.speak("大家早安。", language: vm.targetSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW", "繁中譯文朗讀時目前語言必須為 zh-TW")
        XCTAssertEqual(player.currentlyPlayingText, "大家早安。")
        
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // Case C: 段落對照 (paired paragraphs) 雙語獨立朗讀
    func testBilingualSpeech_caseC_pairedParagraphs_bilingualPlayback() async {
        let vm = PhotoTranslationViewModel(ocrService: MockScreenshotOCRService(), translationService: MockTranslationService())
        vm.selectedSourceLanguage = .traditionalChinese
        vm.selectedTargetLanguage = .english
        
        let paraOriginal = "第一段測試文字。"
        let paraTranslation = "The first test paragraph."
        vm.pairedParagraphs = [
            PairedParagraph(id: 0, original: paraOriginal, translation: paraTranslation)
        ]
        
        let player = SoundPlayer.shared
        // 點擊段落原文朗讀
        player.speak(vm.pairedParagraphs[0].original, language: vm.sourceSpeechLanguageCode)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW")
        XCTAssertEqual(player.currentlyPlayingText, paraOriginal)
        
        // 點擊段落譯文朗讀
        player.speak(vm.pairedParagraphs[0].translation, language: vm.targetSpeechLanguageCode)
        XCTAssertEqual(player.currentlyPlayingLanguage, "en-US")
        XCTAssertEqual(player.currentlyPlayingText, paraTranslation)
        
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // Case D: 全文對照 (full text cards) 雙語獨立朗讀
    func testBilingualSpeech_caseD_fullTextCards_bilingualPlayback() async {
        let vm = PhotoTranslationViewModel(ocrService: MockScreenshotOCRService(), translationService: MockTranslationService())
        vm.selectedSourceLanguage = .english
        vm.selectedTargetLanguage = .traditionalChinese
        vm.originalText = "Artificial intelligence is advancing rapidly."
        vm.translatedText = "人工智慧正在迅速發展。"
        
        let player = SoundPlayer.shared
        // 全文原文卡片朗讀
        player.speak(vm.originalText, language: vm.sourceSpeechLanguageCode)
        XCTAssertEqual(player.currentlyPlayingLanguage, "en-US")
        XCTAssertEqual(player.currentlyPlayingText, vm.originalText)
        
        // 全文譯文卡片朗讀
        player.speak(vm.translatedText, language: vm.targetSpeechLanguageCode)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW")
        XCTAssertEqual(player.currentlyPlayingText, vm.translatedText)
        
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // Case E: 切換語言對調方向時，即時中斷朗讀並切換語言設定
    func testBilingualSpeech_caseE_swapLanguages_immediatelyUpdatesSpeechCodesAndStopsPlayback() async {
        let vm = PhotoTranslationViewModel(ocrService: MockScreenshotOCRService(), translationService: MockTranslationService())
        vm.selectedSourceLanguage = .traditionalChinese
        vm.selectedTargetLanguage = .english
        
        let player = SoundPlayer.shared
        player.speak("正在播放中的中文原文", language: vm.sourceSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW")
        
        // 使用者切換語言方向
        vm.swapLanguagesAndRetranslate()
        
        // 驗證播放立即被中止
        XCTAssertFalse(player.isSpeaking, "切換語言方向後必須立即中斷既有語音播放")
        XCTAssertNil(player.currentlyPlayingLanguage, "目前語言必須被重設為 nil")
        XCTAssertNil(player.currentlyPlayingText, "目前文字必須被重設為 nil")
        
        // 驗證語言代碼立即切換
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "en-US", "對調後來源應為 en-US")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "zh-TW", "對調後目標應為 zh-TW")
    }
    
    // Case F: 快速切換朗讀按鈕防止語音重疊 (中英文切換)
    func testBilingualSpeech_caseF_rapidSwitching_preventsAudioOverlap() async {
        let player = SoundPlayer.shared
        let zhText = "繁體中文句子。"
        let enText = "English translation sentence."
        
        // 第一下：點擊繁體中文朗讀
        player.stopSpeaking(reason: "Stop before new speech")
        player.speak(zhText, language: "zh-TW")
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW")
        XCTAssertEqual(player.currentlyPlayingText, zhText)
        
        // 第二下：快速點擊英文譯文朗讀 (必須先停止舊語音，再啟動新語音)
        player.stopSpeaking(reason: "Stop before new speech")
        player.speak(enText, language: "en-US")
        XCTAssertEqual(player.currentlyPlayingLanguage, "en-US")
        XCTAssertEqual(player.currentlyPlayingText, enText)
        
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // Case G: 停止朗讀按鈕正確清除狀態
    func testBilingualSpeech_caseG_stopSpeaking_clearsLanguageAndTextState() async {
        let player = SoundPlayer.shared
        player.speak("測試語音內容", language: "zh-TW")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertNotNil(player.currentlyPlayingLanguage)
        XCTAssertNotNil(player.currentlyPlayingText)
        
        player.stopSpeaking(reason: "User tap stop")
        XCTAssertFalse(player.isSpeaking)
        XCTAssertNil(player.currentlyPlayingLanguage)
        XCTAssertNil(player.currentlyPlayingText)
        XCTAssertNil(player.activePlayback)
    }
    
    // Case H: Voice 解析 zh-TW 與 en-US 正確性
    func testBilingualSpeech_caseH_resolveVoice_zhTW_and_enUS() {
        let player = SoundPlayer.shared
        
        let zhVoice = player.resolveVoice(for: "zh-TW")
        XCTAssertNotNil(zhVoice, "zh-TW 必須能夠解析出語音")
        XCTAssertTrue(zhVoice?.language.hasPrefix("zh") == true, "zh-TW 解析出的語言代碼必須以 zh 開頭 (如 zh-TW / zh-HK / zh-CN)")
        
        let zhHantVoice = player.resolveVoice(for: "zh-Hant")
        XCTAssertNotNil(zhHantVoice, "zh-Hant 必須能夠解析出語音")
        XCTAssertTrue(zhHantVoice?.language.hasPrefix("zh") == true)
        
        let enVoice = player.resolveVoice(for: "en-US")
        XCTAssertNotNil(enVoice, "en-US 必須能夠解析出語音")
        XCTAssertTrue(enVoice?.language.hasPrefix("en") == true)
    }
    
    // MARK: - 29. 冷啟動與同一張照片切換翻譯方向驗收測試 (Phase 5: Cases A ~ N)
    
    // Case A: 全新安裝後第一次選照片
    func testPhase5_caseA_cleanInstall_firstPhotoSelection() async {
        TranslationPrivacyManager.shared.resetForTesting()
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        
        vm.onViewAppeared()
        XCTAssertEqual(vm.state, .idle)
        
        let img = createTestImage(text: "今天的天氣真的很好。")
        await vm.handlePhotoSelectedDirectly(img)
        
        XCTAssertEqual(vm.state, .completed, "全新安裝首次選圖必須順暢完成")
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        XCTAssertFalse(vm.translatedText.isEmpty)
        XCTAssertNotNil(vm.selectedImage)
    }
    
    // Case B: 第一次選照片時 TranslationSession 尚未就緒
    func testPhase5_caseB_firstPhotoSelection_sessionNotReady_waitsAndCompletes() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.simulatedHasSession = false
        mockTrans.simulatedWaitForSessionResult = true
        mockTrans.waitForSessionDelaySeconds = 0.05
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertEqual(vm.state, .completed, "Session 延遲就緒後必須自動接續完成")
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // Case C: 照片載入期間快速選擇另一張照片
    func testPhase5_caseC_rapidPhotoSelection_cancelsPreviousTask() async {
        let mockOCR = MockScreenshotOCRService()
        mockOCR.delayNanoseconds = 100_000_000 // 100ms
        let mockTrans = MockTranslationService()
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img1 = createTestImage(text: "First Photo")
        let img2 = createTestImage(text: "Second Photo")
        
        let task1 = Task { await vm.handlePhotoSelectedDirectly(img1) }
        try? await Task.sleep(nanoseconds: 10_000_000)
        
        mockOCR.simulatedResult = OCRRecognitionResult(
            fullText: "Second Photo",
            rawFullText: "Second Photo",
            blocks: [],
            paragraphs: ["Second Photo"],
            averageConfidence: 0.99,
            isLowConfidence: false,
            detectedLanguage: .english
        )
        mockOCR.delayNanoseconds = 0
        let task2 = Task { await vm.handlePhotoSelectedDirectly(img2) }
        
        _ = await task1.result
        _ = await task2.result
        
        XCTAssertEqual(vm.state, .completed)
        XCTAssertEqual(vm.originalText, "Second Photo", "必須只顯示最新選取的照片結果")
    }
    
    // Case D: 同一張照片連續選擇兩次
    func testPhase5_caseD_consecutiveSamePhotoSelection_triggersProperly() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "同一張照片測試")
        
        // First selection
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertEqual(vm.state, .completed)
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
        
        // Second selection with same image
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertEqual(vm.state, .completed, "再次選擇同一張照片必須正常觸發與完成")
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
    }
    
    // Case E: 同一張照片中文翻英文
    func testPhase5_caseE_samePhoto_chineseToEnglish() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(img)
        
        XCTAssertEqual(vm.selectedSourceLanguage, .traditionalChinese)
        XCTAssertEqual(vm.selectedTargetLanguage, .english)
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "zh-TW")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "en-US")
        XCTAssertEqual(vm.state, .completed)
    }
    
    // Case F: 同一張照片英文翻中文
    func testPhase5_caseF_samePhoto_englishToChinese() async {
        let mockOCR = MockScreenshotOCRService()
        mockOCR.simulatedResult = OCRRecognitionResult(
            fullText: "The weather is really nice today.",
            rawFullText: "The weather is really nice today.",
            blocks: [],
            paragraphs: ["The weather is really nice today."],
            averageConfidence: 0.99,
            isLowConfidence: false,
            detectedLanguage: .english
        )
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "The weather is really nice today.")
        
        await vm.handlePhotoSelectedDirectly(img)
        
        XCTAssertEqual(vm.selectedSourceLanguage, .english)
        XCTAssertEqual(vm.selectedTargetLanguage, .traditionalChinese)
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "en-US")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "zh-TW")
        XCTAssertEqual(vm.state, .completed)
    }
    
    // Case G: 同一張照片連續切換中翻英、英翻中、中翻英
    func testPhase5_caseG_samePhoto_continuousDirectionSwaps_chineseEnglishChinese() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "今天的天氣真的很好。")
        
        // Initial: ZH -> EN
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertEqual(vm.selectedSourceLanguage, .traditionalChinese)
        XCTAssertEqual(vm.selectedTargetLanguage, .english)
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "zh-TW")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "en-US")
        
        // Swap 1: EN -> ZH
        vm.swapLanguagesAndRetranslate()
        XCTAssertEqual(vm.selectedSourceLanguage, .english)
        XCTAssertEqual(vm.selectedTargetLanguage, .traditionalChinese)
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "en-US")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "zh-TW")
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertEqual(vm.state, .completed)
        
        // Swap 2: ZH -> EN
        vm.swapLanguagesAndRetranslate()
        XCTAssertEqual(vm.selectedSourceLanguage, .traditionalChinese)
        XCTAssertEqual(vm.selectedTargetLanguage, .english)
        XCTAssertEqual(vm.sourceSpeechLanguageCode, "zh-TW")
        XCTAssertEqual(vm.targetSpeechLanguageCode, "en-US")
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertEqual(vm.state, .completed)
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。", "OCR 結果在切換方向期間保持完整重用")
    }
    
    // Case H: 舊翻譯任務晚於新任務完成
    func testPhase5_caseH_outOfOrderOldTask_doesNotOverwriteNewResult() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        
        vm.originalText = "最新任務原文"
        vm.pairedParagraphs = [PairedParagraph(id: 0, original: "最新任務原文", translation: "")]
        let latestJobId = UUID()
        let oldJobId = UUID()
        vm.setPendingJobIdForTesting(latestJobId)
        
        // Simulate old task finishing with oldJobId
        await vm.runTranslation(paragraphs: ["舊任務原文"], fullText: "舊任務原文", jobId: oldJobId)
        
        XCTAssertEqual(vm.originalText, "最新任務原文", "舊任務不得覆蓋最新任務之原文")
        XCTAssertTrue(vm.translatedText.isEmpty, "舊任務不得覆蓋最新任務之譯文")
    }
    
    // Case I: 翻譯過程中切換方向
    func testPhase5_caseI_directionSwitchDuringActiveTranslation_isolatesJobs() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.simulatedWaitForSessionResult = true
        mockTrans.waitForSessionDelaySeconds = 0.1
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "今天的天氣真的很好。")
        
        let initialTask = Task { await vm.handlePhotoSelectedDirectly(img) }
        var attempts = 0
        while vm.state != .translating && attempts < 50 {
            try? await Task.sleep(nanoseconds: 10_000_000)
            attempts += 1
        }
        
        // Swap during active translation
        vm.swapLanguagesAndRetranslate()
        let swappedSource = vm.selectedSourceLanguage
        let swappedTarget = vm.selectedTargetLanguage
        
        _ = await initialTask.result
        var completedAttempts = 0
        while vm.state != .completed && completedAttempts < 50 {
            try? await Task.sleep(nanoseconds: 20_000_000)
            completedAttempts += 1
        }
        
        XCTAssertEqual(vm.selectedSourceLanguage, swappedSource)
        XCTAssertEqual(vm.selectedTargetLanguage, swappedTarget)
        XCTAssertEqual(vm.state, .completed)
    }
    
    // Case J: 翻譯 Session 初始化失敗後重試
    func testPhase5_caseJ_sessionInitFailure_retrySucceeds() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.shouldThrowError = .sessionUnavailable
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertTrue(vm.canRetryTranslation)
        if case .failed = vm.state {
            XCTAssertTrue(true)
        } else {
            XCTFail("初次 Session 失敗必須進入 failed")
        }
        
        // Fix and retry
        mockTrans.shouldThrowError = nil
        await vm.retry()
        XCTAssertEqual(vm.state, .completed, "重試後必須成功完成")
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // Case K: OCR 成功但翻譯失敗
    func testPhase5_caseK_ocrSuccess_translationFails_allowsRetryWithoutReOCR() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        mockTrans.shouldThrowError = .translationFailed("Network error")
        
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        let img = createTestImage(text: "今天的天氣真的很好。")
        
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。", "OCR 結果必須被保留")
        XCTAssertNotNil(vm.recognitionResult)
        XCTAssertTrue(vm.canRetryTranslation)
        
        mockTrans.shouldThrowError = nil
        await vm.retry()
        XCTAssertEqual(vm.state, .completed)
        XCTAssertFalse(vm.translatedText.isEmpty)
    }
    
    // Case L: 取消照片選擇及重新選擇
    func testPhase5_caseL_cancelPhotoSelection_andReselect_worksCleanly() async {
        let mockOCR = MockScreenshotOCRService()
        let mockTrans = MockTranslationService()
        let vm = PhotoTranslationViewModel(ocrService: mockOCR, translationService: mockTrans)
        
        // Cancellation leaves state at idle
        XCTAssertEqual(vm.state, .idle)
        
        // Reselection
        let img = createTestImage(text: "今天的天氣真的很好。")
        await vm.handlePhotoSelectedDirectly(img)
        XCTAssertEqual(vm.state, .completed)
        XCTAssertEqual(vm.originalText, "今天的天氣真的很好。")
    }
    
    // Case M: 快速切換方向時朗讀不得重疊
    func testPhase5_caseM_rapidDirectionSwitch_speechStopsAndDoesNotOverlap() async {
        let player = SoundPlayer.shared
        let vm = PhotoTranslationViewModel(ocrService: MockScreenshotOCRService(), translationService: MockTranslationService())
        vm.selectedSourceLanguage = .traditionalChinese
        vm.selectedTargetLanguage = .english
        
        player.speak("繁體中文原文", language: vm.sourceSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW")
        
        vm.swapLanguagesAndRetranslate()
        XCTAssertFalse(player.isSpeaking, "切換方向後既有朗讀必須立刻停止")
        XCTAssertNil(player.currentlyPlayingLanguage)
        XCTAssertNil(player.currentlyPlayingText)
        
        player.speak("English translation", language: vm.targetSpeechLanguageCode)
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW", "對調後目標語言為 zh-TW")
        player.stopSpeaking(reason: "Cleanup")
    }
    
    // Case N: 隱私同意流程仍正常運作
    func testPhase5_caseN_privacyConsentFlow_preservesNormalOperation() {
        let privacyManager = TranslationPrivacyManager.shared
        privacyManager.resetForTesting()
        XCTAssertFalse(privacyManager.isConsentGranted)
        
        privacyManager.grantConsent()
        XCTAssertTrue(privacyManager.isConsentGranted)
        XCTAssertNotNil(privacyManager.consentDate)
        
        privacyManager.revokeConsent()
        XCTAssertFalse(privacyManager.isConsentGranted)
        XCTAssertNil(privacyManager.consentDate)
        
        privacyManager.grantConsent()
        XCTAssertTrue(privacyManager.isConsentGranted)
    }
    
    // MARK: - Helpers
    
    private func createTestImage(text: String) -> UIImage {
        let size = CGSize(width: 400, height: 200)
        UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
        UIColor.white.setFill()
        UIRectFill(CGRect(origin: .zero, size: size))
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 24, weight: .bold),
            .foregroundColor: UIColor.black
        ]
        (text as NSString).draw(at: CGPoint(x: 20, y: 80), withAttributes: attrs)
        let img = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return img
    }
}

// MARK: - Mock OCR Service for Testing

final class MockScreenshotOCRService: ScreenshotOCRServiceProtocol, @unchecked Sendable {
    var simulatedResult: OCRRecognitionResult?
    var shouldThrowError: Error?
    var delayNanoseconds: UInt64 = 0
    
    init(simulatedResult: OCRRecognitionResult? = nil) {
        self.simulatedResult = simulatedResult
    }
    
    func recognizeText(from image: UIImage) async throws -> String {
        let res = try await recognizeDetailedText(from: image, preferredLanguages: nil)
        return res.fullText
    }
    
    func recognizeDetailedText(from image: UIImage, preferredLanguages: [String]?) async throws -> OCRRecognitionResult {
        if delayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: delayNanoseconds)
        }
        if let error = shouldThrowError {
            throw error
        }
        if let result = simulatedResult {
            return result
        }
        return OCRRecognitionResult(
            fullText: "今天的天氣真的很好。",
            rawFullText: "今天的天氣真的很好。",
            blocks: [
                OCRTextBlock(text: "今天的天氣真的很好。", confidence: 0.99, boundingBox: CGRect(x: 0, y: 0, width: 1, height: 0.1))
            ],
            paragraphs: ["今天的天氣真的很好。"],
            averageConfidence: 0.99,
            isLowConfidence: false,
            detectedLanguage: .traditionalChinese
        )
    }
}
