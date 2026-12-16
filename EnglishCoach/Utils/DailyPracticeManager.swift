import Foundation
import Combine

@MainActor
public class DailyPracticeManager: ObservableObject {
    public static let shared = DailyPracticeManager()
    
    public nonisolated static let maxFreeDailyQuestions = 10
    public nonisolated static let rewardedBonusQuestions = 5
    public nonisolated static let maxDailyRewardedQuizGrants = 1
    public nonisolated static let maxDailyQuizQuestionsTotal = 15
    public nonisolated static let maxFreeDailyWords = 10
    public nonisolated static let rewardedBonusWords = 5
    public nonisolated static let maxDailyRewardedWordGrants = 1
    public nonisolated static let maxDailyWordsTotal = 15
    public nonisolated static let maxDailyRewardedComboGrants = 1
    public nonisolated static let premiumTargetOptions: [Int] = [5, 10, 20, 30, 50, 100]
    public nonisolated static let defaultPremiumDailyTarget: Int = 10
    
    public nonisolated static let rewardedWordGrantsKey = "daily_rewarded_word_grants_count"
    public nonisolated static let rewardedQuizGrantsKey = "daily_rewarded_quiz_grants_count"
    public nonisolated static let bonusQuizQuestionsKey = "daily_practice_bonus_quiz_questions"
    public nonisolated static let dailyCompletedWordsCountKey = "daily_completed_words_count"
    public nonisolated static let rewardedComboGrantsKey = "daily_rewarded_combo_grants_count"
    
    private let kDailyCount = "daily_practice_completed_count"
    private let kDailyDate = "daily_practice_date"
    private let kDailyQuestionIds = "daily_practice_question_ids"
    private let kPremiumDailyTarget = "premium_daily_target"
    private let kDailyRewardedWordGrants = rewardedWordGrantsKey
    private let kDailyRewardedQuizGrants = rewardedQuizGrantsKey
    private let kBonusQuizQuestions = bonusQuizQuestionsKey
    private let kDailyCompletedWordsCount = dailyCompletedWordsCountKey
    
    @Published public private(set) var todayCompletedCount: Int = 0
    @Published public private(set) var bonusQuizQuestions: Int = 0
    @Published public private(set) var todayRewardedWordGrantsCount: Int = 0
    @Published public private(set) var todayRewardedQuizGrantsCount: Int = 0
    @Published public private(set) var todayCompletedWordsCount: Int = 0
    @Published public private(set) var premiumDailyTarget: Int = 10
    
    public enum QuizDailyRewardState: Equatable {
        case premium
        case eligibleForReward(remainingFree: Int)
        case rewardClaimedIncomplete(completed: Int, total: Int, remaining: Int)
        case fullyCompleted(completed: Int, total: Int)
    }
    
    public var quizDailyRewardState: QuizDailyRewardState {
        if isPremiumUser {
            return .premium
        }
        checkAndResetDailyIfNeeded()
        if todayCompletedCount >= Self.maxDailyQuizQuestionsTotal || (todayRewardedQuizGrantsCount >= Self.maxDailyRewardedQuizGrants && totalRemainingQuestions == 0) {
            return .fullyCompleted(completed: todayCompletedCount, total: effectiveDailyQuizLimit)
        }
        if todayRewardedQuizGrantsCount >= Self.maxDailyRewardedQuizGrants {
            return .rewardClaimedIncomplete(completed: todayCompletedCount, total: effectiveDailyQuizLimit, remaining: totalRemainingQuestions)
        }
        return .eligibleForReward(remainingFree: remainingFreeQuestions)
    }
    
    public var displayedCompletedCount: Int {
        if isPremiumUser {
            if premiumDailyTarget == -1 {
                return todayCompletedCount
            }
            return min(todayCompletedCount, premiumDailyTarget)
        }
        return min(todayCompletedCount, effectiveDailyQuizLimit)
    }
    
    public var totalQuizQuestionsCompletedToday: Int {
        return todayCompletedCount
    }
    
    public var effectiveDailyQuizLimit: Int {
        if isPremiumUser {
            return premiumDailyTarget
        }
        return Self.maxFreeDailyQuestions + (todayRewardedQuizGrantsCount * Self.rewardedBonusQuestions)
    }
    
    public var displayedCompletedWordsCount: Int {
        return min(todayCompletedWordsCount, effectiveDailyWordLimit)
    }
    
    public var dateProvider: () -> Date = { Date() }
    private var completedQuestionIds: Set<String> = []
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        var resolvedTarget = Self.defaultPremiumDailyTarget
        if let savedTarget = UserDefaults.standard.object(forKey: kPremiumDailyTarget) as? Int {
            if savedTarget == 200 || savedTarget == 300 || savedTarget == -1 {
                // Safely migrate deprecated 200 / 300 / Unlimited (-1) options to 100
                resolvedTarget = 100
                UserDefaults.standard.set(100, forKey: kPremiumDailyTarget)
            } else if Self.premiumTargetOptions.contains(savedTarget) {
                resolvedTarget = savedTarget
            } else {
                resolvedTarget = Self.defaultPremiumDailyTarget
                UserDefaults.standard.set(Self.defaultPremiumDailyTarget, forKey: kPremiumDailyTarget)
            }
        } else {
            UserDefaults.standard.set(Self.defaultPremiumDailyTarget, forKey: kPremiumDailyTarget)
        }
        self.premiumDailyTarget = resolvedTarget
        self.todayCompletedWordsCount = UserDefaults.standard.integer(forKey: kDailyCompletedWordsCount)
        checkAndResetDailyIfNeeded()
        
        PremiumManager.shared.$isPremium
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
            
        NotificationCenter.default.publisher(for: .dailyRewardQuotaDidChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    public func setPremiumDailyTarget(_ target: Int) {
        guard Self.premiumTargetOptions.contains(target) else { return }
        if self.premiumDailyTarget != target {
            self.premiumDailyTarget = target
            UserDefaults.standard.set(target, forKey: kPremiumDailyTarget)
        }
    }
    
    public var isPremiumProvider: () -> Bool = { PremiumManager.shared.isPremium }
    public var isPremiumUser: Bool {
        return isPremiumProvider()
    }
    
    public var effectiveDailyLimit: Int {
        if isPremiumUser {
            return premiumDailyTarget
        }
        return effectiveDailyQuizLimit
    }
    
    public var isDailyLimitReached: Bool {
        if isPremiumUser {
            if premiumDailyTarget == -1 {
                return false // 不限
            }
            return todayCompletedCount >= premiumDailyTarget
        }
        return totalRemainingQuestions == 0
    }
    
    public var remainingFreeQuestions: Int {
        return max(0, Self.maxFreeDailyQuestions - todayCompletedCount)
    }
    
    public var totalRemainingQuestions: Int {
        if isPremiumUser {
            if premiumDailyTarget == -1 {
                return Int.max
            }
            return max(0, premiumDailyTarget - todayCompletedCount)
        }
        return remainingFreeQuestions + bonusQuizQuestions
    }
    
    public var canClaimDailyComboReward: Bool {
        if isPremiumUser { return false }
        checkAndResetDailyIfNeeded()
        guard DailyRewardQuotaManager.shared.canClaimDailyReward(on: dateProvider(), isPremium: isPremiumUser) else {
            return false
        }
        return todayRewardedQuizGrantsCount < Self.maxDailyRewardedComboGrants && todayCompletedCount < Self.maxDailyQuizQuestionsTotal
    }
    
    public var canClaimRewardedWords: Bool {
        return canClaimDailyComboReward
    }
    
    public var canClaimRewardedQuiz: Bool {
        return canClaimDailyComboReward
    }
    
    public var effectiveDailyWordLimit: Int {
        if isPremiumUser {
            return premiumDailyTarget == -1 ? 50 : premiumDailyTarget
        }
        return Self.maxFreeDailyWords + (todayRewardedWordGrantsCount * Self.rewardedBonusWords)
    }
    
    // MARK: - Daily Practice Completion & Rewarded Ad Visibility
    
    /// Checks whether user has completed all currently available words and quiz quota for today.
    /// Does not rely solely on `todayProgress >= 1.0` or quiz count alone; checks both actual words and quiz questions.
    public var isTodayPracticeFullyCompleted: Bool {
        if isPremiumUser {
            if premiumDailyTarget == -1 {
                return false
            }
            return todayCompletedCount >= premiumDailyTarget
        }
        checkAndResetDailyIfNeeded()
        let wordsCompleted = todayCompletedWordsCount >= effectiveDailyWordLimit
        let quizCompleted = todayCompletedCount >= effectiveDailyQuizLimit
        return wordsCompleted && quizCompleted
    }
    
    /// Determines whether the "看廣告，解鎖 5 個單字＋5 題測驗" button should be displayed on the Home Daily Practice card.
    ///
    /// Rules:
    /// 1. PRO users never see this ad entry point.
    /// 2. When user has completed all currently available words & quiz quotas for today, hide the button,
    ///    UNLESS user is still permitted to claim another rewarded ad.
    /// 3. While there is still available quota for today (尚有可使用的今日額度時), display the ad entry according to existing rules.
    /// 4. If user consumed extra reward quota and is still allowed to watch another ad, continue showing the entry.
    /// 5. Must NOT rely solely on progress == 1.0 or single-feature limit; must check actual completed vs limits.
    public var shouldShowDailyPracticeRewardedAdButton: Bool {
        if isPremiumUser {
            return false
        }
        checkAndResetDailyIfNeeded()
        guard canClaimDailyComboReward else {
            return false
        }
        if isTodayPracticeFullyCompleted {
            return canClaimDailyComboReward
        }
        return canClaimDailyComboReward
    }
    
    /// Test helper to configure practice counts directly in unit tests
    public func setPracticeCountsForTesting(words: Int, quiz: Int) {
        self.todayCompletedWordsCount = words
        self.todayCompletedCount = quiz
        saveState()
    }
    
    public nonisolated static func getEffectiveDailyWordLimit(userDefaults: UserDefaults = .standard, isPremium: Bool) -> Int {
        if isPremium {
            let saved = userDefaults.object(forKey: "premium_daily_target") as? Int ?? 10
            return saved == -1 ? 50 : saved
        }
        let grants = max(
            userDefaults.integer(forKey: rewardedWordGrantsKey),
            userDefaults.integer(forKey: "daily_rewarded_word_grants")
        )
        return maxFreeDailyWords + (grants * rewardedBonusWords)
    }
    
    public var dailyWordTarget: Int {
        return effectiveDailyWordLimit
    }
    
    @discardableResult
    public func grantDailyComboReward(count: Int = 5, sessionID: String? = nil) -> Bool {
        checkAndResetDailyIfNeeded()
        guard canClaimDailyComboReward else { return false }
        
        return DailyRewardQuotaManager.shared.claimDailyReward(
            type: .combo,
            sessionID: sessionID,
            on: dateProvider(),
            isPremium: isPremiumUser
        ) {
            self.todayRewardedWordGrantsCount = 1
            self.todayRewardedQuizGrantsCount = 1
            self.bonusQuizQuestions += count
            UserDefaults.standard.removeObject(forKey: "today_learning_completed_date")
            DatabaseManager.shared.clearTodayQuizCompleted()
            self.saveState()
            return true
        }
    }
    
    @discardableResult
    public func grantRewardedWords() -> Bool {
        return grantDailyComboReward()
    }
    
    @discardableResult
    public func grantBonusQuizQuestions(count: Int = 5, sessionID: String? = nil) -> Bool {
        return grantDailyComboReward(count: count, sessionID: sessionID)
    }
    
    public var remainingQuestions: Int {
        return totalRemainingQuestions
    }
    
    public func getCompletedWordIdsToday() -> Set<Int> {
        checkAndResetDailyIfNeeded()
        var ids = Set<Int>()
        for qId in completedQuestionIds {
            if qId.hasPrefix("quiz_"), let wordId = Int(qId.dropFirst(5)) {
                ids.insert(wordId)
            }
        }
        return ids
    }
    
    public func isQuestionCompletedToday(id: String) -> Bool {
        checkAndResetDailyIfNeeded()
        let trimmedId = id.trimmingCharacters(in: .whitespacesAndNewlines)
        return completedQuestionIds.contains(trimmedId)
    }
    
    public func recordCompletedQuestion(id: String) -> Bool {
        checkAndResetDailyIfNeeded()
        
        let trimmedId = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedId.isEmpty else { return false }
        
        // Prevent double-counting the same question on the same day
        if completedQuestionIds.contains(trimmedId) {
            return false
        }
        
        completedQuestionIds.insert(trimmedId)
        todayCompletedCount += 1
        
        if !isPremiumUser && todayCompletedCount > Self.maxFreeDailyQuestions && bonusQuizQuestions > 0 {
            bonusQuizQuestions -= 1
        }
        
        saveState()
        return true
    }
    
    public func recordCompletedWordCard(index: Int) {
        checkAndResetDailyIfNeeded()
        let count = max(todayCompletedWordsCount, min(index + 1, effectiveDailyWordLimit))
        if count != todayCompletedWordsCount {
            todayCompletedWordsCount = count
            saveState()
        }
    }
    
    public func markAllDailyWordsCompleted() {
        checkAndResetDailyIfNeeded()
        if todayCompletedWordsCount < effectiveDailyWordLimit {
            todayCompletedWordsCount = effectiveDailyWordLimit
            saveState()
        }
    }
    
    public func checkAndResetDailyIfNeeded() {
        let currentDateString = getCurrentDateString()
        let savedDate = UserDefaults.standard.string(forKey: kDailyDate)
        
        // Bonus quota persists across daily resets; load it
        let savedBonus = UserDefaults.standard.integer(forKey: kBonusQuizQuestions)
        if self.bonusQuizQuestions != savedBonus {
            self.bonusQuizQuestions = savedBonus
        }
        
        if savedDate != currentDateString {
            // New day: reset daily counter and question tracking, but PRESERVE bonus quiz quota
            if self.todayCompletedCount != 0 {
                self.todayCompletedCount = 0
            }
            if self.todayRewardedWordGrantsCount != 0 {
                self.todayRewardedWordGrantsCount = 0
            }
            if self.todayRewardedQuizGrantsCount != 0 {
                self.todayRewardedQuizGrantsCount = 0
            }
            if self.todayCompletedWordsCount != 0 {
                self.todayCompletedWordsCount = 0
            }
            if !self.completedQuestionIds.isEmpty {
                self.completedQuestionIds = []
            }
            UserDefaults.standard.set(currentDateString, forKey: kDailyDate)
            UserDefaults.standard.set(0, forKey: kDailyCount)
            UserDefaults.standard.set(0, forKey: kDailyRewardedWordGrants)
            UserDefaults.standard.set(0, forKey: kDailyRewardedQuizGrants)
            UserDefaults.standard.set(0, forKey: kDailyCompletedWordsCount)
            UserDefaults.standard.set([String](), forKey: kDailyQuestionIds)
        } else {
            // Same day: load persisted counts only if different
            let savedCount = UserDefaults.standard.integer(forKey: kDailyCount)
            let savedIds = UserDefaults.standard.stringArray(forKey: kDailyQuestionIds) ?? []
            let idSet = Set(savedIds)
            let resolvedCount = max(savedCount, idSet.count)
            if self.todayCompletedCount != resolvedCount {
                self.todayCompletedCount = resolvedCount
            }
            let savedGrants = UserDefaults.standard.integer(forKey: kDailyRewardedWordGrants)
            if self.todayRewardedWordGrantsCount != savedGrants {
                self.todayRewardedWordGrantsCount = savedGrants
            }
            let savedQuizGrants = UserDefaults.standard.integer(forKey: kDailyRewardedQuizGrants)
            if self.todayRewardedQuizGrantsCount != savedQuizGrants {
                self.todayRewardedQuizGrantsCount = savedQuizGrants
            }
            let savedWords = UserDefaults.standard.integer(forKey: kDailyCompletedWordsCount)
            if self.todayCompletedWordsCount != savedWords {
                self.todayCompletedWordsCount = savedWords
            }
            if self.completedQuestionIds != idSet {
                self.completedQuestionIds = idSet
            }
        }
    }
    
    private func saveState() {
        let currentDateString = getCurrentDateString()
        UserDefaults.standard.set(currentDateString, forKey: kDailyDate)
        UserDefaults.standard.set(todayCompletedCount, forKey: kDailyCount)
        UserDefaults.standard.set(bonusQuizQuestions, forKey: kBonusQuizQuestions)
        UserDefaults.standard.set(todayRewardedWordGrantsCount, forKey: kDailyRewardedWordGrants)
        UserDefaults.standard.set(todayRewardedWordGrantsCount, forKey: "daily_rewarded_word_grants")
        UserDefaults.standard.set(todayRewardedQuizGrantsCount, forKey: kDailyRewardedQuizGrants)
        UserDefaults.standard.set(todayCompletedWordsCount, forKey: kDailyCompletedWordsCount)
        UserDefaults.standard.set(Array(completedQuestionIds), forKey: kDailyQuestionIds)
    }
    
    private func getCurrentDateString() -> String {
        return DailyRewardQuotaManager.shared.getTaipeiDateString(from: dateProvider())
    }
    
    // For unit/simulator testing
    public func resetForTesting() {
        self.isPremiumProvider = { PremiumManager.shared.isPremium }
        self.todayCompletedCount = 0
        self.bonusQuizQuestions = 0
        self.todayRewardedWordGrantsCount = 0
        self.todayRewardedQuizGrantsCount = 0
        self.todayCompletedWordsCount = 0
        self.completedQuestionIds = []
        saveState()
        DailyRewardQuotaManager.shared.resetForTesting(date: dateProvider())
    }
}
