import Foundation
import Combine

@MainActor
public protocol VoiceTranslationUsageManagerProtocol: AnyObject {
    var maxDailyFreeCount: Int { get }
    var todayCompletedCount: Int { get }
    var remainingFreeTranslations: Int { get }
    var isPremiumUser: Bool { get }
    var isDailyLimitReached: Bool { get }
    var canTranslate: Bool { get }
    
    func checkAndResetDailyIfNeeded()
    func recordSuccessfulTranslation(requestID: UUID) -> Bool
    func resetForTesting(count: Int, date: Date?)
    func resetForTesting(count: Int, rewardedGrants: Int, date: Date?)
}

@MainActor
public class VoiceTranslationUsageManager: ObservableObject, VoiceTranslationUsageManagerProtocol {
    public static let shared = VoiceTranslationUsageManager()
    
    public static let maxFreeDailyTranslations: Int = 10
    public static let rewardedBonusTranslations: Int = 10
    public static let maxDailyRewardedGrants: Int = 1
    
    public let kDailyUsageCount = "voice_translation_daily_completed_count"
    public let kDailyUsageDate = "voice_translation_daily_date"
    public let kDailyRequestIDs = "voice_translation_daily_request_ids"
    public let kDailyRewardedGrantsCount = "voice_translation_daily_rewarded_grants"
    public let kVoiceBonusQuota = "voice_translation_bonus_quota"
    
    @Published public private(set) var todayCompletedCount: Int = 0
    @Published public private(set) var bonusVoiceTranslations: Int = 0
    @Published public private(set) var todayRewardedGrantsCount: Int = 0
    @Published public private(set) var isPremiumUser: Bool = false
    
    private let userDefaults: UserDefaults
    public var dateProvider: () -> Date
    private let isPremiumProvider: @MainActor () -> Bool
    private let calendar: Calendar
    
    private var recordedRequestIDs: Set<String> = []
    private var cancellables = Set<AnyCancellable>()
    
    public init(
        userDefaults: UserDefaults = .standard,
        calendar: Calendar = .current,
        dateProvider: (() -> Date)? = nil,
        isPremiumProvider: (@MainActor () -> Bool)? = nil
    ) {
        self.userDefaults = userDefaults
        self.calendar = calendar
        let resolvedDateProvider = dateProvider ?? { Date() }
        let resolvedPremiumProvider = isPremiumProvider ?? { PremiumManager.shared.isPremium }
        self.dateProvider = resolvedDateProvider
        self.isPremiumProvider = resolvedPremiumProvider
        self.isPremiumUser = resolvedPremiumProvider()
        
        checkAndResetDailyIfNeeded()
        
        // Listen to PremiumManager state updates to keep in sync
        PremiumManager.shared.$isPremium
            .receive(on: RunLoop.main)
            .sink { [weak self] isPrem in
                guard let self = self else { return }
                self.isPremiumUser = self.isPremiumProvider()
                self.objectWillChange.send()
            }
            .store(in: &cancellables)
            
        NotificationCenter.default.publisher(for: .dailyRewardQuotaDidChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    public var maxDailyFreeCount: Int {
        Self.maxFreeDailyTranslations
    }
    
    public var effectiveDailyFreeLimit: Int {
        maxDailyFreeCount + bonusVoiceTranslations
    }
    
    public var remainingFreeTranslations: Int {
        if isPremiumUser {
            return Int.max
        }
        checkAndResetDailyIfNeeded()
        let freeRemaining = max(0, maxDailyFreeCount - todayCompletedCount)
        return freeRemaining + bonusVoiceTranslations
    }
    
    public var isDailyLimitReached: Bool {
        if isPremiumUser {
            return false
        }
        checkAndResetDailyIfNeeded()
        return todayCompletedCount >= maxDailyFreeCount && bonusVoiceTranslations == 0
    }
    
    public var canTranslate: Bool {
        if isPremiumUser {
            return true
        }
        checkAndResetDailyIfNeeded()
        return todayCompletedCount < maxDailyFreeCount || bonusVoiceTranslations > 0
    }
    
    public var canClaimRewardedTranslations: Bool {
        if isPremiumUser {
            return false
        }
        checkAndResetDailyIfNeeded()
        guard DailyRewardQuotaManager.shared.canClaimDailyReward(on: dateProvider(), isPremium: isPremiumUser) else {
            return false
        }
        return todayRewardedGrantsCount < Self.maxDailyRewardedGrants
    }
    
    public var remainingRewardedGrants: Int {
        max(0, Self.maxDailyRewardedGrants - todayRewardedGrantsCount)
    }
    
    @discardableResult
    public func grantBonusVoiceTranslations(count: Int = 10, sessionID: String? = nil) -> Bool {
        checkAndResetDailyIfNeeded()
        guard !isPremiumUser else { return false }
        guard canClaimRewardedTranslations else { return false }
        
        return DailyRewardQuotaManager.shared.claimDailyReward(
            type: .voiceTranslation,
            sessionID: sessionID,
            on: dateProvider(),
            isPremium: isPremiumUser
        ) {
            self.bonusVoiceTranslations += count
            self.todayRewardedGrantsCount = 1
            self.saveState()
            return true
        }
    }
    
    @discardableResult
    public func grantRewardedTranslations() -> Bool {
        return grantBonusVoiceTranslations(count: Self.rewardedBonusTranslations)
    }
    
    public func checkAndResetDailyIfNeeded() {
        let currentDateString = getCurrentDateString()
        let savedDate = userDefaults.string(forKey: kDailyUsageDate)
        
        // Bonus voice quota persists across daily resets; load it
        let savedBonus = userDefaults.integer(forKey: kVoiceBonusQuota)
        if self.bonusVoiceTranslations != savedBonus {
            self.bonusVoiceTranslations = savedBonus
        }
        
        if savedDate != currentDateString {
            // New day: reset usage counter and tracked request IDs, but PRESERVE bonus translations
            if self.todayCompletedCount != 0 {
                self.todayCompletedCount = 0
            }
            if self.todayRewardedGrantsCount != 0 {
                self.todayRewardedGrantsCount = 0
            }
            if !self.recordedRequestIDs.isEmpty {
                self.recordedRequestIDs = []
            }
            userDefaults.set(currentDateString, forKey: kDailyUsageDate)
            userDefaults.set(0, forKey: kDailyUsageCount)
            userDefaults.set(0, forKey: kDailyRewardedGrantsCount)
            userDefaults.set([String](), forKey: kDailyRequestIDs)
        } else {
            // Same day: load persisted values
            let savedCount = userDefaults.integer(forKey: kDailyUsageCount)
            if self.todayCompletedCount != savedCount {
                self.todayCompletedCount = savedCount
            }
            let savedGrants = userDefaults.integer(forKey: kDailyRewardedGrantsCount)
            if self.todayRewardedGrantsCount != savedGrants {
                self.todayRewardedGrantsCount = savedGrants
            }
            let savedIDs = userDefaults.stringArray(forKey: kDailyRequestIDs) ?? []
            let idSet = Set(savedIDs)
            if self.recordedRequestIDs != idSet {
                self.recordedRequestIDs = idSet
            }
        }
    }
    
    @discardableResult
    public func recordSuccessfulTranslation(requestID: UUID) -> Bool {
        checkAndResetDailyIfNeeded()
        
        let idString = requestID.uuidString
        // Prevent double counting the same request ID
        if recordedRequestIDs.contains(idString) {
            return false
        }
        
        recordedRequestIDs.insert(idString)
        
        // Premium users do not consume free count, but we track request ID for idempotency
        if !isPremiumUser {
            if todayCompletedCount < maxDailyFreeCount {
                todayCompletedCount += 1
            } else if bonusVoiceTranslations > 0 {
                bonusVoiceTranslations -= 1
            } else {
                todayCompletedCount += 1
            }
        }
        saveState()
        return true
    }
    
    private func saveState() {
        let currentDateString = getCurrentDateString()
        userDefaults.set(currentDateString, forKey: kDailyUsageDate)
        userDefaults.set(todayCompletedCount, forKey: kDailyUsageCount)
        userDefaults.set(bonusVoiceTranslations, forKey: kVoiceBonusQuota)
        userDefaults.set(todayRewardedGrantsCount, forKey: kDailyRewardedGrantsCount)
        userDefaults.set(Array(recordedRequestIDs), forKey: kDailyRequestIDs)
    }
    
    private func getCurrentDateString() -> String {
        return DailyRewardQuotaManager.shared.getTaipeiDateString(from: dateProvider())
    }
    
    public func resetForTesting(count: Int, date: Date?) {
        resetForTesting(count: count, bonusTranslations: 0, rewardedGrants: 0, date: date)
    }
    
    public func resetForTesting(count: Int = 0, bonusTranslations: Int = 0, rewardedGrants: Int = 0, date: Date? = nil) {
        self.todayCompletedCount = count
        self.bonusVoiceTranslations = bonusTranslations
        self.todayRewardedGrantsCount = rewardedGrants
        self.recordedRequestIDs = []
        let d = date ?? dateProvider()
        let dateString = DailyRewardQuotaManager.shared.getTaipeiDateString(from: d)
        userDefaults.set(dateString, forKey: kDailyUsageDate)
        userDefaults.set(count, forKey: kDailyUsageCount)
        userDefaults.set(bonusTranslations, forKey: kVoiceBonusQuota)
        userDefaults.set(rewardedGrants, forKey: kDailyRewardedGrantsCount)
        userDefaults.set([String](), forKey: kDailyRequestIDs)
        DailyRewardQuotaManager.shared.resetForTesting(
            claimedType: rewardedGrants > 0 ? .voiceTranslation : nil,
            date: d
        )
    }
    
    public func resetForTesting(count: Int, rewardedGrants: Int, date: Date?) {
        resetForTesting(count: count, bonusTranslations: 0, rewardedGrants: rewardedGrants, date: date)
    }
}
