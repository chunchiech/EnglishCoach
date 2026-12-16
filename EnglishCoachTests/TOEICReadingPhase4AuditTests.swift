import XCTest
@testable import EnglishCoach

final class TOEICReadingPhase4AuditTests: XCTestCase {
    
    // MARK: - 1. Total 286 Questions & Breakdown Verification
    
    func testTotal100QuestionsCompleteAudit() {
        let bank = TOEICReadingBank.shared
        
        let p5Questions = bank.getQuestions(for: .part5)
        let p6Questions = bank.getQuestions(for: .part6)
        let p7Questions = bank.getQuestions(for: .part7)
        let allQuestions = bank.getAllQuestions()
        
        // Count assertions
        XCTAssertEqual(p5Questions.count, 100, "Part 5 must have 100 questions")
        XCTAssertEqual(p6Questions.count, 80, "Part 6 must have 80 questions")
        XCTAssertEqual(p7Questions.count, 106, "Part 7 must have 106 questions")
        XCTAssertEqual(allQuestions.count, 286, "Total TOEIC reading questions must be 286")
        XCTAssertEqual(bank.totalQuestionsCount, 286, "totalQuestionsCount property must report 286")
        
        // Question ID uniqueness
        let allIds = allQuestions.map { $0.id }
        let uniqueIds = Set(allIds)
        XCTAssertEqual(allIds.count, uniqueIds.count, "All 286 question IDs must be strictly unique")
        
        // Part 7 Question numbering 147-252
        let p7QNums = p7Questions.compactMap { $0.questionNumber }
        XCTAssertEqual(p7QNums.count, 106, "Every Part 7 question must have an explicit questionNumber")
        let expectedP7Nums = Array(147...252)
        XCTAssertEqual(p7QNums, expectedP7Nums, "Part 7 question numbers must strictly cover 147 through 252 sequentially")
    }
    
    // MARK: - 2. Part 6 Structure & Sentence Insertion Audit
    
    func testPart6_structureAndSentenceInsertion() {
        let bank = TOEICReadingBank.shared
        let p6Units = bank.getUnits(for: .part6)
        
        XCTAssertEqual(p6Units.count, 20, "Part 6 must contain 20 text completion units")
        
        for (index, unit) in p6Units.enumerated() {
            XCTAssertEqual(unit.questions.count, 4, "Unit \(index + 1) must have exactly 4 questions")
            XCTAssertEqual(unit.passages.count, 1, "Unit \(index + 1) must have exactly 1 passage")
            
            let passage = unit.passages[0]
            XCTAssertFalse(passage.body.isEmpty, "Passage body must not be empty")
            XCTAssertFalse(passage.translationZh?.isEmpty ?? true, "Passage translationZh must not be empty")
            
            // Sentence insertion count
            let insertionQuestions = unit.questions.filter { $0.isSentenceInsertion }
            XCTAssertEqual(insertionQuestions.count, 1, "Unit \(index + 1) must contain exactly 1 sentence insertion question")
            
            // Validate sentence insertion properties
            if let insertQ = insertionQuestions.first {
                XCTAssertEqual(insertQ.category, .sentenceInsertion)
                XCTAssertEqual(insertQ.options.count, 4, "Sentence insertion must offer exactly 4 complete sentence options")
            }
        }
    }
    
    // MARK: - 3. Part 7 Multi-Passage & Cross-Text Synthesis Audit
    
    func testPart7_unitStructureAndCrossTextSynthesis() {
        let bank = TOEICReadingBank.shared
        let p7Units = bank.getUnits(for: .part7)
        
        XCTAssertEqual(p7Units.count, 30, "Part 7 must have 30 reading units")
        
        // Verify all Unit IDs are distinct and follow p7_unit_01..p7_unit_30
        let unitIds = p7Units.map { $0.id }
        XCTAssertEqual(Set(unitIds).count, 30, "All 30 Part 7 unit IDs must be distinct")
        for i in 1...30 {
            let expectedId = String(format: "p7_unit_%02d", i)
            XCTAssertTrue(unitIds.contains(expectedId), "Expected unit ID \(expectedId) must exist")
        }
        
        let singleUnits = p7Units.filter { $0.resolvedSetType == .single }
        let doubleUnits = p7Units.filter { $0.resolvedSetType == .double }
        let tripleUnits = p7Units.filter { $0.resolvedSetType == .triple }
        
        XCTAssertEqual(singleUnits.count, 20, "Part 7 must have 20 single passage units")
        XCTAssertEqual(doubleUnits.count, 7, "Part 7 must have 7 double passage units")
        XCTAssertEqual(tripleUnits.count, 3, "Part 7 must have 3 triple passage units")
        
        let singleQCount = singleUnits.reduce(0) { $0 + $1.questions.count }
        let doubleQCount = doubleUnits.reduce(0) { $0 + $1.questions.count }
        let tripleQCount = tripleUnits.reduce(0) { $0 + $1.questions.count }
        
        XCTAssertEqual(singleQCount, 56, "Single passages must total 56 questions")
        XCTAssertEqual(doubleQCount, 35, "Double passages must total 35 questions (5 Qs per unit)")
        XCTAssertEqual(tripleQCount, 15, "Triple passages must total 15 questions (5 Qs per unit)")
        
        // Cross-text connection check
        let crossTextQuestions = bank.getQuestions(for: .part7).filter { $0.category == .crossTextConnection }
        XCTAssertGreaterThanOrEqual(crossTextQuestions.count, 5, "Multi-passage sets must feature crossTextConnection questions")
        
        for q in crossTextQuestions {
            XCTAssertTrue(q.explanation.contains("跨篇整合") || q.explanation.contains("跨篇"), "Cross text question \(q.id) explanation must detail multi-passage clues")
        }
    }
    
    // MARK: - 4. Answer Key & Explanation Consistency Audit
    
    func testAllQuestions_optionsAndExplanationsIntegrity() {
        let bank = TOEICReadingBank.shared
        
        for q in bank.getAllQuestions() {
            // Options count
            XCTAssertEqual(q.options.count, 4, "Question \(q.id) must have 4 options")
            XCTAssertEqual(q.optionExplanations.count, 4, "Question \(q.id) must have 4 option explanations")
            XCTAssertEqual(q.optionsTranslation.count, 4, "Question \(q.id) must have 4 option translations")
            
            // Correct answer range
            XCTAssertTrue((0...3).contains(q.correctAnswer), "Question \(q.id) correctAnswer must be 0, 1, 2, or 3")
            
            // Correct answer explanation validation
            let correctExp = q.optionExplanations[q.correctAnswer]
            XCTAssertTrue(correctExp.contains("正確"), "Question \(q.id) correct option explanation must be marked '正確'")
            
            // Content non-emptiness
            XCTAssertFalse(q.prompt.isEmpty, "Question \(q.id) prompt cannot be empty")
            XCTAssertFalse(q.promptTranslation.isEmpty, "Question \(q.id) promptTranslation cannot be empty")
            XCTAssertFalse(q.explanation.isEmpty, "Question \(q.id) explanation cannot be empty")
        }
    }
    
    // MARK: - 5. Data Isolation & Non-Interference
    
    @MainActor
    func testRecordManager_strictPartIsolation() {
        let manager = TOEICReadingRecordManager.shared
        
        // Reset all reading records
        manager.resetRecord(for: .part5)
        manager.resetRecord(for: .part6)
        manager.resetRecord(for: .part7)
        
        // Record attempt in Part 5
        manager.recordAttempt(questionId: "p5_01", selectedOption: 1, isCorrect: true, for: .part5)
        
        XCTAssertEqual(manager.completedCount(for: .part5), 1)
        XCTAssertEqual(manager.completedCount(for: .part6), 0)
        XCTAssertEqual(manager.completedCount(for: .part7), 0)
        
        // Record attempt in Part 6
        manager.recordAttempt(questionId: "p6_01", selectedOption: 1, isCorrect: true, for: .part6)
        
        XCTAssertEqual(manager.completedCount(for: .part5), 1)
        XCTAssertEqual(manager.completedCount(for: .part6), 1)
        XCTAssertEqual(manager.completedCount(for: .part7), 0)
        
        // Record attempt in Part 7
        manager.recordAttempt(questionId: "p7_01", selectedOption: 1, isCorrect: true, for: .part7)
        
        XCTAssertEqual(manager.completedCount(for: .part5), 1)
        XCTAssertEqual(manager.completedCount(for: .part6), 1)
        XCTAssertEqual(manager.completedCount(for: .part7), 1)
        
        // Clean up
        manager.resetRecord(for: .part5)
        manager.resetRecord(for: .part6)
        manager.resetRecord(for: .part7)
    }
    
    func testNonInterference_withSQLiteAndListening() {
        let db = DatabaseManager.shared
        let beforeReviewCount = db.getReviewList().count
        let beforeWordsCount = db.getStatistics().totalWords
        
        let listeningBank = TOEICListeningBank.shared
        XCTAssertEqual(listeningBank.totalMaterialsCount, 68)
        XCTAssertEqual(listeningBank.count(for: .part1), 25)
        XCTAssertEqual(listeningBank.count(for: .part2), 25)
        XCTAssertEqual(listeningBank.count(for: .part3), 9)
        XCTAssertEqual(listeningBank.count(for: .part4), 9)
        
        let afterReviewCount = db.getReviewList().count
        let afterWordsCount = db.getStatistics().totalWords
        
        XCTAssertEqual(beforeReviewCount, afterReviewCount)
        XCTAssertEqual(beforeWordsCount, afterWordsCount)
    }
}
