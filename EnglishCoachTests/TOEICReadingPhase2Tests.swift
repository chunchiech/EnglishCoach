import XCTest
@testable import EnglishCoach

@MainActor
final class TOEICReadingPhase2Tests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Reset Part 6 test records
        TOEICReadingRecordManager.shared.resetRecords(for: .part6)
    }
    
    override func tearDown() {
        TOEICReadingRecordManager.shared.resetRecords(for: .part6)
        super.tearDown()
    }
    
    // MARK: - Test 1: 20 篇文章完整載入（含原有 4 篇）
    func testFourPassagesLoaded() {
        let bank = TOEICReadingBank.shared
        let units = bank.getUnits(for: .part6)
        XCTAssertEqual(units.count, 20, "Part 6 should contain 20 reading units (passages).")
        
        for i in 1...20 {
            let id = String(format: "p6_unit_%02d", i)
            XCTAssertNotNil(bank.getUnit(by: id), "Unit \(id) should exist in reading bank.")
        }
        
        // Test distinct passage types
        let types = units.compactMap { $0.passages.first?.type }
        XCTAssertEqual(types.count, 20)
        XCTAssertTrue(types.contains(.email), "Should contain email context.")
        XCTAssertTrue(types.contains(.memo), "Should contain memo context.")
        XCTAssertTrue(types.contains(.notice), "Should contain notice context.")
        XCTAssertTrue(types.contains(.letter), "Should contain customer letter context.")
    }
    
    // MARK: - Test 2: 80 題完整載入（含原有 16 題）
    func testSixteenQuestionsLoaded() {
        let bank = TOEICReadingBank.shared
        let questions = bank.getQuestions(for: .part6)
        XCTAssertEqual(questions.count, 80, "Part 6 should contain 80 questions.")
        
        let ids = questions.map { $0.id }
        let uniqueIds = Set(ids)
        XCTAssertEqual(ids.count, uniqueIds.count, "All 80 question IDs must be unique.")
        
        for i in 1...80 {
            let expectedId = String(format: "p6_%02d", i)
            XCTAssertTrue(uniqueIds.contains(expectedId), "Expected question ID \(expectedId) should be present.")
        }
    }
    
    // MARK: - Test 3: 每篇恰好 4 題
    func testExactlyFourQuestionsPerPassage() {
        let units = TOEICReadingBank.shared.getUnits(for: .part6)
        for unit in units {
            XCTAssertEqual(unit.questions.count, 4, "Unit \(unit.id) must contain exactly 4 questions.")
            XCTAssertEqual(unit.passages.count, 1, "Unit \(unit.id) must contain exactly 1 passage.")
        }
    }
    
    // MARK: - Test 4: 每篇文章都有完整中文翻譯
    func testPassageTranslationsPresent() {
        let units = TOEICReadingBank.shared.getUnits(for: .part6)
        for unit in units {
            guard let passage = unit.passages.first else {
                XCTFail("Unit \(unit.id) missing passage.")
                continue
            }
            XCTAssertFalse(passage.title.isEmpty, "Passage \(passage.id) title should not be empty.")
            XCTAssertFalse(passage.body.trimmingCharacters(in: .whitespaces).isEmpty, "Passage \(passage.id) body should not be empty.")
            XCTAssertNotNil(passage.translationZh, "Passage \(passage.id) must have Traditional Chinese translation.")
            XCTAssertFalse(passage.translationZh?.trimmingCharacters(in: .whitespaces).isEmpty ?? true, "Passage \(passage.id) Chinese translation must not be empty.")
            XCTAssertGreaterThan(passage.translationZh?.count ?? 0, 50, "Passage \(passage.id) translation should be substantial.")
        }
    }
    
    // MARK: - Test 5: 每篇包含 1 道句子插入題
    func testSentenceInsertionQuestionInEveryPassage() {
        let units = TOEICReadingBank.shared.getUnits(for: .part6)
        var totalSentenceInsertionCount = 0
        
        for unit in units {
            let sentenceInsertions = unit.questions.filter { $0.isSentenceInsertion || $0.category == .sentenceInsertion }
            XCTAssertEqual(sentenceInsertions.count, 1, "Unit \(unit.id) must contain exactly 1 sentence insertion question.")
            totalSentenceInsertionCount += sentenceInsertions.count
            
            // Sentence insertion question options should be complete sentences
            if let siq = sentenceInsertions.first {
                XCTAssertEqual(siq.options.count, 4)
                for opt in siq.options {
                    XCTAssertGreaterThan(opt.count, 20, "Sentence insertion option should be a full sentence.")
                }
            }
        }
        
        XCTAssertEqual(totalSentenceInsertionCount, 20, "Total sentence insertion questions in Part 6 must be 20 (1 per passage).")
    }
    
    // MARK: - Test 6: 題目與文章 ID 關聯正確
    func testQuestionAndPassageIdBinding() {
        let units = TOEICReadingBank.shared.getUnits(for: .part6)
        for unit in units {
            guard let passage = unit.passages.first else {
                XCTFail("Missing passage in unit \(unit.id)")
                continue
            }
            for q in unit.questions {
                XCTAssertEqual(q.passageGroupId, passage.id, "Question \(q.id) passageGroupId must match passage \(passage.id).")
                XCTAssertEqual(q.part, .part6, "Question \(q.id) part must be .part6.")
            }
        }
    }
    
    // MARK: - Test 7: 每題只有合法的正確答案索引
    func testCorrectAnswerIndicesValid() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part6)
        for q in questions {
            XCTAssertTrue(q.correctAnswer >= 0 && q.correctAnswer < q.options.count, "Question \(q.id) correctAnswer index \(q.correctAnswer) must be in 0..<4.")
            XCTAssertEqual(q.correctIndex, q.correctAnswer)
            XCTAssertFalse(q.correctAnswerText.isEmpty, "Question \(q.id) correctAnswerText should not be empty.")
            XCTAssertEqual(q.correctAnswerText, q.options[q.correctAnswer])
        }
    }
    
    // MARK: - Test 8: 四選項與逐項解析完整
    func testOptionsAndExplanationsComplete() {
        let questions = TOEICReadingBank.shared.getQuestions(for: .part6)
        for q in questions {
            XCTAssertEqual(q.options.count, 4, "Question \(q.id) must have 4 options.")
            XCTAssertEqual(q.optionsTranslation.count, 4, "Question \(q.id) must have 4 option translations.")
            XCTAssertEqual(q.optionExplanations.count, 4, "Question \(q.id) must have 4 option explanations.")
            XCTAssertFalse(q.explanation.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) must have detailed explanation.")
            XCTAssertFalse(q.promptTranslation.trimmingCharacters(in: .whitespaces).isEmpty, "Question \(q.id) must have prompt translation.")
        }
    }
    
    // MARK: - Test 9: Part 5 原有 30 題完整保留並擴充至 100 題
    func testPart5RemainsIntact() {
        let bank = TOEICReadingBank.shared
        let part5Questions = bank.getQuestions(for: .part5)
        XCTAssertEqual(part5Questions.count, 100, "Part 5 must contain 100 questions.")
        
        let p5First = part5Questions.first
        XCTAssertEqual(p5First?.id, "p5_01")
        XCTAssertTrue(part5Questions.contains(where: { $0.id == "p5_30" }))
        let p5Last = part5Questions.last
        XCTAssertEqual(p5Last?.id, "p5_100")
    }
    
    // MARK: - Test 10: Part 5 作答紀錄不受影響
    func testPart5RecordsUnaffectedByPart6() {
        let manager = TOEICReadingRecordManager.shared
        
        // Record attempt in Part 5
        manager.recordAttempt(questionId: "p5_01", part: .part5, selectedIndex: 0, isCorrect: true)
        let p5InitialCount = manager.completedCount(for: .part5)
        XCTAssertEqual(p5InitialCount, 1)
        
        // Record attempts in Part 6
        manager.recordAttempt(questionId: "p6_01", part: .part6, selectedIndex: 1, isCorrect: true)
        manager.recordAttempt(questionId: "p6_02", part: .part6, selectedIndex: 0, isCorrect: true)
        
        // Verify Part 5 record was NOT affected
        let p5AfterCount = manager.completedCount(for: .part5)
        XCTAssertEqual(p5AfterCount, 1, "Part 5 completed count must remain 1 after Part 6 recording.")
        XCTAssertTrue(manager.isQuestionAnswered(questionId: "p5_01", in: .part5))
        XCTAssertFalse(manager.isQuestionAnswered(questionId: "p6_01", in: .part5), "Part 6 question must not exist in Part 5 record.")
        
        // Verify Part 6 record
        XCTAssertEqual(manager.completedCount(for: .part6), 2)
        XCTAssertTrue(manager.isQuestionAnswered(questionId: "p6_01", in: .part6))
        XCTAssertTrue(manager.isQuestionAnswered(questionId: "p6_02", in: .part6))
    }
    
    // MARK: - Test 11: Part 6 作答紀錄可保存及恢復
    func testPart6RecordPersistenceAndAccuracy() {
        let manager = TOEICReadingRecordManager.shared
        manager.resetRecords(for: .part6)
        
        XCTAssertEqual(manager.completedCount(for: .part6), 0)
        XCTAssertEqual(manager.accuracy(for: .part6), 0.0)
        
        // 3 correct, 1 wrong in unit 1
        manager.recordAttempt(questionId: "p6_01", part: .part6, selectedIndex: 1, isCorrect: true)
        manager.recordAttempt(questionId: "p6_02", part: .part6, selectedIndex: 0, isCorrect: true)
        manager.recordAttempt(questionId: "p6_03", part: .part6, selectedIndex: 0, isCorrect: true)
        manager.recordAttempt(questionId: "p6_04", part: .part6, selectedIndex: 2, isCorrect: false)
        
        let record = manager.getRecord(for: .part6)
        XCTAssertEqual(record.answeredCount, 4)
        XCTAssertEqual(record.correctCount, 3)
        XCTAssertEqual(record.accuracyPercentage, 75.0, accuracy: 0.01)
        
        let attempt = manager.getAttempt(questionId: "p6_03", in: .part6)
        XCTAssertNotNil(attempt)
        XCTAssertEqual(attempt?.selectedOption, 0)
        XCTAssertEqual(attempt?.isCorrect, true)
    }
    
    // MARK: - Test 12: SM-2 不受影響
    func testSM2UnaffectedByPart6Practice() {
        let db = DatabaseManager.shared
        let beforeReviewList = db.getReviewList()
        let beforeStats = db.getStatistics()
        
        // Simulate completing all 16 Part 6 questions
        let manager = TOEICReadingRecordManager.shared
        for i in 1...16 {
            let qId = String(format: "p6_%02d", i)
            manager.recordAttempt(questionId: qId, part: .part6, selectedIndex: 0, isCorrect: true)
        }
        
        let afterReviewList = db.getReviewList()
        let afterStats = db.getStatistics()
        
        XCTAssertEqual(beforeReviewList.count, afterReviewList.count, "Review list count must remain unchanged.")
        XCTAssertEqual(beforeStats.totalWords, afterStats.totalWords, "Total words in SQLite database must remain unchanged.")
        XCTAssertEqual(beforeStats.learnedWords, afterStats.learnedWords, "Learned words in SQLite database must remain unchanged.")
        XCTAssertEqual(beforeStats.errorWords, afterStats.errorWords, "Error words count must remain unchanged.")
        XCTAssertEqual(beforeStats.reviewDueCount, afterStats.reviewDueCount, "Review due count must remain unchanged.")
    }
}
