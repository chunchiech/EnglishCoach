import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class TOEICReadingShareCelebrationTests: XCTestCase {
    
    private var sut: TOEICReadingUsageManager!
    private var reviewManager: AppReviewManager!
    private var userDefaults: UserDefaults!
    
    override func setUp() async throws {
        try await super.setUp()
        userDefaults = UserDefaults(suiteName: "TOEICReadingShareCelebrationTests")!
        userDefaults.removePersistentDomain(forName: "TOEICReadingShareCelebrationTests")
        
        sut = TOEICReadingUsageManager(
            userDefaults: userDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        
        reviewManager = AppReviewManager(userDefaults: userDefaults)
    }
    
    override func tearDown() async throws {
        userDefaults.removePersistentDomain(forName: "TOEICReadingShareCelebrationTests")
        try await super.tearDown()
    }
    
    // MARK: - 1. 免費用戶分享成功後永久解鎖 Part 5–7
    
    func test01_freeUser_shareSuccess_permanentlyUnlocksPart5Part6Part7() {
        // Given: Free user has not shared yet
        XCTAssertFalse(sut.isReadingUnlockedViaShare, "Fresh free user must not be unlocked via share.")
        XCTAssertFalse(sut.isReadingUnlockedPermanently, "Fresh free user must not be unlocked permanently.")
        
        // When: User successfully completes share action (completed == true)
        sut.unlockReadingViaShare()
        
        // Then: Reading is permanently unlocked across all parts
        XCTAssertTrue(sut.isReadingUnlockedViaShare, "User must be unlocked via share.")
        XCTAssertTrue(sut.isReadingUnlockedPermanently, "User must be unlocked permanently.")
        
        // Verification for Part 5, 6, 7 question access
        XCTAssertTrue(sut.isQuestionUnlocked("part5_q001"))
        XCTAssertTrue(sut.isQuestionUnlocked("part6_q001"))
        XCTAssertTrue(sut.isQuestionUnlocked("part7_q001"))
        XCTAssertTrue(sut.canAnswer(questionId: "part5_q001"))
        XCTAssertTrue(sut.canAnswer(questionId: "part6_q001"))
        XCTAssertTrue(sut.canAnswer(questionId: "part7_q001"))
    }
    
    // MARK: - 2. 分享取消不解鎖
    
    func test02_freeUser_shareCancelled_doesNotUnlockReading() {
        // Given: Free user attempts to share but cancels (completed == false)
        let completed = false
        
        if completed {
            sut.unlockReadingViaShare()
        }
        
        // Then: Reading remains locked
        XCTAssertFalse(
            sut.isReadingUnlockedViaShare,
            "Cancelling share (completed == false) must NOT grant reading unlock."
        )
        XCTAssertFalse(
            sut.isReadingUnlockedPermanently,
            "Permanent reading unlock must remain false when share is cancelled."
        )
    }
    
    // MARK: - 3. PRO 用戶直接解鎖，不需要分享
    
    func test03_proUser_directlyUnlocked_withoutNeedingShare() {
        // Given: User is PRO, has NOT shared
        let proUsageManager = TOEICReadingUsageManager(
            userDefaults: userDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertFalse(proUsageManager.isReadingUnlockedViaShare, "PRO user has not shared.")
        
        // Then: PRO user has immediate permanent unlock access
        XCTAssertTrue(
            proUsageManager.isReadingUnlockedPermanently,
            "PRO users must have direct permanent reading unlock without needing to share."
        )
        XCTAssertTrue(proUsageManager.canAnswer(questionId: "part5_q001"))
        XCTAssertTrue(proUsageManager.canAnswer(questionId: "part6_q001"))
        XCTAssertTrue(proUsageManager.canAnswer(questionId: "part7_q001"))
    }
    
    // MARK: - 4. 主動評價已全面移除，閱讀解鎖權益完全獨立不受干擾
    
    func test04_reviewInvitation_doesNotAffectReadingUnlockStatus() {
        // Given: Free user unlocked via share
        sut.unlockReadingViaShare()
        XCTAssertTrue(sut.isReadingUnlockedPermanently)
        
        // When: Active review prompts are completely disabled
        XCTAssertFalse(AppReviewManager.isActiveReviewPromptEnabled)
        var reviewActionTriggered = false
        reviewManager.requestOfficialStoreReview(milestone: .toeicReadingUnlocked) {
            reviewActionTriggered = true
        }
        
        // Then: No review prompt triggers and reading unlock is strictly preserved
        XCTAssertFalse(reviewActionTriggered, "Active review prompts must never trigger.")
        XCTAssertTrue(
            sut.isReadingUnlockedPermanently,
            "Reading unlock must remain strictly preserved without any review dependency."
        )
    }
    
    // MARK: - 5. 評價視窗未顯示時仍可正常使用
    
    func test05_reviewPromptNotShown_stillAllowsFullReadingAccess() {
        // Given: User unlocked reading via share
        sut.unlockReadingViaShare()
        
        // And: Review condition fails (e.g. paywall active or rate limited)
        let canReview = reviewManager.canRequestReview(todayCompletedCount: 2, isPaywallActive: true)
        XCTAssertFalse(canReview, "Review must not show when conditions are not met.")
        
        // Then: User still has complete, unhindered access to all reading questions
        XCTAssertTrue(sut.isReadingUnlockedPermanently)
        XCTAssertTrue(sut.canAnswer(questionId: "part5_all_100"))
    }
    
    // MARK: - 6. 解鎖成功動畫不會重複發放權限（冪等性）
    
    func test06_unlockCelebration_isIdempotent_noDuplicateGrantSideEffects() {
        // Given: User unlocks via share first time
        sut.unlockReadingViaShare()
        XCTAssertTrue(sut.isReadingUnlockedViaShare)
        
        // When: Celebration view or re-share triggers unlock again
        sut.unlockReadingViaShare()
        sut.unlockReadingViaShare()
        
        // Then: State remains reliably true, persisted flag remains clean true
        XCTAssertTrue(sut.isReadingUnlockedViaShare)
        XCTAssertTrue(sut.isReadingUnlockedPermanently)
        XCTAssertTrue(userDefaults.bool(forKey: sut.kReadingUnlockedViaShare))
    }
    
    // MARK: - 7. View Instantiation & Mascot Verification
    
    func test07_viewInstantiation_andMascotStates() {
        // Verify Bobo mascot view instantiates cleanly
        let standardMascot = BoboCelebrationParrotView(isCelebrating: false, size: 100)
        XCTAssertNotNil(standardMascot)
        
        let celebrationMascot = BoboCelebrationParrotView(isCelebrating: true, size: 120)
        XCTAssertNotNil(celebrationMascot)
        
        // Verify Share Unlock View instantiates cleanly
        var startReadingTriggered = false
        let shareView = TOEICReadingShareUnlockView(onStartReading: {
            startReadingTriggered = true
        })
        XCTAssertNotNil(shareView)
        XCTAssertFalse(startReadingTriggered)
    }
}
