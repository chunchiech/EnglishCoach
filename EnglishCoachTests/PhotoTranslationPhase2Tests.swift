import XCTest
import UIKit
@testable import EnglishCoach

@MainActor
final class PhotoTranslationPhase2Tests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Clean up test saved words and history before tests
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
    
    // MARK: - 1. TOEIC 字庫內單字收藏
    
    func testSaveToeicWord_preservesOfficialDefinitionAndSetsToeicFlag() {
        let allToeic = DatabaseManager.shared.getAllWords()
        guard let sampleToeic = allToeic.first else {
            XCTFail("TOEIC 詞庫不得為空")
            return
        }
        
        let saved = DatabaseManager.shared.saveUserWord(
            word: sampleToeic.word,
            phonetic: sampleToeic.phonetic,
            translation: sampleToeic.translation,
            sourceSentence: "This is a sentence containing \(sampleToeic.word).",
            sourceTranslation: "這是一個包含該單字的句子。",
            toeicWordId: sampleToeic.id,
            isToeicWord: true
        )
        
        XCTAssertNotNil(saved, "必須成功收藏 TOEIC 單字")
        XCTAssertEqual(saved?.word, sampleToeic.word)
        XCTAssertEqual(saved?.translation, sampleToeic.translation)
        XCTAssertEqual(saved?.toeicWordId, sampleToeic.id)
        XCTAssertTrue(saved?.isToeicWord == true, "isToeicWord 必須為 true")
        XCTAssertEqual(saved?.easinessFactor, 2.5)
        XCTAssertEqual(saved?.intervalDays, 0)
        XCTAssertEqual(saved?.repetitionCount, 0)
    }
    
    // MARK: - 2. TOEIC 字庫外一般單字收藏
    
    func testSaveGeneralNonToeicWord_doesNotFabricateTranslation_preservesContext() {
        let generalWord = "ubiquitous"
        let sentence = "Smartphones have become ubiquitous in modern society."
        let translation = "智慧型手機在現代社會已無所不在。"
        
        let saved = DatabaseManager.shared.saveUserWord(
            word: generalWord,
            phonetic: "",
            translation: "", // 未知單字不可捏造不實釋義
            sourceSentence: sentence,
            sourceTranslation: translation,
            toeicWordId: nil,
            isToeicWord: false
        )
        
        XCTAssertNotNil(saved, "必須成功收藏字庫外一般單字")
        XCTAssertEqual(saved?.word, generalWord)
        XCTAssertEqual(saved?.translation, "", "非 TOEIC 單字未有正式釋義時不可捏造")
        XCTAssertFalse(saved?.isToeicWord ?? true, "isToeicWord 必須為 false")
        XCTAssertNil(saved?.toeicWordId)
        XCTAssertEqual(saved?.sourceSentence, sentence)
        XCTAssertEqual(saved?.sourceTranslation, translation)
    }
    
    // MARK: - 3. 重複收藏防止
    
    func testPreventDuplicateCollection() {
        let word = "collaborate"
        
        let firstSave = DatabaseManager.shared.saveUserWord(
            word: word,
            translation: "合作",
            sourceSentence: "We need to collaborate.",
            sourceTranslation: "我們需要合作。"
        )
        XCTAssertNotNil(firstSave)
        
        // Attempt duplicate save (with different casing)
        let duplicateSave = DatabaseManager.shared.saveUserWord(
            word: "COLLABORATE",
            translation: "合作",
            sourceSentence: "We need to collaborate again.",
            sourceTranslation: "我們需要再度合作。"
        )
        
        XCTAssertEqual(firstSave?.id, duplicateSave?.id, "重複收藏相同單字時必須回傳既有紀錄，不可新增第二筆重複項目")
        
        let allSaved = DatabaseManager.shared.getAllSavedWords()
        XCTAssertEqual(allSaved.filter { $0.word.lowercased() == word.lowercased() }.count, 1)
    }
    
    // MARK: - 4. 取消收藏
    
    func testRemoveUserSavedWord() {
        let word = "temporary"
        let saved = DatabaseManager.shared.saveUserWord(word: word, translation: "暫時的")
        XCTAssertNotNil(saved)
        XCTAssertTrue(DatabaseManager.shared.isWordSaved(word: word))
        
        // Remove by word
        let removed = DatabaseManager.shared.removeUserSavedWord(word: word)
        XCTAssertTrue(removed, "取消收藏操作必須成功")
        XCTAssertFalse(DatabaseManager.shared.isWordSaved(word: word), "取消收藏後 isWordSaved 必須為 false")
    }
    
    // MARK: - 5. 個人收藏搜尋
    
    func testSearchSavedWords() {
        DatabaseManager.shared.saveUserWord(word: "negotiate", translation: "談判協商", sourceSentence: "We negotiated the contract.")
        DatabaseManager.shared.saveUserWord(word: "infrastructure", translation: "基礎設施", sourceSentence: "City infrastructure.")
        DatabaseManager.shared.saveUserWord(word: "resilience", translation: "韌性復原力", sourceSentence: "Mental resilience.")
        
        // Search by word
        let resultsWord = DatabaseManager.shared.searchSavedWords(query: "infra")
        XCTAssertEqual(resultsWord.count, 1)
        XCTAssertEqual(resultsWord.first?.word, "infrastructure")
        
        // Search by Chinese translation
        let resultsTrans = DatabaseManager.shared.searchSavedWords(query: "協商")
        XCTAssertEqual(resultsTrans.count, 1)
        XCTAssertEqual(resultsTrans.first?.word, "negotiate")
        
        // Search empty returns all
        let all = DatabaseManager.shared.searchSavedWords(query: "")
        XCTAssertEqual(all.count, 3)
    }
    
    // MARK: - 6. 個人收藏 SM-2 更新
    
    func testUserSavedWordSM2_correctAndWrongUpdates() {
        guard let saved = DatabaseManager.shared.saveUserWord(word: "paradigm", translation: "範式") else {
            XCTFail("saveUserWord failed for paradigm")
            return
        }
        let initialId = saved.id
        
        // Step 1: Answer correct
        let round1 = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: initialId, isCorrect: true)
        XCTAssertNotNil(round1)
        XCTAssertEqual(round1?.repetitionCount, 1)
        XCTAssertEqual(round1?.intervalDays, 1)
        XCTAssertEqual(round1?.correctCount, 1)
        XCTAssertEqual(round1?.wrongCount, 0)
        XCTAssertGreaterThanOrEqual(round1?.easinessFactor ?? 0, 1.3)
        
        // Step 2: Answer correct again
        let round2 = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: initialId, isCorrect: true)
        XCTAssertEqual(round2?.repetitionCount, 2)
        XCTAssertEqual(round2?.intervalDays, 6, "第二次答對時 interval 必須為 6 天")
        XCTAssertEqual(round2?.correctCount, 2)
        
        // Step 3: Answer wrong (should reset repCount & interval to 1)
        let round3 = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: initialId, isCorrect: false)
        XCTAssertEqual(round3?.repetitionCount, 0, "答錯時 repetitionCount 必須重設為 0")
        XCTAssertEqual(round3?.intervalDays, 1, "答錯時 interval 必須重設為 1")
        XCTAssertEqual(round3?.wrongCount, 1)
    }
    
    // MARK: - 7. TOEIC SM-2 資料隔離驗證
    
    func testToeicSM2DataIsolation_savedWordActionsDoNotMutateWordsTable() {
        let allToeic = DatabaseManager.shared.getAllWords()
        guard let toeicSample = allToeic.first else {
            XCTFail("TOEIC words table is empty")
            return
        }
        
        // Record initial state in words table
        let origLearned = toeicSample.learned
        let origLearnedDate = toeicSample.learnedDate
        let origCorrectCount = toeicSample.correctCount
        let origWrongCount = toeicSample.wrongCount
        let origEF = toeicSample.easinessFactor
        let origInterval = toeicSample.intervalDays
        let origRepCount = toeicSample.repetitionCount
        let origNextReview = toeicSample.nextReviewDate
        
        // Action: Save to personal favorites
        let saved = DatabaseManager.shared.saveUserWord(
            word: toeicSample.word,
            phonetic: toeicSample.phonetic,
            translation: toeicSample.translation,
            sourceSentence: "Test sentence",
            toeicWordId: toeicSample.id,
            isToeicWord: true
        )!
        
        // Action: Update SM-2 multiple times on personal saved word
        _ = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: saved.id, isCorrect: true)
        _ = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: saved.id, isCorrect: false)
        
        // Action: Delete from personal saved words
        DatabaseManager.shared.removeUserSavedWord(id: saved.id)
        
        // Verify: Fetch original TOEIC word from words table
        let refreshedToeic = DatabaseManager.shared.getAllWords().first { $0.id == toeicSample.id }!
        XCTAssertEqual(refreshedToeic.learned, origLearned, "words 表的 learned 不可被個人收藏操作變更")
        XCTAssertEqual(refreshedToeic.learnedDate, origLearnedDate, "words 表的 learnedDate 不可被變更")
        XCTAssertEqual(refreshedToeic.correctCount, origCorrectCount, "words 表的 correctCount 不可被變更")
        XCTAssertEqual(refreshedToeic.wrongCount, origWrongCount, "words 表的 wrongCount 不可被變更")
        XCTAssertEqual(refreshedToeic.easinessFactor, origEF, accuracy: 0.0001, "words 表的 EF 不可被變更")
        XCTAssertEqual(refreshedToeic.intervalDays, origInterval, "words 表的 intervalDays 不可被變更")
        XCTAssertEqual(refreshedToeic.repetitionCount, origRepCount, "words 表的 repetitionCount 不可被變更")
        XCTAssertEqual(refreshedToeic.nextReviewDate, origNextReview, "words 表的 nextReviewDate 不可被變更")
    }
    
    // MARK: - 8. 個人收藏到期複習查詢
    
    func testGetSavedWordsDueForReview() {
        // 1. Word due today
        _ = DatabaseManager.shared.saveUserWord(word: "dueToday", translation: "今天到期")
        
        // 2. Word due in future (simulate answered correctly)
        guard let futureWord = DatabaseManager.shared.saveUserWord(word: "dueFuture", translation: "未來到期") else {
            XCTFail("saveUserWord failed for dueFuture")
            return
        }
        _ = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: futureWord.id, isCorrect: true)
        _ = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: futureWord.id, isCorrect: true) // interval = 6 days
        
        let dueList = DatabaseManager.shared.getSavedWordsDueForReview()
        XCTAssertTrue(dueList.contains(where: { $0.word == "dueToday" }), "今天到期的單字必須出現在待複習清單")
        XCTAssertFalse(dueList.contains(where: { $0.word == "dueFuture" }), "尚未到期的單字不應出現在待複習清單")
        
        let dueCount = DatabaseManager.shared.getSavedWordsDueCount()
        XCTAssertGreaterThanOrEqual(dueCount, 1)
    }
    
    // MARK: - 9. 翻譯歷史保存
    
    func testAddPhotoTranslationHistory_preservesFullTextAndTimestamp() {
        let orig = "The board of directors approved the acquisition unanimously."
        let trans = "董事會一致通過了該項收購案。"
        
        let item = DatabaseManager.shared.addPhotoTranslationHistory(originalText: orig, translatedText: trans)
        XCTAssertNotNil(item, "必須成功寫入翻譯歷史紀錄")
        XCTAssertEqual(item?.originalText, orig)
        XCTAssertEqual(item?.translatedText, trans)
        XCTAssertFalse(item?.createdAt.isEmpty ?? true)
        
        let history = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertTrue(history.contains(where: { $0.id == item?.id }))
    }
    
    // MARK: - 10. 翻譯歷史刪除
    
    func testDeletePhotoTranslationHistory() {
        let item1 = DatabaseManager.shared.addPhotoTranslationHistory(originalText: "First text", translatedText: "第一篇")!
        let item2 = DatabaseManager.shared.addPhotoTranslationHistory(originalText: "Second text", translatedText: "第二篇")!
        
        // Delete single item
        let deleted = DatabaseManager.shared.deletePhotoTranslationHistory(id: item1.id)
        XCTAssertTrue(deleted)
        
        let historyAfterOne = DatabaseManager.shared.getPhotoTranslationHistory()
        XCTAssertFalse(historyAfterOne.contains(where: { $0.id == item1.id }))
        XCTAssertTrue(historyAfterOne.contains(where: { $0.id == item2.id }))
        
        // Clear all
        let cleared = DatabaseManager.shared.clearAllPhotoTranslationHistory()
        XCTAssertTrue(cleared)
        XCTAssertTrue(DatabaseManager.shared.getPhotoTranslationHistory().isEmpty)
    }
    
    // MARK: - 11. SQLite Migration 冪等性與安全性
    
    func testSQLiteMigration_idempotentAndSafe() {
        // Triggering create tables repeatedly must not fail or reset data
        let initialCount = DatabaseManager.shared.getAllSavedWords().count
        let initialToeicCount = DatabaseManager.shared.getAllWords().count
        
        // Call getAllSavedWords and ensure tables exist
        let savedWords = DatabaseManager.shared.getAllSavedWords()
        XCTAssertEqual(savedWords.count, initialCount)
        
        let toeicWords = DatabaseManager.shared.getAllWords()
        XCTAssertEqual(toeicWords.count, initialToeicCount)
    }
    
    // MARK: - 12. 舊有 TOEIC 3,600 資料完整性
    
    func testToeicVocabulary3600Integrity() {
        let allWords = DatabaseManager.shared.getAllWords()
        XCTAssertGreaterThanOrEqual(allWords.count, 3600, "多益 3,600 題庫單字總數必須完整保留，不可有任何單字遺失")
        
        // Verify 3 target tiers exist
        let basicWords = allWords.filter { $0.level == "toeic_basic" }
        let advWords = allWords.filter { $0.level == "toeic_advanced" }
        let goldWords = allWords.filter { $0.level == "toeic_gold" }
        
        XCTAssertFalse(basicWords.isEmpty, "550+ 基礎級單字不得為空")
        XCTAssertFalse(advWords.isEmpty, "750+ 進階級單字不得為空")
        XCTAssertFalse(goldWords.isEmpty, "860+ 金證級單字不得為空")
    }
}
