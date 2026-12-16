import Foundation
import Combine

/// Protocol defining the TOEIC Reading Usage & Quota contracts
@MainActor
public protocol TOEICReadingUsageManagerProtocol: AnyObject {
    var maxDailyFreeQuestions: Int { get }
    var maxDailyFreeCount: Int { get }
    var todayCompletedCount: Int { get }
    var bonusQuota: Int { get }
    var remainingFreeCount: Int { get }
    var totalRemainingQuota: Int { get }
    var isPremiumUser: Bool { get }
    var unlockedQuestionIDs: Set<String> { get }
    
    func canAnswer(questionId: String) -> Bool
    func isQuestionUnlocked(_ questionId: String) -> Bool
    func consumeQuota(for questionId: String) -> Bool
    func grantBonusReadingQuestion(sessionID: String?) -> Bool
    func canClaimRewardedAd() -> Bool
    func checkAndResetDailyIfNeeded(on date: Date?)
    func resetForTesting(completedCount: Int, bonusQuota: Int, unlockedQuestions: Set<String>, date: Date?)
}

/// Centralized manager for TOEIC Reading daily free quota, shared across Part 5, 6, and 7,
/// with AdMob rewarded ad bonus integrations (Asia/Taipei timezone).
@MainActor
public final class TOEICReadingUsageManager: ObservableObject, TOEICReadingUsageManagerProtocol {
    public static let shared = TOEICReadingUsageManager()
    
    // Limits (Phase 8: Fully Free, Unlimited)
    public static let maxFreeDailyQuestions: Int = Int.max
    public static let rewardedBonusQuestions: Int = 0
    public static let maxDailyRewardedGrants: Int = 0
    
    // Persistence Keys
    public let kDailyUsageDate = "toeic_reading_usage_date"
    public let kDailyCompletedCount = "toeic_reading_daily_completed_count"
    public let kDailyBonusQuota = "toeic_reading_bonus_quota"
    public let kUnlockedQuestionIDs = "toeic_reading_unlocked_questions"
    public let kDailyRewardedGrantsCount = "toeic_reading_daily_rewarded_grants"
    public let kClaimedRewardSessionIDs = "toeic_reading_claimed_session_ids"
    public let kReadingUnlockedViaShare = "toeic_reading_unlocked_via_share"
    
    // Published State
    @Published public private(set) var todayCompletedCount: Int = 0
    @Published public private(set) var bonusQuota: Int = 0
    @Published public private(set) var todayRewardedGrantsCount: Int = 0
    @Published public private(set) var unlockedQuestionIDs: Set<String> = []
    @Published public private(set) var todayDateString: String = ""
    @Published public private(set) var isReadingUnlockedViaShare: Bool = false
    public var isPremiumUser: Bool {
        isPremiumProvider()
    }
    
    /// User has unlocked reading permanently either through PRO entitlement or by completing the share action.
    public var isReadingUnlockedPermanently: Bool {
        isPremiumUser || isReadingUnlockedViaShare
    }
    
    /// User has completed their 1 free trial question and now requires share to unlock.
    public var hasCompletedTrial: Bool {
        isReadingUnlockedPermanently || todayCompletedCount >= 1 || !unlockedQuestionIDs.isEmpty
    }
    
    private var userDefaults: UserDefaults
    public var dateProvider: () -> Date
    private let isPremiumProvider: @MainActor () -> Bool
    private var cancellables = Set<AnyCancellable>()
    private var claimedRewardSessionIDs: Set<String> = []
    
    public init(
        userDefaults: UserDefaults = .standard,
        dateProvider: (() -> Date)? = nil,
        isPremiumProvider: (@MainActor () -> Bool)? = nil
    ) {
        self.userDefaults = userDefaults
        let resolvedDateProvider = dateProvider ?? { Date() }
        let resolvedPremiumProvider = isPremiumProvider ?? { PremiumManager.shared.isPremium }
        self.dateProvider = resolvedDateProvider
        self.isPremiumProvider = resolvedPremiumProvider
        
        loadInitialState()
        checkAndResetDailyIfNeeded()
        
        // Listen to PremiumManager changes
        PremiumManager.shared.$isPremium
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.objectWillChange.send()
            }
            .store(in: &cancellables)
        
        // Listen to DailyRewardQuotaManager shared daily quota broadcasts
        NotificationCenter.default.publisher(for: .dailyRewardQuotaDidChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Date Formatting (Asia/Taipei)
    
    public func getTaipeiDateString(from date: Date? = nil) -> String {
        let targetDate = date ?? dateProvider()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = DailyRewardQuotaManager.taipeiTimeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: targetDate)
    }
    
    // MARK: - Calculated Quota Metrics
    
    public var maxDailyFreeQuestions: Int {
        Self.maxFreeDailyQuestions
    }
    
    public var maxDailyFreeCount: Int {
        Self.maxFreeDailyQuestions
    }
    
    public var remainingFreeCount: Int {
        Int.max
    }
    
    public var totalRemainingQuota: Int {
        Int.max
    }
    
    // MARK: - State Inspection
    
    public func isQuestionUnlocked(_ questionId: String) -> Bool {
        return true
    }
    
    public func canAnswer(questionId: String) -> Bool {
        return true
    }
    
    public func canClaimRewardedAd() -> Bool {
        // Phase 9: Reading is unlocked permanently via share; no rewarded ads needed
        return false
    }
    
    public var canClaimRewardedQuestion: Bool {
        return false
    }
    
    public var isDailyLimitReached: Bool {
        return false
    }
    
    // MARK: - Share to Unlock Permanently
    
    // MARK: - Phase 13.1 First Question Share Prompt Gating
    public let kHasSeenFirstQuestionSharePrompt = "toeic_reading_has_seen_first_question_share_prompt"
    
    public var hasSeenFirstQuestionSharePrompt: Bool {
        get { userDefaults.bool(forKey: kHasSeenFirstQuestionSharePrompt) }
        set { userDefaults.set(newValue, forKey: kHasSeenFirstQuestionSharePrompt) }
    }
    
    // MARK: - Phase 13.2 Christmas Popup Diagnostics
    
    public struct PromptDiagnosticRecord: Equatable {
        public let timestamp: Date
        public let christmasThemeActive: Bool
        public let isProUser: Bool
        public let readingUnlockedViaShare: Bool
        public let firstQuestionCompleted: Bool
        public let hasShownChristmasPrompt: Bool
        public let promptTriggerReceived: Bool
        public let promptPresentationAttempted: Bool
        public let shouldTrigger: Bool
        public let completedCount: Int
        public let blockReasons: [String]
        
        public var statusSummary: String {
            if shouldTrigger {
                return "✅ 滿足所有條件，已成功排程 1.2 秒後彈出"
            } else {
                return "⛔️ 彈窗被阻擋：\(blockReasons.joined(separator: "；"))"
            }
        }
    }
    
    @Published public private(set) var lastDiagnostic: PromptDiagnosticRecord?
    
    @discardableResult
    public func evaluateAndRecordDiagnostic(completedCount: Int, isChristmasActive: Bool) -> PromptDiagnosticRecord {
        var reasons: [String] = []
        if isPremiumUser {
            reasons.append("PRO 使用者已具備無限閱讀權限 (isProUser == true)")
        }
        if isReadingUnlockedPermanently {
            reasons.append("使用者已永久解鎖 TOEIC 閱讀題庫 (readingUnlockedViaShare == true)")
        }
        if hasSeenFirstQuestionSharePrompt {
            reasons.append("本週期已看過或已關閉彈窗 (hasSeenFirstQuestionSharePrompt == true)")
        }
        if completedCount < 1 {
            reasons.append("尚未完成第一題作答 (completedCount == \(completedCount) < 1)")
        }
        if !isChristmasActive {
            reasons.append("非聖誕季期間 (isChristmasThemeActive == false)")
        }
        
        let should = shouldTriggerSharePromptAfterFirstQuestion(completedCount: completedCount)
        let record = PromptDiagnosticRecord(
            timestamp: dateProvider(),
            christmasThemeActive: isChristmasActive,
            isProUser: isPremiumUser,
            readingUnlockedViaShare: isReadingUnlockedViaShare,
            firstQuestionCompleted: completedCount >= 1,
            hasShownChristmasPrompt: hasSeenFirstQuestionSharePrompt,
            promptTriggerReceived: true,
            promptPresentationAttempted: should,
            shouldTrigger: should,
            completedCount: completedCount,
            blockReasons: reasons
        )
        self.lastDiagnostic = record
        
        #if DEBUG
        print("🎄 [ChristmasPromptDiagnostic] =========================================")
        print("   • Timestamp: \(record.timestamp)")
        print("   • ChristmasThemeActive: \(record.christmasThemeActive)")
        print("   • isProUser: \(record.isProUser)")
        print("   • readingUnlockedViaShare: \(record.readingUnlockedViaShare)")
        print("   • firstQuestionCompleted: \(record.firstQuestionCompleted) (completedCount: \(record.completedCount))")
        print("   • hasShownChristmasPrompt: \(record.hasShownChristmasPrompt)")
        print("   • promptTriggerReceived: \(record.promptTriggerReceived)")
        print("   • promptPresentationAttempted: \(record.promptPresentationAttempted)")
        print("   • Result: \(record.statusSummary)")
        print("🎄 =====================================================================")
        #endif
        
        return record
    }
    
    /// Evaluates whether the share unlock sheet should be displayed after completing the first question.
    /// Requirements:
    /// 1. User must be a free user (!isPremiumUser).
    /// 2. Has not already unlocked reading permanently (!isReadingUnlockedPermanently).
    /// 3. Has not already seen or dismissed the prompt in this cycle (!hasSeenFirstQuestionSharePrompt).
    /// 4. Has completed at least 1 reading question (completedCount >= 1).
    public func shouldTriggerSharePromptAfterFirstQuestion(completedCount: Int) -> Bool {
        guard !isPremiumUser else { return false }
        guard !isReadingUnlockedPermanently else { return false }
        guard !hasSeenFirstQuestionSharePrompt else { return false }
        guard completedCount >= 1 else { return false }
        return true
    }
    
    public func markFirstQuestionSharePromptSeen() {
        hasSeenFirstQuestionSharePrompt = true
    }
    
    public func resetFirstQuestionSharePromptForTesting() {
        hasSeenFirstQuestionSharePrompt = false
        userDefaults.removeObject(forKey: kHasSeenFirstQuestionSharePrompt)
    }
    
    /// Unlocks the full TOEIC Reading question bank permanently after completing native share action.
    public func unlockReadingViaShare() {
        self.isReadingUnlockedViaShare = true
        userDefaults.set(true, forKey: kReadingUnlockedViaShare)
        saveState()
    }
    
    // MARK: - Quota Consumption
    
    @discardableResult
    public func consumeQuota(for questionId: String) -> Bool {
        if isPremiumUser { return true }
        checkAndResetDailyIfNeeded()
        todayCompletedCount += 1
        if !unlockedQuestionIDs.contains(questionId) {
            unlockedQuestionIDs.insert(questionId)
        }
        saveState()
        return true
    }
    
    // MARK: - Rewarded Ad Grant
    
    @discardableResult
    public func grantBonusReadingQuestion(sessionID: String? = nil) -> Bool {
        // Phase 8: Reading is 100% free; no rewarded ads needed.
        return false
    }
    
    // MARK: - Daily Rollover (Asia/Taipei)
    
    public func checkAndResetDailyIfNeeded(on date: Date? = nil) {
        let currentDateString = getTaipeiDateString(from: date)
        let savedDate = userDefaults.string(forKey: kDailyUsageDate)
        
        if savedDate != currentDateString {
            self.todayCompletedCount = 0
            self.todayRewardedGrantsCount = 0
            self.todayDateString = currentDateString
            
            userDefaults.set(currentDateString, forKey: kDailyUsageDate)
            userDefaults.set(0, forKey: kDailyCompletedCount)
            userDefaults.set(0, forKey: kDailyRewardedGrantsCount)
            // Bonus quota, claimed sessions and already unlocked questions persist
        }
    }
    
    // MARK: - Persistence
    
    private func saveState() {
        userDefaults.set(todayCompletedCount, forKey: kDailyCompletedCount)
        userDefaults.set(bonusQuota, forKey: kDailyBonusQuota)
        userDefaults.set(todayRewardedGrantsCount, forKey: kDailyRewardedGrantsCount)
        userDefaults.set(Array(unlockedQuestionIDs), forKey: kUnlockedQuestionIDs)
        userDefaults.set(Array(claimedRewardSessionIDs), forKey: kClaimedRewardSessionIDs)
        userDefaults.set(isReadingUnlockedViaShare, forKey: kReadingUnlockedViaShare)
        objectWillChange.send()
    }
    
    private func loadInitialState() {
        self.todayDateString = getTaipeiDateString()
        self.todayCompletedCount = userDefaults.integer(forKey: kDailyCompletedCount)
        self.bonusQuota = userDefaults.integer(forKey: kDailyBonusQuota)
        self.todayRewardedGrantsCount = userDefaults.integer(forKey: kDailyRewardedGrantsCount)
        self.isReadingUnlockedViaShare = userDefaults.bool(forKey: kReadingUnlockedViaShare)
        
        let savedUnlocked = userDefaults.stringArray(forKey: kUnlockedQuestionIDs) ?? []
        self.unlockedQuestionIDs = Set(savedUnlocked)
        
        let savedSessions = userDefaults.stringArray(forKey: kClaimedRewardSessionIDs) ?? []
        self.claimedRewardSessionIDs = Set(savedSessions)
    }
    
    // MARK: - Testing Support
    
    public func resetForTesting(
        completedCount: Int,
        bonusQuota: Int,
        unlockedQuestions: Set<String>,
        date: Date?
    ) {
        resetForTesting(
            completedCount: completedCount,
            bonusQuota: bonusQuota,
            unlockedQuestions: unlockedQuestions,
            isUnlockedViaShare: false,
            date: date
        )
    }
    
    public func resetForTesting(
        completedCount: Int = 0,
        bonusQuota: Int = 0,
        unlockedQuestions: Set<String> = [],
        isUnlockedViaShare: Bool = false,
        date: Date? = nil
    ) {
        let dateStr = getTaipeiDateString(from: date)
        self.todayDateString = dateStr
        self.todayCompletedCount = completedCount
        self.bonusQuota = bonusQuota
        self.todayRewardedGrantsCount = 0
        self.unlockedQuestionIDs = unlockedQuestions
        self.claimedRewardSessionIDs = []
        self.isReadingUnlockedViaShare = isUnlockedViaShare
        
        userDefaults.set(dateStr, forKey: kDailyUsageDate)
        userDefaults.set(completedCount, forKey: kDailyCompletedCount)
        userDefaults.set(bonusQuota, forKey: kDailyBonusQuota)
        userDefaults.set(0, forKey: kDailyRewardedGrantsCount)
        userDefaults.set(Array(unlockedQuestions), forKey: kUnlockedQuestionIDs)
        userDefaults.set(isUnlockedViaShare, forKey: kReadingUnlockedViaShare)
        userDefaults.removeObject(forKey: kClaimedRewardSessionIDs)
        objectWillChange.send()
    }
}
