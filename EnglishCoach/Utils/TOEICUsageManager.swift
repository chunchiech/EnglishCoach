import Foundation
import Combine

@MainActor
public final class TOEICUsageManager: ObservableObject {
    public static let shared = TOEICUsageManager()
    
    public static let maxFreeDailyQuestionsPerPart: Int = 1
    public static let rewardedBonusPerWatch: Int = 1
    
    // Keys
    private let kDailyUsageDate = "toeic_usage_date"
    private func kDailyUsedKey(for part: TOEICPart) -> String { "toeic_daily_used_\(part.rawValue)" }
    private func kBonusQuotaKey(for part: TOEICPart) -> String { "toeic_bonus_quota_\(part.rawValue)" }
    private func kUnlockedQuestionsKey(for part: TOEICPart) -> String { "toeic_unlocked_questions_\(part.rawValue)" }
    
    private let userDefaults: UserDefaults
    private let calendar: Calendar
    private let dateProvider: () -> Date
    private let isPremiumProvider: @MainActor () -> Bool
    
    @Published public private(set) var dailyUsedCount: [TOEICPart: Int] = [:]
    @Published public private(set) var bonusQuota: [TOEICPart: Int] = [:]
    @Published public private(set) var unlockedQuestionIDs: [TOEICPart: Set<String>] = [:]
    
    private var cancellables = Set<AnyCancellable>()
    
    public init(
        userDefaults: UserDefaults = .standard,
        calendar: Calendar = .current,
        dateProvider: (() -> Date)? = nil,
        isPremiumProvider: (@MainActor () -> Bool)? = nil
    ) {
        self.userDefaults = userDefaults
        self.calendar = calendar
        self.dateProvider = dateProvider ?? { Date() }
        self.isPremiumProvider = isPremiumProvider ?? { PremiumManager.shared.isPremium }
        
        loadInitialState()
        
        // Listen to premium status changes
        PremiumManager.shared.$isPremium
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    public var isPremiumUser: Bool {
        isPremiumProvider()
    }
    
    // MARK: - State Inspection
    
    public func remainingFreeQuestions(for part: TOEICPart) -> Int {
        if isPremiumUser { return Int.max }
        checkAndResetDailyIfNeeded()
        let used = dailyUsedCount[part] ?? 0
        return max(0, Self.maxFreeDailyQuestionsPerPart - used)
    }
    
    public func bonusQuestions(for part: TOEICPart) -> Int {
        checkAndResetDailyIfNeeded()
        return bonusQuota[part] ?? 0
    }
    
    public func totalRemainingQuestions(for part: TOEICPart) -> Int {
        if isPremiumUser { return Int.max }
        return remainingFreeQuestions(for: part) + bonusQuestions(for: part)
    }
    
    public func canPractice(part: TOEICPart, questionId: String? = nil) -> Bool {
        if isPremiumUser { return true }
        checkAndResetDailyIfNeeded()
        
        // If question was already unlocked/practiced, free to re-view without deducting
        if let qid = questionId, isQuestionUnlocked(part: part, questionId: qid) {
            return true
        }
        
        return totalRemainingQuestions(for: part) > 0
    }
    
    public func isQuestionUnlocked(part: TOEICPart, questionId: String) -> Bool {
        return unlockedQuestionIDs[part]?.contains(questionId) ?? false
    }
    
    // MARK: - Quota Consumption
    
    @discardableResult
    public func recordQuestionAttempt(part: TOEICPart, questionId: String) -> Bool {
        if isPremiumUser {
            var set = unlockedQuestionIDs[part] ?? []
            set.insert(questionId)
            unlockedQuestionIDs[part] = set
            saveUnlockedQuestions(for: part)
            return true
        }
        
        checkAndResetDailyIfNeeded()
        
        // If already unlocked, do not re-deduct
        if isQuestionUnlocked(part: part, questionId: questionId) {
            return true
        }
        
        guard canPractice(part: part) else {
            return false
        }
        
        // Deduct free first, then bonus
        let currentUsed = dailyUsedCount[part] ?? 0
        if currentUsed < Self.maxFreeDailyQuestionsPerPart {
            dailyUsedCount[part] = currentUsed + 1
            userDefaults.set(currentUsed + 1, forKey: kDailyUsedKey(for: part))
        } else {
            let currentBonus = bonusQuota[part] ?? 0
            if currentBonus > 0 {
                bonusQuota[part] = currentBonus - 1
                userDefaults.set(currentBonus - 1, forKey: kBonusQuotaKey(for: part))
            }
        }
        
        var set = unlockedQuestionIDs[part] ?? []
        set.insert(questionId)
        unlockedQuestionIDs[part] = set
        saveUnlockedQuestions(for: part)
        
        objectWillChange.send()
        return true
    }
    
    // MARK: - Rewarded Ads Grant
    
    @discardableResult
    public func grantBonusQuestion(for part: TOEICPart, count: Int = 1, sessionID: String? = nil) -> Bool {
        checkAndResetDailyIfNeeded()
        
        if let sessionID = sessionID {
            guard AdManager.shared.claimReward(for: sessionID) else {
                print("TOEICUsageManager: Duplicate reward claim rejected for session \(sessionID)")
                return false
            }
        }
        
        let current = bonusQuota[part] ?? 0
        let newBonus = current + count
        bonusQuota[part] = newBonus
        userDefaults.set(newBonus, forKey: kBonusQuotaKey(for: part))
        
        objectWillChange.send()
        return true
    }
    
    // MARK: - Daily Rollover & Persistence
    
    public func checkAndResetDailyIfNeeded() {
        let currentDateString = getCurrentDateString()
        let savedDate = userDefaults.string(forKey: kDailyUsageDate)
        
        if savedDate != currentDateString {
            // New day: reset daily used count, but PRESERVE bonus quota and unlocked questions
            for part in TOEICPart.allCases {
                dailyUsedCount[part] = 0
                userDefaults.set(0, forKey: kDailyUsedKey(for: part))
            }
            userDefaults.set(currentDateString, forKey: kDailyUsageDate)
            objectWillChange.send()
        }
    }
    
    private func loadInitialState() {
        checkAndResetDailyIfNeeded()
        for part in TOEICPart.allCases {
            dailyUsedCount[part] = userDefaults.integer(forKey: kDailyUsedKey(for: part))
            bonusQuota[part] = userDefaults.integer(forKey: kBonusQuotaKey(for: part))
            let savedList = userDefaults.stringArray(forKey: kUnlockedQuestionsKey(for: part)) ?? []
            unlockedQuestionIDs[part] = Set(savedList)
        }
    }
    
    private func saveUnlockedQuestions(for part: TOEICPart) {
        let list = Array(unlockedQuestionIDs[part] ?? [])
        userDefaults.set(list, forKey: kUnlockedQuestionsKey(for: part))
    }
    
    private func getCurrentDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.calendar = calendar
        return formatter.string(from: dateProvider())
    }
    
    public func resetForTesting() {
        for part in TOEICPart.allCases {
            userDefaults.removeObject(forKey: kDailyUsedKey(for: part))
            userDefaults.removeObject(forKey: kBonusQuotaKey(for: part))
            userDefaults.removeObject(forKey: kUnlockedQuestionsKey(for: part))
            dailyUsedCount[part] = 0
            bonusQuota[part] = 0
            unlockedQuestionIDs[part] = []
        }
        userDefaults.removeObject(forKey: kDailyUsageDate)
        objectWillChange.send()
    }
}
