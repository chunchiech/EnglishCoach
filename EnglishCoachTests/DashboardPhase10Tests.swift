import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class DashboardPhase10Tests: XCTestCase {
    
    private var sut: DailyPracticeManager!
    private var streakManager: StudyStreakManager!
    private let calendar = Calendar(identifier: .gregorian)
    
    override func setUp() async throws {
        try await super.setUp()
        sut = DailyPracticeManager.shared
        sut.resetForTesting()
        sut.isPremiumProvider = { false }
        
        streakManager = StudyStreakManager.shared
        streakManager.resetForTesting(streak: 0, lastDate: "", dates: [])
        
        UserDefaults.standard.removeObject(forKey: "today_learning_completed_date")
        UserDefaults.standard.removeObject(forKey: "today_quiz_completed_date")
    }
    
    override func tearDown() async throws {
        sut.resetForTesting()
        sut.isPremiumProvider = { PremiumManager.shared.isPremium }
        streakManager.resetForTesting(streak: 0, lastDate: "", dates: [])
        try await super.tearDown()
    }
    
    // MARK: - A. Daily Completion Block Visibility
    
    func test01_todayIncomplete_completionBlockHidden() {
        // Given: Fresh free user with 0 words and 0 quiz questions completed
        sut.setPracticeCountsForTesting(words: 0, quiz: 0)
        
        // Then: Completion condition is false
        XCTAssertFalse(
            sut.isTodayPracticeFullyCompleted,
            "Fresh user with no completed items must not show completion block."
        )
    }
    
    func test02_todayPartialWordsComplete_completionBlockHidden() {
        // Given: User completed 10 words, but 0 quiz questions
        sut.setPracticeCountsForTesting(words: 10, quiz: 0)
        
        // Then: Not fully completed
        XCTAssertFalse(
            sut.isTodayPracticeFullyCompleted,
            "Words complete but quiz incomplete must not show completion block."
        )
    }
    
    func test03_todayPartialQuizComplete_completionBlockHidden() {
        // Given: User completed 0 words, but 10 quiz questions
        sut.setPracticeCountsForTesting(words: 0, quiz: 10)
        
        // Then: Not fully completed
        XCTAssertFalse(
            sut.isTodayPracticeFullyCompleted,
            "Quiz complete but words incomplete must not show completion block."
        )
    }
    
    func test04_todayFullyCompleted_freeUser_completionBlockVisible() {
        // Given: Free user completed both 10 words and 10 quiz questions
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        
        // Then: Fully completed condition is true
        XCTAssertTrue(
            sut.isTodayPracticeFullyCompleted,
            "Free user who completed 10 words and 10 quiz questions must trigger completion block."
        )
    }
    
    func test05_todayFullyCompleted_proUser_completionBlockVisible() {
        // Given: PRO user with daily target of 10
        sut.isPremiumProvider = { true }
        sut.setPremiumDailyTarget(10)
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        
        // Then: Fully completed condition is true
        XCTAssertTrue(
            sut.isTodayPracticeFullyCompleted,
            "PRO user who achieved daily target must trigger completion block."
        )
    }
    
    // MARK: - B. 3 Recommendations Callbacks
    
    func test06_threeRecommendations_actionsTriggerCorrectSheets() {
        var photoTranslationSelected = false
        var listeningSelected = false
        var readingSelected = false
        var celebrationSelected = false
        
        let view = DashboardCompletionRecommendationsView(
            onSelectPhotoTranslation: { photoTranslationSelected = true },
            onSelectListening: { listeningSelected = true },
            onSelectReading: { readingSelected = true },
            onSelectCelebration: { celebrationSelected = true }
        )
        
        // Trigger each action
        view.onSelectPhotoTranslation()
        XCTAssertTrue(photoTranslationSelected, "Photo translation callback must trigger.")
        
        view.onSelectListening()
        XCTAssertTrue(listeningSelected, "TOEIC listening callback must trigger.")
        
        view.onSelectReading()
        XCTAssertTrue(readingSelected, "TOEIC reading callback must trigger.")
        
        view.onSelectCelebration()
        XCTAssertTrue(celebrationSelected, "Celebration animation callback must trigger.")
    }
    
    // MARK: - C. Study Streak Duplication Guard
    
    func test07_studyStreak_repeatedDashboardVisits_doesNotDuplicateStreak() {
        let testDate = Date()
        
        // First study activity records streak = 1
        let streak1 = streakManager.recordStudyActivity(on: testDate)
        XCTAssertEqual(streak1, 1, "First activity should record streak = 1.")
        
        // Repeated dashboard entry / study activity on the same day must NOT increment streak
        let streak2 = streakManager.recordStudyActivity(on: testDate)
        let streak3 = streakManager.recordStudyActivity(on: testDate)
        
        XCTAssertEqual(streak2, 1, "Same day entry must not duplicate increment streak.")
        XCTAssertEqual(streak3, 1, "Same day entry must not duplicate increment streak.")
        XCTAssertEqual(streakManager.currentStreak, 1)
    }
    
    // MARK: - D. Cross-Day Reset
    
    func test08_crossDayReset_resetsCompletionState() {
        let baseDate = Date()
        sut.dateProvider = { baseDate }
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted)
        
        // Advance to next day (+24 hours)
        let nextDay = baseDate.addingTimeInterval(86400 + 60)
        sut.dateProvider = { nextDay }
        sut.checkAndResetDailyIfNeeded()
        
        // Then: Counts reset, completion block is hidden
        XCTAssertFalse(
            sut.isTodayPracticeFullyCompleted,
            "Next day reset must hide completion block and reset completed counts."
        )
        XCTAssertEqual(sut.todayCompletedWordsCount, 0)
        XCTAssertEqual(sut.todayCompletedCount, 0)
    }
    
    // MARK: - E. Quota & Rewarded Ad Retained / Hidden Rules
    
    func test09_bonusAdRewardRetainedWhenCompletedBaseQuota() {
        // Given: Free user completed 10/10 base quota, has not claimed reward yet
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        
        // Then: User completed base quota, but ad reward entry remains available
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted)
        XCTAssertTrue(sut.canClaimDailyComboReward)
        XCTAssertTrue(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "Base quota completed with unclaimed reward must still display the ad button."
        )
    }
    
    func test10_bonusAdRewardConsumedAndCompleted_hidesAdButton() {
        // Given: Free user claimed the daily combo reward (+5 words, +5 quiz)
        let claimed = sut.grantDailyComboReward(count: 5, sessionID: "test_session_10")
        XCTAssertTrue(claimed)
        
        // Completed all 15 words and 15 quiz questions
        sut.setPracticeCountsForTesting(words: 15, quiz: 15)
        
        // Then: Today practice is fully completed, no more rewards can be claimed, ad button is hidden
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted)
        XCTAssertFalse(sut.canClaimDailyComboReward)
        XCTAssertFalse(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "When all base + bonus quota is completed, ad button must be hidden."
        )
    }
    
    func test11_proUser_neverShowsAdButtonEvenWhenCompleted() {
        // Given: PRO user completed today's practice
        sut.isPremiumProvider = { true }
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        
        // Then: PRO never sees the ad button, but sees completion state
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted)
        XCTAssertFalse(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "PRO user must never see the rewarded ad button."
        )
    }
    
    // MARK: - F. Stats Grid Data Integrity
    
    func test12_statsGridDataIntegrity() {
        let stats = DatabaseManager.shared.getStatistics()
        
        // Verify stats data source integrity
        XCTAssertGreaterThanOrEqual(stats.totalWords, 0, "Total words must be non-negative.")
        XCTAssertGreaterThanOrEqual(stats.learnedWords, 0, "Learned words must be non-negative.")
        XCTAssertGreaterThanOrEqual(stats.accuracy, 0.0, "Accuracy must be between 0.0 and 100.0.")
        XCTAssertLessThanOrEqual(stats.accuracy, 100.0, "Accuracy must not exceed 100.0.")
        
        // Ensure stats grid view initializes cleanly without crashing
        let grid = DashboardStatsGrid(
            learnedWords: stats.learnedWords,
            totalWords: stats.totalWords,
            accuracy: stats.accuracy,
            studyStreak: streakManager.currentStreak
        )
        XCTAssertNotNil(grid)
    }
}
