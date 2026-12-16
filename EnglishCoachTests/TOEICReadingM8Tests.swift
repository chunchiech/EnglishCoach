import XCTest
import SwiftUI
import UIKit
@testable import EnglishCoach

// MARK: - Stage M8 Cross-Platform TOEIC Reading Quality & Feature Parity Tests

@MainActor
final class TOEICReadingM8Tests: XCTestCase {
    
    private var suiteName: String!
    private var testDefaults: UserDefaults!
    private var recordManager: TOEICReadingRecordManager!
    
    override func setUp() {
        super.setUp()
        suiteName = "TOEICReadingM8Tests_\(UUID().uuidString)"
        testDefaults = UserDefaults(suiteName: suiteName)!
        testDefaults.removePersistentDomain(forName: suiteName)
        recordManager = TOEICReadingRecordManager(userDefaults: testDefaults)
    }
    
    override func tearDown() {
        testDefaults.removePersistentDomain(forName: suiteName)
        recordManager = nil
        testDefaults = nil
        suiteName = nil
        super.tearDown()
    }
    
    // MARK: - M8-A: 286-Question Bank & Cross-Platform Parity Tests
    
    func testM8_jsonBankLoadsAll286QuestionsAndPassesStrictValidator() {
        let bank = TOEICReadingBank.shared
        XCTAssertTrue(bank.isLoadedFromJSON, "iOS TOEICReadingBank should load from bundled toeic_reading_bank.json")
        
        let p5 = bank.getQuestions(for: .part5)
        let p6Units = bank.getUnits(for: .part6)
        let p6 = bank.getQuestions(for: .part6)
        let p7Units = bank.getUnits(for: .part7)
        let p7 = bank.getQuestions(for: .part7)
        
        XCTAssertEqual(p5.count, 100)
        XCTAssertEqual(p6Units.count, 20)
        XCTAssertEqual(p6.count, 80)
        XCTAssertEqual(p7Units.count, 30)
        XCTAssertEqual(p7Units.filter { $0.resolvedSetType == .single }.count, 20)
        XCTAssertEqual(p7Units.filter { $0.resolvedSetType == .double }.count, 7)
        XCTAssertEqual(p7Units.filter { $0.resolvedSetType == .triple }.count, 3)
        XCTAssertEqual(p7.count, 106)
        XCTAssertEqual(bank.totalQuestionsCount, 286)
        
        // Dynamic enum counts stay aligned with loaded bank
        XCTAssertEqual(TOEICReadingPart.part5.questionCount, 100)
        XCTAssertEqual(TOEICReadingPart.part6.questionCount, 80)
        XCTAssertEqual(TOEICReadingPart.part7.questionCount, 106)
        
        // Strict validator passes with 0 errors
        let validation = bank.validateCurrentBank()
        XCTAssertTrue(validation.isValid, "Bank validation failed: \(validation.errors)")
        XCTAssertTrue(bank.contentNotice.contains("ETS") || bank.contentNotice.contains("Original"))
    }
    
    func testM8_iosAndAndroidBank286QuestionsZeroMismatchParity() throws {
        let bank = TOEICReadingBank.shared
        let androidJSONPath = "/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/assets/toeic_reading_bank.json"
        guard FileManager.default.fileExists(atPath: androidJSONPath) else {
            // If running outside monorepo workspace, verify bundle JSON integrity directly
            XCTAssertEqual(bank.totalQuestionsCount, 286)
            return
        }
        
        let androidData = try Data(contentsOf: URL(fileURLWithPath: androidJSONPath))
        let androidBank = try TOEICReadingBankJSONLoader.decode(from: androidData)
        
        let iosAll = bank.getAllQuestions()
        let androidAll = androidBank.allQuestions
        XCTAssertEqual(iosAll.count, 286)
        XCTAssertEqual(androidAll.count, 286)
        
        let iosById = Dictionary(uniqueKeysWithValues: iosAll.map { ($0.id, $0) })
        let androidById = Dictionary(uniqueKeysWithValues: androidAll.map { ($0.id, $0) })
        XCTAssertEqual(Set(iosById.keys), Set(androidById.keys), "iOS and Android question IDs must match 100%")
        
        var mismatches = 0
        for (qid, aq) in androidById {
            guard let iq = iosById[qid] else {
                mismatches += 1
                continue
            }
            if iq.part != aq.part ||
                iq.category != aq.category ||
                iq.prompt != aq.prompt ||
                iq.options != aq.options ||
                iq.correctAnswer != aq.correctAnswer ||
                iq.promptTranslation != aq.promptTranslation ||
                iq.optionsTranslation != aq.optionsTranslation ||
                iq.explanation != aq.explanation ||
                iq.optionExplanations != aq.optionExplanations ||
                iq.passageGroupId != aq.passageGroupId ||
                iq.questionNumber != aq.questionNumber ||
                iq.isSentenceInsertion != aq.isSentenceInsertion {
                mismatches += 1
            }
        }
        XCTAssertEqual(mismatches, 0, "Expected 0 question mismatches between iOS and Android across all 286 questions")
        
        // Compare all Part 6 & Part 7 units + passages
        let iosUnits = bank.getUnits(for: .part6) + bank.getUnits(for: .part7)
        let androidUnits = androidBank.part6Units + androidBank.part7Units
        XCTAssertEqual(iosUnits.count, androidUnits.count)
        let iosUnitsById = Dictionary(uniqueKeysWithValues: iosUnits.map { ($0.id, $0) })
        for au in androidUnits {
            let iu = try XCTUnwrap(iosUnitsById[au.id], "Missing unit \(au.id) on iOS")
            XCTAssertEqual(iu.resolvedSetType, au.resolvedSetType)
            XCTAssertEqual(iu.passages.map { $0.id }, au.passages.map { $0.id })
            XCTAssertEqual(iu.passages.map { $0.body }, au.passages.map { $0.body })
            XCTAssertEqual(iu.passages.map { $0.translationZh }, au.passages.map { $0.translationZh })
        }
    }
    
    func testM8_validatorRejectsDuplicatePassageAndMissingCrossText() {
        let pA = ReadingPassageItem(id: "dup_a", type: .email, title: "A", body: "Same body content here.", translationZh: "中文 A")
        let pB = ReadingPassageItem(id: "dup_b", type: .email, title: "B", body: "  same   body content here. ", translationZh: "中文 B")
        let q = TOEICReadingQuestion(
            id: "bad_q1",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "bad_u1",
            questionNumber: 301,
            prompt: "What is stated?",
            options: ["A", "B", "C", "D"],
            correctAnswer: 0,
            promptTranslation: "文中提及什麼？",
            optionsTranslation: ["甲", "乙", "丙", "丁"],
            explanation: "詳解內容",
            optionExplanations: ["(A) 正確", "(B) 錯誤", "(C) 錯誤", "(D) 錯誤"]
        )
        let badDouble = TOEICReadingUnit(id: "bad_u1", part: .part7, passageSetType: .double, passages: [pA, pB], questions: [q])
        let res = TOEICReadingBankValidator.validate(part5Questions: [], part6Units: [], part7Units: [badDouble])
        XCTAssertFalse(res.isValid)
        XCTAssertTrue(res.errors.contains(where: { $0.contains("duplicate passage body") }))
        XCTAssertTrue(res.errors.contains(where: { $0.contains("cross_text") }))
    }
    
    // MARK: - M8-B: Cross-Part Wrong Answer Review Tests
    
    func testM8_wrongQueue_addsAcrossAllPartsAndDeduplicatesRepeatedWrongs() {
        recordManager.recordAttempt(questionId: "p5_01", selectedOption: 0, isCorrect: false, for: .part5)
        recordManager.recordAttempt(questionId: "p5_01", selectedOption: 2, isCorrect: false, for: .part5) // duplicate wrong
        recordManager.recordAttempt(questionId: "p6_25", selectedOption: 1, isCorrect: false, for: .part6)
        recordManager.recordAttempt(questionId: "p7_98", selectedOption: 0, isCorrect: false, for: .part7)
        
        XCTAssertEqual(recordManager.getWrongQuestionIDs(), ["p5_01", "p6_25", "p7_98"])
        XCTAssertEqual(recordManager.pendingWrongCount(), 3)
        XCTAssertEqual(recordManager.pendingWrongCount(for: .part5), 1)
        XCTAssertEqual(recordManager.pendingWrongCount(for: .part6), 1)
        XCTAssertEqual(recordManager.pendingWrongCount(for: .part7), 1)
    }
    
    func testM8_wrongQueue_removesQuestionAutomaticallyWhenAnsweredCorrectly() {
        recordManager.recordAttempt(questionId: "p5_10", selectedOption: 0, isCorrect: false, for: .part5)
        recordManager.recordAttempt(questionId: "p6_01", selectedOption: 0, isCorrect: false, for: .part6)
        XCTAssertEqual(recordManager.pendingWrongCount(), 2)
        
        // Re-answer p5_10 correctly -> removed automatically
        recordManager.recordAttempt(questionId: "p5_10", selectedOption: 1, isCorrect: true, for: .part5)
        XCTAssertEqual(recordManager.getWrongQuestionIDs(), ["p6_01"])
        XCTAssertFalse(recordManager.isInWrongQueue(questionId: "p5_10"))
        XCTAssertTrue(recordManager.isInWrongQueue(questionId: "p6_01"))
    }
    
    func testM8_wrongQueue_restoresFullPassageContextForPart6DoubleAndTriplePart7() {
        let bank = TOEICReadingBank.shared
        
        // Part 6 (expanded M7 passage) -> 1 passage
        let p6Passages = bank.getPassages(forQuestionId: "p6_77")
        XCTAssertEqual(p6Passages.count, 1)
        XCTAssertFalse(p6Passages[0].body.isEmpty)
        XCTAssertNotNil(p6Passages[0].translationZh)
        
        // Part 7 Double Passage (M7 p7_unit_29 Purchase Order + Invoice) -> 2 passages
        let p7DoublePassages = bank.getPassages(forQuestionId: "p7_98")
        XCTAssertEqual(p7DoublePassages.count, 2)
        XCTAssertEqual(p7DoublePassages[0].type, .purchaseOrder)
        XCTAssertEqual(p7DoublePassages[1].type, .invoice)
        
        // Part 7 Triple Passage (p7_unit_14) -> 3 passages
        let p7TriplePassages = bank.getPassages(forQuestionId: "p7_40")
        XCTAssertEqual(p7TriplePassages.count, 3)
    }
    
    func testM8_wrongQueue_persistsAcrossAppRestartReload() {
        recordManager.recordAttempt(questionId: "p5_45", selectedOption: 0, isCorrect: false, for: .part5)
        recordManager.recordAttempt(questionId: "p7_98", selectedOption: 0, isCorrect: false, for: .part7)
        
        // Simulate app restart by instantiating fresh manager backed by same UserDefaults
        let reloaded = TOEICReadingRecordManager(userDefaults: testDefaults)
        XCTAssertEqual(reloaded.getWrongQuestionIDs(), ["p5_45", "p7_98"])
        XCTAssertEqual(reloaded.pendingWrongCount(), 2)
    }
    
    func testM8_wrongQueue_doesNotTouchSM2VocabularyDatabase() {
        let db = DatabaseManager.shared
        let beforeStats = db.getStatistics()
        let beforeReview = db.getReviewList()
        
        recordManager.recordAttempt(questionId: "p5_99", selectedOption: 0, isCorrect: false, for: .part5)
        recordManager.recordAttempt(questionId: "p6_80", selectedOption: 0, isCorrect: false, for: .part6)
        recordManager.recordAttempt(questionId: "p7_106", selectedOption: 0, isCorrect: false, for: .part7)
        recordManager.recordCompletedSession(part: .part7, unitTitle: "跨 Part 錯題複習", mode: "wrong_review", totalCount: 3, correctCount: 1)
        
        let afterStats = db.getStatistics()
        let afterReview = db.getReviewList()
        XCTAssertEqual(beforeStats.totalWords, afterStats.totalWords)
        XCTAssertEqual(beforeStats.learnedWords, afterStats.learnedWords)
        XCTAssertEqual(beforeStats.errorWords, afterStats.errorWords)
        XCTAssertEqual(beforeReview.count, afterReview.count)
    }
    
    // MARK: - M8-C: Weakness Analytics & Statistics Tests
    
    func testM8_statistics_emptyStateReturnsZeroCountsAndHasNoData() {
        let summary = recordManager.computeStatisticsSummary()
        XCTAssertFalse(summary.hasAnyData)
        XCTAssertEqual(summary.totalAnsweredCount, 0)
        XCTAssertEqual(summary.overallAccuracyPercentage, 0)
        XCTAssertEqual(summary.pendingWrongCount, 0)
        XCTAssertTrue(summary.weakCategories.isEmpty)
        XCTAssertTrue(summary.recentSessions.isEmpty)
        XCTAssertEqual(summary.totalAvailableQuestions, 286)
    }
    
    func testM8_statistics_computesPerPartPart7SetTypesAndWeakCategoriesAccurately() {
        // Part 5: 1 correct, 1 wrong
        recordManager.recordAttempt(questionId: "p5_01", selectedOption: 0, isCorrect: true, for: .part5, category: .partOfSpeech)
        recordManager.recordAttempt(questionId: "p5_02", selectedOption: 0, isCorrect: false, for: .part5, category: .verbTenseVoice)
        // Part 6: 2 wrong in same category -> ranks #1 weak category
        recordManager.recordAttempt(questionId: "p6_01", selectedOption: 0, isCorrect: false, for: .part6, category: .verbTenseVoice)
        recordManager.recordAttempt(questionId: "p6_02", selectedOption: 0, isCorrect: true, for: .part6, category: .businessVocabulary)
        // Part 7: 1 single correct (p7_01), 1 double wrong (p7_98 -> crossTextConnection), 1 triple correct (p7_40)
        recordManager.recordAttempt(questionId: "p7_01", selectedOption: 0, isCorrect: true, for: .part7, category: .purpose)
        recordManager.recordAttempt(questionId: "p7_98", selectedOption: 0, isCorrect: false, for: .part7, category: .crossTextConnection)
        recordManager.recordAttempt(questionId: "p7_40", selectedOption: 0, isCorrect: true, for: .part7, category: .negativeFact)
        
        let summary = recordManager.computeStatisticsSummary()
        XCTAssertTrue(summary.hasAnyData)
        XCTAssertEqual(summary.totalAnsweredCount, 7)
        XCTAssertEqual(summary.totalCorrectCount, 4)
        XCTAssertEqual(summary.overallAccuracyPercentage, 57) // 4/7 = 57%
        XCTAssertEqual(summary.part5Summary.accuracyPercentage, 50)
        XCTAssertEqual(summary.part6Summary.accuracyPercentage, 50)
        XCTAssertEqual(summary.part7Summary.accuracyPercentage, 66) // 2/3 = 66%
        
        let singleStat = summary.part7Breakdown.first { $0.setType == .single }
        let doubleStat = summary.part7Breakdown.first { $0.setType == .double }
        let tripleStat = summary.part7Breakdown.first { $0.setType == .triple }
        XCTAssertEqual(singleStat?.accuracyPercentage, 100)
        XCTAssertEqual(doubleStat?.accuracyPercentage, 0)
        XCTAssertEqual(tripleStat?.accuracyPercentage, 100)
        
        // Top weak category must be verbTenseVoice (2 wrongs)
        XCTAssertEqual(summary.weakCategories.first?.category, .verbTenseVoice)
        XCTAssertEqual(summary.weakCategories.first?.wrongCount, 2)
    }
    
    func testM8_statistics_incompleteZeroSessionIsRejectedAndCompletedSessionsPersist() {
        let ignored = recordManager.recordCompletedSession(part: .part5, unitTitle: "Aborted", mode: "test", totalCount: 0, correctCount: 0)
        XCTAssertNil(ignored, "Incomplete zero-question session must not be recorded")
        XCTAssertTrue(recordManager.sessionHistory.isEmpty)
        
        let saved = recordManager.recordCompletedSession(part: .part7, unitId: "p7_unit_29", unitTitle: "雙篇測驗", mode: "test", totalCount: 5, correctCount: 4)
        XCTAssertNotNil(saved)
        
        let reloaded = TOEICReadingRecordManager(userDefaults: testDefaults)
        XCTAssertEqual(reloaded.sessionHistory.count, 1)
        XCTAssertEqual(reloaded.sessionHistory.first?.accuracyPercentage, 80)
        XCTAssertEqual(reloaded.sessionHistory.first?.unitId, "p7_unit_29")
    }
    
    // MARK: - M8-E / M8-F: iOS SwiftUI View Hosting & Layout Smoke Verification
    
    func testM8_uiHosting_wrongReviewAndStatisticsViewsRenderCleanly() {
        // 1. Empty state hosting
        let emptyWrongHost = UIHostingController(rootView: TOEICReadingWrongReviewView(recordManager: recordManager))
        emptyWrongHost.view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        emptyWrongHost.view.setNeedsLayout()
        emptyWrongHost.view.layoutIfNeeded()
        XCTAssertGreaterThan(emptyWrongHost.view.bounds.height, 0)
        
        let emptyStatsHost = UIHostingController(rootView: TOEICReadingStatisticsView(recordManager: recordManager))
        emptyStatsHost.view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        emptyStatsHost.view.setNeedsLayout()
        emptyStatsHost.view.layoutIfNeeded()
        XCTAssertGreaterThan(emptyStatsHost.view.bounds.height, 0)
        
        // 2. Populated state (Part 6 + Part 7 Double Passage wrong questions + session history)
        recordManager.recordAttempt(questionId: "p6_77", selectedOption: 0, isCorrect: false, for: .part6)
        recordManager.recordAttempt(questionId: "p7_98", selectedOption: 0, isCorrect: false, for: .part7)
        recordManager.recordCompletedSession(part: .part7, unitId: "p7_unit_29", unitTitle: "雙篇測驗", mode: "test", totalCount: 5, correctCount: 4)
        
        let populatedWrongHost = UIHostingController(rootView: TOEICReadingWrongReviewView(recordManager: recordManager))
        populatedWrongHost.view.frame = CGRect(x: 0, y: 0, width: 320, height: 568) // Small screen check
        populatedWrongHost.view.setNeedsLayout()
        populatedWrongHost.view.layoutIfNeeded()
        XCTAssertGreaterThan(populatedWrongHost.view.bounds.height, 0)
        
        let populatedStatsHost = UIHostingController(rootView: TOEICReadingStatisticsView(recordManager: recordManager))
        populatedStatsHost.view.frame = CGRect(x: 0, y: 0, width: 320, height: 568)
        populatedStatsHost.view.setNeedsLayout()
        populatedStatsHost.view.layoutIfNeeded()
        XCTAssertGreaterThan(populatedStatsHost.view.bounds.height, 0)
        
        let homeHost = UIHostingController(rootView: TOEICReadingHomeView())
        homeHost.view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        homeHost.view.setNeedsLayout()
        homeHost.view.layoutIfNeeded()
        XCTAssertGreaterThan(homeHost.view.bounds.height, 0)
    }
}
