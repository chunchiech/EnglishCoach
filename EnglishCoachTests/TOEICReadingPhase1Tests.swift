import XCTest
@testable import EnglishCoach

@MainActor
final class TOEICReadingPhase1Tests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Clear test records
        TOEICReadingRecordManager.shared.resetRecords(for: .part5)
    }
    
    override func tearDown() {
        TOEICReadingRecordManager.shared.resetRecords(for: .part5)
        super.tearDown()
    }
    
    // MARK: - Test 1: 100 道 Part 5 題目全部載入（含原有 30 題）
    func testAll30QuestionsLoaded() {
        let bank = TOEICReadingBank.shared
        let part5Questions = bank.getQuestions(for: .part5)
        XCTAssertEqual(part5Questions.count, 100, "Part 5 should contain 100 questions in the expanded M8 bank.")
    }
    
    // MARK: - Test 2: 每道題目均有唯一 ID
    func testUniqueQuestionIDs() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        let ids = questions.map { $0.id }
        let uniqueIDs = Set(ids)
        XCTAssertEqual(ids.count, uniqueIDs.count, "All Part 5 question IDs must be unique.")
        
        for i in 1...100 {
            let expectedID = String(format: "p5_%02d", i)
            XCTAssertTrue(uniqueIDs.contains(expectedID), "Expected ID \(expectedID) should be present.")
        }
    }
    
    // MARK: - Test 3: 每道題目都有四個選項
    func testExactlyFourOptionsPerQuestion() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        for q in questions {
            XCTAssertEqual(q.options.count, 4, "Question \(q.id) must have exactly 4 options.")
            for (idx, opt) in q.options.enumerated() {
                XCTAssertFalse(opt.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) option \(idx) must not be empty.")
            }
        }
    }
    
    // MARK: - Test 4: 正確答案索引均在合法範圍
    func testCorrectAnswerIndexInRange() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        for q in questions {
            XCTAssertTrue(q.correctIndex >= 0 && q.correctIndex < q.options.count, "Question \(q.id) correct index \(q.correctIndex) must be within 0..<4.")
            XCTAssertFalse(q.correctAnswerText.isEmpty, "Question \(q.id) correct answer text must not be empty.")
            XCTAssertEqual(q.correctAnswerText, q.options[q.correctIndex], "Question \(q.id) correctAnswerText must match option at correctIndex.")
        }
    }
    
    // MARK: - Test 5: 每道題目都有繁體中文翻譯
    func testTranslationsPresent() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        for q in questions {
            XCTAssertFalse(q.translationZh.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) must have Traditional Chinese translation.")
            XCTAssertEqual(q.optionTranslationsZh.count, 4, "Question \(q.id) must have 4 option translations.")
            for (idx, optTrans) in q.optionTranslationsZh.enumerated() {
                XCTAssertFalse(optTrans.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) option translation \(idx) must not be empty.")
            }
        }
    }
    
    // MARK: - Test 6: 每道題目都有詳細解析
    func testDetailedExplanationPresent() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        for q in questions {
            XCTAssertFalse(q.explanationZh.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) must have detailed explanation.")
            XCTAssertGreaterThan(q.explanationZh.count, 15, "Question \(q.id) explanation should be comprehensive.")
        }
    }
    
    // MARK: - Test 7: 每道題目都有四個選項解析
    func testOptionExplanationsPresent() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        for q in questions {
            XCTAssertEqual(q.optionExplanationsZh.count, 4, "Question \(q.id) must have 4 option explanations.")
            for (idx, optExp) in q.optionExplanationsZh.enumerated() {
                XCTAssertFalse(optExp.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) option explanation \(idx) must not be empty.")
            }
        }
    }
    
    // MARK: - Test 8: 題目分類數量正確
    func testCategoryDistribution() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        let core30 = Array(questions.prefix(30))
        
        let posCount = core30.filter { $0.category == .partOfSpeech }.count
        let tenseCount = core30.filter { $0.category == .verbTenseVoice }.count
        let svaCount = core30.filter { $0.category == .subjectVerbAgreement }.count
        let pronounCount = core30.filter { $0.category == .pronouns }.count
        let prepCount = core30.filter { $0.category == .prepositionsConjunctions }.count
        let vocabCount = core30.filter { $0.category == .businessVocabulary }.count
        
        XCTAssertEqual(posCount, 6, "核心 30 題詞性判斷應為 6 題")
        XCTAssertEqual(tenseCount, 6, "核心 30 題動詞時態與語態應為 6 題")
        XCTAssertEqual(svaCount, 4, "核心 30 題主謂一致應為 4 題")
        XCTAssertEqual(pronounCount, 3, "核心 30 題代名詞應為 3 題")
        XCTAssertEqual(prepCount, 5, "核心 30 題介系詞與連接詞應為 5 題")
        XCTAssertEqual(vocabCount, 6, "核心 30 題商務字彙與慣用語應為 6 題")
        
        XCTAssertEqual(posCount + tenseCount + svaCount + pronounCount + prepCount + vocabCount, 30, "核心題組合計應為 30 題")
        XCTAssertEqual(questions.count, 100, "擴充後 Part 5 合計應為 100 題")
    }
    
    // MARK: - Test 9: 正確答案判定正確
    func testCorrectAnswerEvaluation() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        guard let firstQuestion = questions.first else {
            XCTFail("Part 5 questions should not be empty")
            return
        }
        
        XCTAssertTrue(firstQuestion.isCorrect(selectedOptionIndex: firstQuestion.correctIndex))
    }
    
    // MARK: - Test 10: 錯誤答案判定正確
    func testIncorrectAnswerEvaluation() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part5)
        guard let firstQuestion = questions.first else {
            XCTFail("Part 5 questions should not be empty")
            return
        }
        
        let wrongIndex = (firstQuestion.correctIndex + 1) % 4
        XCTAssertFalse(firstQuestion.isCorrect(selectedOptionIndex: wrongIndex))
    }
    
    // MARK: - Test 11: 答題進度保存與恢復
    func testAnswerRecordPersistence() {
        let manager = TOEICReadingRecordManager.shared
        manager.resetRecords(for: .part5)
        
        // Initial state
        var record = manager.getRecord(for: .part5)
        XCTAssertEqual(record.answeredCount, 0)
        XCTAssertEqual(record.correctCount, 0)
        XCTAssertFalse(manager.isQuestionAnswered(questionId: "p5_01", in: .part5))
        
        // Answer question 1 correctly
        manager.recordAttempt(questionId: "p5_01", part: .part5, selectedIndex: 0, isCorrect: true)
        
        record = manager.getRecord(for: .part5)
        XCTAssertEqual(record.answeredCount, 1)
        XCTAssertEqual(record.correctCount, 1)
        XCTAssertTrue(manager.isQuestionAnswered(questionId: "p5_01", in: .part5))
        
        let attempt = manager.getAttempt(questionId: "p5_01", in: .part5)
        XCTAssertNotNil(attempt)
        XCTAssertEqual(attempt?.selectedIndex, 0)
        XCTAssertEqual(attempt?.isCorrect, true)
        
        // Answer question 2 incorrectly
        manager.recordAttempt(questionId: "p5_02", part: .part5, selectedIndex: 1, isCorrect: false)
        
        record = manager.getRecord(for: .part5)
        XCTAssertEqual(record.answeredCount, 2)
        XCTAssertEqual(record.correctCount, 1)
        XCTAssertTrue(manager.isQuestionAnswered(questionId: "p5_02", in: .part5))
        
        // Overwrite question 2 with correct retry
        manager.recordAttempt(questionId: "p5_02", part: .part5, selectedIndex: 2, isCorrect: true)
        record = manager.getRecord(for: .part5)
        XCTAssertEqual(record.answeredCount, 2)
        XCTAssertEqual(record.correctCount, 2)
    }
    
    // MARK: - Test 12: 正確率統計正確
    func testAccuracyCalculation() {
        let manager = TOEICReadingRecordManager.shared
        manager.resetRecords(for: .part5)
        
        XCTAssertEqual(manager.getAccuracy(for: .part5), 0.0)
        
        // 3 correct, 1 wrong -> 75%
        manager.recordAttempt(questionId: "p5_01", part: .part5, selectedIndex: 0, isCorrect: true)
        manager.recordAttempt(questionId: "p5_02", part: .part5, selectedIndex: 1, isCorrect: true)
        manager.recordAttempt(questionId: "p5_03", part: .part5, selectedIndex: 2, isCorrect: false)
        manager.recordAttempt(questionId: "p5_04", part: .part5, selectedIndex: 3, isCorrect: true)
        
        let accuracy = manager.getAccuracy(for: .part5)
        XCTAssertEqual(accuracy, 0.75, accuracy: 0.001)
        
        let record = manager.getRecord(for: .part5)
        XCTAssertEqual(record.accuracyPercentage, 75.0, accuracy: 0.001)
    }
    
    // MARK: - Test 13: 閱讀資料不會修改單字 SM-2
    func testReadingDoesNotModifySM2() {
        let db = DatabaseManager.shared
        let beforeReviewList = db.getReviewList()
        let beforeStats = db.getStatistics()
        
        // Perform multiple reading operations and record savings
        let manager = TOEICReadingRecordManager.shared
        for i in 1...10 {
            let qId = String(format: "p5_%02d", i)
            manager.recordAttempt(questionId: qId, part: .part5, selectedIndex: 0, isCorrect: true)
        }
        
        let afterReviewList = db.getReviewList()
        let afterStats = db.getStatistics()
        
        XCTAssertEqual(beforeReviewList.count, afterReviewList.count, "Review list count must remain unchanged after reading practice.")
        XCTAssertEqual(beforeStats.totalWords, afterStats.totalWords, "Total words must remain unchanged.")
        XCTAssertEqual(beforeStats.learnedWords, afterStats.learnedWords, "Learned count must remain unchanged.")
        XCTAssertEqual(beforeStats.errorWords, afterStats.errorWords, "Error count must remain unchanged.")
        XCTAssertEqual(beforeStats.reviewDueCount, afterStats.reviewDueCount, "Review due count must remain unchanged.")
    }
    
    // MARK: - Test 14: 既有聽力題庫不受影響
    func testListeningBankRemainsIntact() {
        let listeningBank = TOEICListeningBank.shared
        let part1 = listeningBank.getMaterials(for: .part1)
        let part2 = listeningBank.getMaterials(for: .part2)
        let part3 = listeningBank.getMaterials(for: .part3)
        let part4 = listeningBank.getMaterials(for: .part4)
        
        XCTAssertEqual(part1.count, 25, "Part 1 listening items count should remain exactly 25.")
        XCTAssertEqual(part2.count, 25, "Part 2 listening items count should remain exactly 25.")
        XCTAssertEqual(part3.count, 9, "Part 3 listening items count should remain exactly 9.")
        XCTAssertEqual(part4.count, 9, "Part 4 listening items count should remain exactly 9.")
        XCTAssertEqual(part1.count + part2.count + part3.count + part4.count, 68, "Total listening materials count must remain 68.")
        
        // Also check legacy TOEICQuestionBank if present
        let questions = TOEICQuestionBank.shared.getAllQuestions()
        XCTAssertGreaterThan(questions.count, 0, "Legacy TOEIC questions should be intact.")
    }
    
    // MARK: - Test 15: Part 5 導航與分類過濾
    func testPart5FilteringAndNavigation() {
        let bank = TOEICReadingBank.shared
        
        let grammarQuestions = bank.getQuestions(for: .part5, category: .verbTenseVoice)
        XCTAssertGreaterThanOrEqual(grammarQuestions.count, 6)
        for q in grammarQuestions {
            XCTAssertEqual(q.category, .verbTenseVoice)
        }
        
        // Test category title & badge
        XCTAssertEqual(TOEICReadingCategory.partsOfSpeech.title, "詞性判斷")
        XCTAssertEqual(TOEICReadingCategory.partsOfSpeech.badge, "詞性")
        XCTAssertEqual(TOEICReadingPart.part5.title, "Part 5 單句填空")
        XCTAssertFalse(TOEICReadingPart.part5.isComingSoon)
        XCTAssertFalse(TOEICReadingPart.part6.isComingSoon, "Part 6 is now available in Phase 2.")
        XCTAssertFalse(TOEICReadingPart.part7.isComingSoon, "Part 7 is now available in Phase 3.")
    }
}
