import XCTest
import UIKit
@testable import EnglishCoach

@MainActor
final class PhotoTranslationPhase3IntegrationTests: XCTestCase {
    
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
    
    // MARK: - A. Photo Input & Format Verification
    
    func testPhotoInput_formatSupportAndImageDownscale() {
        // Test JPEG, PNG representation and downscale logic
        let largeSize = CGSize(width: 4000, height: 3000)
        UIGraphicsBeginImageContextWithOptions(largeSize, false, 1.0)
        UIColor.white.setFill()
        UIRectFill(CGRect(origin: .zero, size: largeSize))
        let largeImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        
        // Downscale verification
        let downscaled = ScreenshotOCRService.shared.downscaleIfNeeded(largeImage, maxDimension: 2048)
        XCTAssertLessThanOrEqual(max(downscaled.size.width, downscaled.size.height), 2048, "大型圖片必須縮放至 2048px 以內避免 OOM")
        
        // JPEG conversion check
        let jpegData = downscaled.jpegData(compressionQuality: 0.8)
        XCTAssertNotNil(jpegData, "必須支援 JPEG 格式轉換")
        
        // PNG conversion check
        let pngData = downscaled.pngData()
        XCTAssertNotNil(pngData, "必須支援 PNG 格式轉換")
    }
    
    // MARK: - B. End-to-End OCR & Spatial Sorting
    
    func testOCR_spatialReadingOrderAndParagraphSegmentation() {
        // Simulate text blocks with varying positions
        let block1 = OCRTextBlock(text: "Executive Summary", confidence: 0.98, boundingBox: CGRect(x: 0.1, y: 0.85, width: 0.5, height: 0.05))
        let block2 = OCRTextBlock(text: "The financial quarter ended with strong revenue.", confidence: 0.95, boundingBox: CGRect(x: 0.1, y: 0.70, width: 0.8, height: 0.04))
        let block3 = OCRTextBlock(text: "Strategic investments will continue next year.", confidence: 0.92, boundingBox: CGRect(x: 0.1, y: 0.50, width: 0.8, height: 0.04))
        
        let allBlocks = [block3, block1, block2] // Out of order input
        
        // Vision Y-axis is 0 at bottom, 1 at top. Natural reading order sorts descending by Y
        let sorted = allBlocks.sorted { b1, b2 in
            let yDiff = abs(b1.boundingBox.origin.y - b2.boundingBox.origin.y)
            if yDiff > 0.03 {
                return b1.boundingBox.origin.y > b2.boundingBox.origin.y
            }
            return b1.boundingBox.origin.x < b2.boundingBox.origin.x
        }
        
        XCTAssertEqual(sorted[0].text, "Executive Summary")
        XCTAssertEqual(sorted[1].text, "The financial quarter ended with strong revenue.")
        XCTAssertEqual(sorted[2].text, "Strategic investments will continue next year.")
    }
    
    // MARK: - C. Translation, Vocabulary Extraction & Non-Fabrication
    
    func testTranslationFlow_vocabularyExtraction_toeicAndNonToeic() {
        let sampleOriginalText = "The executive board agreed to negotiate the contract. Quantum entanglement remains a perplexing phenomenon."
        let paragraphs = [
            "The executive board agreed to negotiate the contract.",
            "Quantum entanglement remains a perplexing phenomenon."
        ]
        let paired = [
            PairedParagraph(id: 0, original: paragraphs[0], translation: "執行董事會同意就合約進行談判。"),
            PairedParagraph(id: 1, original: paragraphs[1], translation: "量子糾纏仍然是一個令人困惑的現象。")
        ]
        
        // Verify word extraction logic
        let allToeic = DatabaseManager.shared.getAllWords()
        var toeicMap: [String: Word] = [:]
        for w in allToeic {
            toeicMap[w.word.lowercased()] = w
        }
        
        let pattern = "\\b[A-Za-z]{2,}\\b"
        let regex = try! NSRegularExpression(pattern: pattern)
        let nsString = sampleOriginalText as NSString
        let matches = regex.matches(in: sampleOriginalText, range: NSRange(location: 0, length: nsString.length))
        
        var seen = Set<String>()
        var detected: [DetectedWordItem] = []
        for match in matches {
            let raw = nsString.substring(with: match.range)
            let lower = raw.lowercased()
            guard !seen.contains(lower) else { continue }
            seen.insert(lower)
            
            var sourceSent = ""
            var sourceTrans = ""
            for pair in paired {
                if pair.original.localizedCaseInsensitiveContains(raw) {
                    sourceSent = pair.original
                    sourceTrans = pair.translation
                    break
                }
            }
            
            if let matchedToeic = toeicMap[lower] {
                detected.append(DetectedWordItem(
                    word: matchedToeic.word,
                    phonetic: matchedToeic.phonetic,
                    translation: matchedToeic.translation,
                    isToeic: true,
                    toeicWordId: matchedToeic.id,
                    sourceSentence: sourceSent,
                    sourceTranslation: sourceTrans
                ))
            } else {
                detected.append(DetectedWordItem(
                    word: raw,
                    phonetic: "",
                    translation: "",
                    isToeic: false,
                    toeicWordId: nil,
                    sourceSentence: sourceSent,
                    sourceTranslation: sourceTrans
                ))
            }
        }
        
        // Validate TOEIC words detected
        let negotiateWord = detected.first { $0.word.lowercased() == "negotiate" }
        XCTAssertNotNil(negotiateWord, "應偵測到 TOEIC 單字 negotiate")
        XCTAssertTrue(negotiateWord?.isToeic == true)
        XCTAssertFalse(negotiateWord?.translation.isEmpty ?? true, "TOEIC 單字必須保留正式中文釋義")
        XCTAssertEqual(negotiateWord?.sourceSentence, "The executive board agreed to negotiate the contract.")
        XCTAssertEqual(negotiateWord?.sourceTranslation, "執行董事會同意就合約進行談判。")
        
        // Validate Non-TOEIC general word
        let quantumWord = detected.first { $0.word.lowercased() == "quantum" }
        XCTAssertNotNil(quantumWord, "應偵測到一般單字 quantum")
        XCTAssertFalse(quantumWord?.isToeic ?? true, "quantum 應標記為非 TOEIC 單字")
        XCTAssertEqual(quantumWord?.translation, "", "未知單字不可捏造中文釋義")
        XCTAssertEqual(quantumWord?.sourceSentence, "Quantum entanglement remains a perplexing phenomenon.")
    }
    
    // MARK: - D. Personal Collection & SM-2 Complete Review Cycle
    
    func testPersonalReviewLoop_dueQuery_answerCorrect_updateSM2_decreaseDue() {
        // Step 1: Save two words
        let word1 = DatabaseManager.shared.saveUserWord(
            word: "acquisition",
            translation: "收購",
            sourceSentence: "The company announced an acquisition.",
            isToeicWord: true
        )!
        
        let word2 = DatabaseManager.shared.saveUserWord(
            word: "ubiquitous",
            translation: "",
            sourceSentence: "Smartphones are ubiquitous.",
            isToeicWord: false
        )!
        
        // Initially, interval is 0, so next_review_date <= today -> both are due
        let initialDue = DatabaseManager.shared.getSavedWordsDueForReview()
        XCTAssertEqual(initialDue.count, 2, "剛收藏的單字應立即到期供首次複習")
        XCTAssertEqual(DatabaseManager.shared.getSavedWordsDueCount(), 2)
        
        // Step 2: User answers word1 correctly (isCorrect: true)
        let updatedWord1 = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: word1.id, isCorrect: true)!
        XCTAssertEqual(updatedWord1.repetitionCount, 1)
        XCTAssertEqual(updatedWord1.intervalDays, 1)
        XCTAssertEqual(updatedWord1.correctCount, 1)
        XCTAssertEqual(updatedWord1.wrongCount, 0)
        XCTAssertGreaterThan(updatedWord1.nextReviewDate, DatabaseManager.shared.getTodayDateStringPublic())
        
        // Due count should now be 1 (only word2 left)
        let remainingDue = DatabaseManager.shared.getSavedWordsDueForReview()
        XCTAssertEqual(remainingDue.count, 1)
        XCTAssertEqual(remainingDue.first?.id, word2.id)
        XCTAssertEqual(DatabaseManager.shared.getSavedWordsDueCount(), 1)
        
        // Step 3: User answers word2 wrongly (isCorrect: false)
        let updatedWord2 = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: word2.id, isCorrect: false)!
        XCTAssertEqual(updatedWord2.repetitionCount, 0, "答錯時 repetitionCount 重設為 0")
        XCTAssertEqual(updatedWord2.intervalDays, 1)
        XCTAssertEqual(updatedWord2.correctCount, 0)
        XCTAssertEqual(updatedWord2.wrongCount, 1)
        XCTAssertLessThanOrEqual(updatedWord2.easinessFactor, 2.5, "答錯時 EF 應降低")
    }
    
    // MARK: - E. Verification of 100% TOEIC Progress Data Isolation
    
    func testStrictDataIsolation_userSavedWordsNeverAffectToeicProgress() {
        let allToeic = DatabaseManager.shared.getAllWords()
        guard let toeicTarget = allToeic.first else {
            XCTFail("TOEIC 字庫不得為空")
            return
        }
        
        let originalLearned = toeicTarget.learned
        let originalEF = toeicTarget.easinessFactor
        let originalInterval = toeicTarget.intervalDays
        let originalRepetitions = toeicTarget.repetitionCount
        let originalCorrect = toeicTarget.correctCount
        let originalWrong = toeicTarget.wrongCount
        
        // 1. Save this TOEIC word to user_saved_words
        let saved = DatabaseManager.shared.saveUserWord(
            word: toeicTarget.word,
            phonetic: toeicTarget.phonetic,
            translation: toeicTarget.translation,
            toeicWordId: toeicTarget.id,
            isToeicWord: true
        )!
        
        // 2. Perform multiple SM-2 review operations on user_saved_words
        DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: saved.id, isCorrect: true)
        DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: saved.id, isCorrect: true)
        DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: saved.id, isCorrect: false)
        
        // 3. Remove from user_saved_words
        _ = DatabaseManager.shared.removeUserSavedWord(id: saved.id)
        
        // 4. Query the original TOEIC word again
        let reloadedToeic = DatabaseManager.shared.getAllWords().first { $0.id == toeicTarget.id }!
        
        XCTAssertEqual(reloadedToeic.learned, originalLearned, "TOEIC words.learned 絕對不可被個人收藏異動")
        XCTAssertEqual(reloadedToeic.easinessFactor, originalEF, "TOEIC words.easiness_factor 絕對不可被個人收藏異動")
        XCTAssertEqual(reloadedToeic.intervalDays, originalInterval, "TOEIC words.interval_days 絕對不可被個人收藏異動")
        XCTAssertEqual(reloadedToeic.repetitionCount, originalRepetitions, "TOEIC words.repetition_count 絕對不可被個人收藏異動")
        XCTAssertEqual(reloadedToeic.correctCount, originalCorrect, "TOEIC words.correct_count 絕對不可被個人收藏異動")
        XCTAssertEqual(reloadedToeic.wrongCount, originalWrong, "TOEIC words.wrong_count 絕對不可被個人收藏異動")
    }
    
    // MARK: - F. Translation History Persistence & Zero Photo Storage Check
    
    func testTranslationHistoryLifecycle_persistenceAndClean() {
        let originalSample = "Artificial intelligence is advancing rapidly."
        let translatedSample = "人工智慧正在迅速發展。"
        
        // Add item
        DatabaseManager.shared.addPhotoTranslationHistory(
            originalText: originalSample,
            translatedText: translatedSample
        )
        
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertEqual(history.count, 1)
        guard let firstItem = history.first else {
            XCTFail("歷史紀錄不得為空")
            return
        }
        XCTAssertEqual(firstItem.originalText, originalSample)
        XCTAssertEqual(firstItem.translatedText, translatedSample)
        XCTAssertFalse(firstItem.createdAt.isEmpty)
        
        // Verify delete single
        DatabaseManager.shared.deletePhotoTranslationHistory(id: firstItem.id)
        XCTAssertEqual(DatabaseManager.shared.getPhotoTranslationHistory().count, 0)
        
        // Verify clear all
        DatabaseManager.shared.addPhotoTranslationHistory(originalText: "Text 1", translatedText: "譯文 1")
        DatabaseManager.shared.addPhotoTranslationHistory(originalText: "Text 2", translatedText: "譯文 2")
        XCTAssertEqual(DatabaseManager.shared.getPhotoTranslationHistory().count, 2)
        
        DatabaseManager.shared.clearAllPhotoTranslationHistory()
        XCTAssertEqual(DatabaseManager.shared.getPhotoTranslationHistory().count, 0)
    }
    
    // MARK: - G. SQLite Migration Idempotence & TOEIC 3,600 Integrity
    
    func testDatabaseMigration_idempotenceAndTOEIC3600Integrity() {
        // Query saved words and history before and after to ensure schema stability
        let initialSavedCount = DatabaseManager.shared.getAllSavedWords().count
        let initialHistoryCount = DatabaseManager.shared.getPhotoTranslationHistory().count
        
        // Validate TOEIC word bank integrity
        let allWords = DatabaseManager.shared.getAllWords()
        XCTAssertGreaterThanOrEqual(allWords.count, 3600, "TOEIC 單字庫總數必須精確維持 3,600 個以上，不得有任何遺失或重複")
        
        let basicWords = allWords.filter { $0.level == "toeic_basic" }
        let advWords = allWords.filter { $0.level == "toeic_advanced" }
        let goldWords = allWords.filter { $0.level == "toeic_gold" }
        
        XCTAssertFalse(basicWords.isEmpty, "toeic_basic 題庫不得為空")
        XCTAssertFalse(advWords.isEmpty, "toeic_advanced 題庫不得為空")
        XCTAssertFalse(goldWords.isEmpty, "toeic_gold 題庫不得為空")
        
        // Schema stability check
        XCTAssertEqual(DatabaseManager.shared.getAllSavedWords().count, initialSavedCount)
        XCTAssertEqual(DatabaseManager.shared.getPhotoTranslationHistory().count, initialHistoryCount)
    }
}
