import Foundation
import Combine

/// Protocol defining the TOEIC Listening Usage & Quota contracts
@MainActor
public protocol TOEICListeningUsageManagerProtocol: AnyObject {
    var maxDailyFreeMaterials: Int { get }
    var todayUsedCount: Int { get }
    var bonusQuota: Int { get }
    var remainingFreeCount: Int { get }
    var totalRemainingQuota: Int { get }
    var isPremiumUser: Bool { get }
    var unlockedMaterialIDs: Set<String> { get }
    
    func canAccess(materialId: String) -> Bool
    func isMaterialUnlocked(_ materialId: String) -> Bool
    func unlockMaterial(materialId: String) -> Bool
    func grantBonusListeningMaterial(sessionID: String?) -> Bool
    func canClaimRewardedAd() -> Bool
    func checkAndResetDailyIfNeeded(on date: Date?)
    func resetForTesting(usedCount: Int, bonusQuota: Int, unlockedMaterials: Set<String>, date: Date?)
}

/// Centralized manager for TOEIC Listening daily free quota, material unlocks,
/// and AdMob rewarded ad bonus integrations (Asia/Taipei timezone).
@MainActor
public final class TOEICListeningUsageManager: ObservableObject, TOEICListeningUsageManagerProtocol {
    public static let shared = TOEICListeningUsageManager()
    
    // Limits
    public static let maxFreeDailyMaterials: Int = 1
    public static let rewardedBonusMaterials: Int = 1
    public static let maxDailyRewardedGrants: Int = Int.max
    
    // Persistence Keys
    public let kDailyUsageDate = "toeic_listening_usage_date"
    public let kDailyUsedCount = "toeic_listening_daily_used_count"
    public let kDailyBonusQuota = "toeic_listening_bonus_quota"
    public let kUnlockedMaterialIDs = "toeic_listening_unlocked_materials"
    public let kDailyRewardedGrantsCount = "toeic_listening_daily_rewarded_grants"
    public let kClaimedRewardSessionIDs = "toeic_listening_claimed_session_ids"
    
    // Published State
    @Published public private(set) var todayUsedCount: Int = 0
    @Published public private(set) var bonusQuota: Int = 0
    @Published public private(set) var todayRewardedGrantsCount: Int = 0
    @Published public private(set) var unlockedMaterialIDs: Set<String> = []
    @Published public private(set) var todayDateString: String = ""
    public var isPremiumUser: Bool {
        isPremiumProvider()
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
    
    // MARK: - Quota Properties
    
    public var maxDailyFreeMaterials: Int {
        Self.maxFreeDailyMaterials
    }
    
    public var remainingFreeCount: Int {
        if isPremiumUser { return Int.max }
        checkAndResetDailyIfNeeded()
        return max(0, maxDailyFreeMaterials - todayUsedCount)
    }
    
    public var totalRemainingQuota: Int {
        if isPremiumUser { return Int.max }
        return remainingFreeCount + bonusQuota
    }
    
    // MARK: - Access & Unlock Inspection
    
    /// Checks whether a specific material is already unlocked.
    /// Premium users unlock all materials. Free users unlock if it's in their unlocked set.
    public func isMaterialUnlocked(_ materialId: String) -> Bool {
        if isPremiumUser { return true }
        return unlockedMaterialIDs.contains(materialId)
    }
    
    /// Checks whether the user can open/access a material.
    /// Returns true if already unlocked, user is Premium, or has remaining quota.
    public func canAccess(materialId: String) -> Bool {
        if isPremiumUser { return true }
        if isMaterialUnlocked(materialId) { return true }
        checkAndResetDailyIfNeeded()
        return totalRemainingQuota > 0
    }
    
    /// Checks whether the user is eligible to claim a rewarded ad for TOEIC Listening today.
    /// In Phase 9, free users can voluntarily watch rewarded ads multiple times (+1 material each time).
    public func canClaimRewardedAd() -> Bool {
        if isPremiumUser { return false }
        checkAndResetDailyIfNeeded()
        return true
    }
    
    // MARK: - Quota Consumption & Unlock
    
    /// Unlocks a material and consumes quota only if it has not yet been unlocked.
    /// Re-opening or replaying an already-unlocked material NEVER deducts quota.
    @discardableResult
    public func unlockMaterial(materialId: String) -> Bool {
        if isPremiumUser {
            if !unlockedMaterialIDs.contains(materialId) {
                unlockedMaterialIDs.insert(materialId)
                saveState()
            }
            return true
        }
        
        checkAndResetDailyIfNeeded()
        
        // Already unlocked: free access without deduction
        if unlockedMaterialIDs.contains(materialId) {
            return true
        }
        
        // Check quota availability
        guard totalRemainingQuota > 0 else {
            return false
        }
        
        // Deduct from daily free first, then bonus quota
        if remainingFreeCount > 0 {
            todayUsedCount += 1
        } else if bonusQuota > 0 {
            bonusQuota -= 1
        } else {
            return false
        }
        
        unlockedMaterialIDs.insert(materialId)
        saveState()
        return true
    }
    
    // MARK: - Rewarded Ad Grant
    
    /// Unlocks +1 bonus material quota via rewarded ad with session anti-replay protection.
    @discardableResult
    public func grantBonusListeningMaterial(sessionID: String? = nil) -> Bool {
        checkAndResetDailyIfNeeded()
        guard !isPremiumUser else { return false }
        guard canClaimRewardedAd() else { return false }
        
        if let session = sessionID {
            if claimedRewardSessionIDs.contains(session) {
                return false // Duplicate session rejected
            }
            claimedRewardSessionIDs.insert(session)
        }
        
        self.bonusQuota += Self.rewardedBonusMaterials
        self.todayRewardedGrantsCount += 1
        self.saveState()
        return true
    }
    
    // MARK: - Daily Rollover (Asia/Taipei)
    
    public func checkAndResetDailyIfNeeded(on date: Date? = nil) {
        let currentDateString = getTaipeiDateString(from: date)
        let savedDate = userDefaults.string(forKey: kDailyUsageDate)
        
        if savedDate != currentDateString {
            // New day in Asia/Taipei: reset daily used and daily grants
            self.todayUsedCount = 0
            self.todayRewardedGrantsCount = 0
            self.todayDateString = currentDateString
            
            userDefaults.set(currentDateString, forKey: kDailyUsageDate)
            userDefaults.set(0, forKey: kDailyUsedCount)
            userDefaults.set(0, forKey: kDailyRewardedGrantsCount)
            // Bonus quota and already unlocked material IDs are safely preserved!
        }
    }
    
    // MARK: - Persistence
    
    private func loadInitialState() {
        let dateStr = getTaipeiDateString()
        self.todayDateString = dateStr
        
        let savedDate = userDefaults.string(forKey: kDailyUsageDate)
        if savedDate == dateStr {
            self.todayUsedCount = userDefaults.integer(forKey: kDailyUsedCount)
            self.todayRewardedGrantsCount = userDefaults.integer(forKey: kDailyRewardedGrantsCount)
        } else {
            self.todayUsedCount = 0
            self.todayRewardedGrantsCount = 0
            userDefaults.set(dateStr, forKey: kDailyUsageDate)
            userDefaults.set(0, forKey: kDailyUsedCount)
            userDefaults.set(0, forKey: kDailyRewardedGrantsCount)
        }
        
        self.bonusQuota = userDefaults.integer(forKey: kDailyBonusQuota)
        let savedIDs = userDefaults.stringArray(forKey: kUnlockedMaterialIDs) ?? []
        self.unlockedMaterialIDs = Set(savedIDs)
        
        let savedSessions = userDefaults.stringArray(forKey: kClaimedRewardSessionIDs) ?? []
        self.claimedRewardSessionIDs = Set(savedSessions)
    }
    
    private func saveState() {
        userDefaults.set(todayDateString, forKey: kDailyUsageDate)
        userDefaults.set(todayUsedCount, forKey: kDailyUsedCount)
        userDefaults.set(bonusQuota, forKey: kDailyBonusQuota)
        userDefaults.set(todayRewardedGrantsCount, forKey: kDailyRewardedGrantsCount)
        userDefaults.set(Array(unlockedMaterialIDs), forKey: kUnlockedMaterialIDs)
        userDefaults.set(Array(claimedRewardSessionIDs), forKey: kClaimedRewardSessionIDs)
        objectWillChange.send()
    }
    
    // MARK: - Testing Support
    
    public func setUserDefaultsForTesting(_ defaults: UserDefaults) {
        self.userDefaults = defaults
        loadInitialState()
    }
    
    public func resetForTesting(
        usedCount: Int = 0,
        bonusQuota: Int = 0,
        unlockedMaterials: Set<String> = [],
        date: Date? = nil
    ) {
        let dateStr = getTaipeiDateString(from: date)
        self.todayDateString = dateStr
        self.todayUsedCount = usedCount
        self.bonusQuota = bonusQuota
        self.todayRewardedGrantsCount = (bonusQuota > 0 ? 1 : 0)
        self.unlockedMaterialIDs = unlockedMaterials
        self.claimedRewardSessionIDs = []
        
        userDefaults.set(dateStr, forKey: kDailyUsageDate)
        userDefaults.set(usedCount, forKey: kDailyUsedCount)
        userDefaults.set(bonusQuota, forKey: kDailyBonusQuota)
        userDefaults.set(todayRewardedGrantsCount, forKey: kDailyRewardedGrantsCount)
        userDefaults.set(Array(unlockedMaterials), forKey: kUnlockedMaterialIDs)
        userDefaults.removeObject(forKey: kClaimedRewardSessionIDs)
        objectWillChange.send()
    }
}
