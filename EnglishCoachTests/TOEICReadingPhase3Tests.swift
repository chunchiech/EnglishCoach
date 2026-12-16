import XCTest
@testable import EnglishCoach

final class TOEICReadingPhase3Tests: XCTestCase {
    
    override func setUp() {
        super.setUp()
    }
    
    // MARK: - 1. Question Bank Loading & Structure Tests
    
    func testPart7Data_loadUnits_returns16UnitsWithPassages() {
        let units = TOEICPart7Data.loadUnits()
        XCTAssertEqual(units.count, 16, "Part 7 must have exactly 16 units (11 single, 2 double, 3 triple)")
        
        let singleUnits = units.filter { $0.resolvedSetType == .single }
        let doubleUnits = units.filter { $0.resolvedSetType == .double }
        let tripleUnits = units.filter { $0.resolvedSetType == .triple }
        
        XCTAssertEqual(singleUnits.count, 11, "Must have exactly 11 single passage units")
        XCTAssertEqual(doubleUnits.count, 2, "Must have exactly 2 double passage units")
        XCTAssertEqual(tripleUnits.count, 3, "Must have exactly 3 triple passage units")
    }
    
    func testPart7Data_questionCountsPerSetType() {
        let units = TOEICPart7Data.loadUnits()
        
        let singleQuestions = units.filter { $0.resolvedSetType == .single }.flatMap { $0.questions }
        let doubleQuestions = units.filter { $0.resolvedSetType == .double }.flatMap { $0.questions }
        let tripleQuestions = units.filter { $0.resolvedSetType == .triple }.flatMap { $0.questions }
        
        XCTAssertEqual(singleQuestions.count, 29, "Single Passages must contain exactly 29 questions")
        XCTAssertEqual(doubleQuestions.count, 10, "Double Passages must contain exactly 10 questions")
        XCTAssertEqual(tripleQuestions.count, 15, "Triple Passages must contain exactly 15 questions")
        
        let totalQuestions = units.flatMap { $0.questions }
        XCTAssertEqual(totalQuestions.count, 54, "Part 7 must contain exactly 54 questions in total")
    }
    
    func testPart7Data_allIDsAreUniqueAndSequential() {
        let units = TOEICPart7Data.loadUnits()
        let questions = units.flatMap { $0.questions }
        let passages = units.flatMap { $0.passages }
        
        // Question IDs unique
        let qIDs = questions.map { $0.id }
        let uniqueQIDs = Set(qIDs)
        XCTAssertEqual(qIDs.count, uniqueQIDs.count, "All Part 7 question IDs must be unique")
        
        // Passage IDs unique
        let pIDs = passages.map { $0.id }
        let uniquePIDs = Set(pIDs)
        XCTAssertEqual(pIDs.count, uniquePIDs.count, "All Part 7 passage IDs must be unique")
        
        // Question numbers span 147 to 200
        let numbers = questions.compactMap { $0.questionNumber }
        XCTAssertEqual(numbers.count, 54, "Every question must have a defined questionNumber")
        XCTAssertEqual(numbers.first, 147, "First question must be #147")
        XCTAssertEqual(numbers.last, 200, "Last question must be #200")
        
        for idx in 0..<numbers.count {
            XCTAssertEqual(numbers[idx], 147 + idx, "Question numbers must be strictly consecutive from 147 to 200")
        }
    }
    
    // MARK: - 2. Passage Content & Translation Verification
    
    func testPart7Data_allPassagesHaveTitlesBodiesAndTranslations() {
        let units = TOEICPart7Data.loadUnits()
        let passages = units.flatMap { $0.passages }
        
        XCTAssertGreaterThanOrEqual(passages.count, 20, "Part 7 must have at least 20 passages across 16 units")
        
        for p in passages {
            XCTAssertFalse(p.id.isEmpty, "Passage ID must not be empty")
            XCTAssertFalse(p.title.isEmpty, "Passage title must not be empty for \(p.id)")
            XCTAssertFalse(p.body.isEmpty, "Passage body must not be empty for \(p.id)")
            XCTAssertGreaterThan(p.wordCount, 30, "Passage word count should be realistic (>30 words) for \(p.id)")
            
            XCTAssertNotNil(p.translationZh, "Passage must have Traditional Chinese translation for \(p.id)")
            XCTAssertFalse(p.translationZh?.isEmpty ?? true, "Translation cannot be empty for \(p.id)")
        }
    }
    
    // MARK: - 3. Question Options, Answers & Explanations Verification
    
    func testPart7Data_allQuestionsHaveFourOptionsAndValidAnswers() {
        let units = TOEICPart7Data.loadUnits()
        let questions = units.flatMap { $0.questions }
        
        for q in questions {
            XCTAssertEqual(q.options.count, 4, "Question \(q.id) must have exactly 4 options")
            XCTAssertTrue(q.correctAnswer >= 0 && q.correctAnswer < 4, "Question \(q.id) correct answer must be in range 0...3")
            
            for (idx, opt) in q.options.enumerated() {
                XCTAssertFalse(opt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Option \(idx) for \(q.id) cannot be empty")
            }
            
            XCTAssertFalse(q.prompt.isEmpty, "Prompt for \(q.id) cannot be empty")
            XCTAssertFalse(q.promptTranslation.isEmpty, "Prompt translation for \(q.id) cannot be empty")
        }
    }
    
    func testPart7Data_allQuestionsHaveCompleteExplanationsAndOptionsAnalysis() {
        let units = TOEICPart7Data.loadUnits()
        let questions = units.flatMap { $0.questions }
        
        for q in questions {
            XCTAssertFalse(q.explanation.isEmpty, "Explanation for \(q.id) cannot be empty")
            XCTAssertEqual(q.optionExplanations.count, 4, "Question \(q.id) must have 4 itemized option explanations")
            
            for (idx, optExp) in q.optionExplanations.enumerated() {
                XCTAssertFalse(optExp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Option explanation \(idx) for \(q.id) cannot be empty")
            }
        }
    }
    
    // MARK: - 4. Multi-Passage Cross-Text Integrity
    
    func testPart7Data_doublePassagesCrossTextConnection() {
        let units = TOEICPart7Data.loadUnits()
        let doubleUnits = units.filter { $0.resolvedSetType == .double }
        
        XCTAssertEqual(doubleUnits.count, 2)
        for unit in doubleUnits {
            XCTAssertEqual(unit.passages.count, 2, "Each double passage unit must have exactly 2 passages")
            XCTAssertEqual(unit.questions.count, 5, "Each double passage unit must have exactly 5 questions")
            
            let crossQuestions = unit.questions.filter { $0.category == .crossTextConnection }
            XCTAssertGreaterThanOrEqual(crossQuestions.count, 1, "Unit \(unit.id) must have at least 1 cross-text connection question")
        }
    }
    
    func testPart7Data_triplePassagesCrossTextConnection() {
        let units = TOEICPart7Data.loadUnits()
        let tripleUnits = units.filter { $0.resolvedSetType == .triple }
        
        XCTAssertEqual(tripleUnits.count, 3)
        for unit in tripleUnits {
            XCTAssertEqual(unit.passages.count, 3, "Each triple passage unit must have exactly 3 passages")
            XCTAssertEqual(unit.questions.count, 5, "Each triple passage unit must have exactly 5 questions")
            
            let crossQuestions = unit.questions.filter { $0.category == .crossTextConnection }
            XCTAssertGreaterThanOrEqual(crossQuestions.count, 1, "Unit \(unit.id) must have at least 1 cross-text connection question")
        }
    }
    
    // MARK: - 5. Central Reading Bank Integration (286 Questions)
    
    func testReadingBank_totalQuestionsCount_reaches100() {
        let bank = TOEICReadingBank.shared
        
        let p5Count = bank.count(for: .part5)
        let p6Count = bank.count(for: .part6)
        let p7Count = bank.count(for: .part7)
        let totalCount = bank.totalQuestionsCount
        
        XCTAssertEqual(p5Count, 100, "Part 5 must have 100 questions")
        XCTAssertEqual(p6Count, 80, "Part 6 must have 80 questions")
        XCTAssertEqual(p7Count, 106, "Part 7 must have 106 questions")
        XCTAssertEqual(totalCount, 286, "Total TOEIC Reading questions in Bank must be 286 (100 + 80 + 106)")
    }
    
    func testReadingBank_part5AndPart6IntegrityPreserved() {
        let bank = TOEICReadingBank.shared
        
        let p5Questions = bank.getQuestions(for: .part5)
        let p6Questions = bank.getQuestions(for: .part6)
        
        XCTAssertEqual(p5Questions.first?.id, "p5_01")
        XCTAssertTrue(p5Questions.contains(where: { $0.id == "p5_30" }))
        XCTAssertEqual(p5Questions.last?.id, "p5_100")
        XCTAssertEqual(p6Questions.first?.id, "p6_01")
        XCTAssertTrue(p6Questions.contains(where: { $0.id == "p6_16" }))
        XCTAssertEqual(p6Questions.last?.id, "p6_80")
    }
    
    // MARK: - 6. Storage Isolation Tests
    
    @MainActor
    func testRecordManager_part7IndependentPersistence() {
        let manager = TOEICReadingRecordManager.shared
        manager.resetRecord(for: .part7)
        
        let testQId = "p7_01"
        manager.recordAttempt(questionId: testQId, selectedOption: 1, isCorrect: true, for: .part7)
        
        XCTAssertTrue(manager.isCompleted(questionId: testQId, for: .part7))
        XCTAssertEqual(manager.completedCount(for: .part7), 1)
        XCTAssertEqual(manager.correctCount(for: .part7), 1)
        
        // Verify Part 5 and Part 6 are untouched
        XCTAssertFalse(manager.isCompleted(questionId: testQId, for: .part5))
        XCTAssertFalse(manager.isCompleted(questionId: testQId, for: .part6))
        
        // Clean up
        manager.resetRecord(for: .part7)
        XCTAssertEqual(manager.completedCount(for: .part7), 0)
    }
    
    @MainActor
    func testRecordManager_doesNotPolluteSM2VocabularyDatabase() {
        let db = DatabaseManager.shared
        let beforeReviewList = db.getReviewList()
        let beforeStats = db.getStatistics()
        
        let manager = TOEICReadingRecordManager.shared
        manager.recordAttempt(questionId: "p7_54", selectedOption: 1, isCorrect: true, for: .part7)
        
        let afterReviewList = db.getReviewList()
        let afterStats = db.getStatistics()
        
        XCTAssertEqual(beforeReviewList.count, afterReviewList.count, "Review list count must remain unchanged.")
        XCTAssertEqual(beforeStats.totalWords, afterStats.totalWords, "Total words in SQLite database must remain unchanged.")
        XCTAssertEqual(beforeStats.learnedWords, afterStats.learnedWords, "Learned words in SQLite database must remain unchanged.")
        XCTAssertEqual(beforeStats.errorWords, afterStats.errorWords, "Error words count must remain unchanged.")
        XCTAssertEqual(beforeStats.reviewDueCount, afterStats.reviewDueCount, "Review due count must remain unchanged.")
        
        manager.resetRecord(for: .part7)
    }
    
    func testListeningBank_integrityPreserved() {
        let listeningBank = TOEICListeningBank.shared
        XCTAssertEqual(listeningBank.totalMaterialsCount, 68, "Listening Part 1~4 must remain exactly 68 materials (25+25+9+9)")
        XCTAssertEqual(listeningBank.count(for: .part1), 25)
        XCTAssertEqual(listeningBank.count(for: .part2), 25)
        XCTAssertEqual(listeningBank.count(for: .part3), 9)
        XCTAssertEqual(listeningBank.count(for: .part4), 9)
    }
    
    func testReadingPartEnum_part7IsNowAvailable() {
        XCTAssertTrue(TOEICReadingPart.part7.isAvailable, "Part 7 is available in Phase 3")
        XCTAssertFalse(TOEICReadingPart.part7.isComingSoon, "Part 7 isComingSoon should be false")
        XCTAssertEqual(TOEICReadingPart.part7.statusBadgeText, "開放學習")
    }
}
