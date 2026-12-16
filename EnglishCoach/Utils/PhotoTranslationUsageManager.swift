import Foundation
import Combine

/// Data structure specifically tracking Photo Translation usage and rewarded bonuses
public struct PhotoTranslationUsage: Codable, Equatable {
    public var dateKey: String
    public var freeUsedCount: Int
    public var rewardedBonusCount: Int
    public var rewardedAdsCompletedCount: Int
    
    public init(
        dateKey: String = "",
        freeUsedCount: Int = 0,
        rewardedBonusCount: Int = 0,
        rewardedAdsCompletedCount: Int = 0
    ) {
        self.dateKey = dateKey
        self.freeUsedCount = freeUsedCount
        self.rewardedBonusCount = rewardedBonusCount
        self.rewardedAdsCompletedCount = rewardedAdsCompletedCount
    }
}

/// Protocol defining the Photo Translation Usage & Quota contracts
@MainActor
public protocol PhotoTranslationUsageManagerProtocol: AnyObject {
    var usage: PhotoTranslationUsage { get }
    var maxDailyFreeCount: Int { get }
    var freeUsedCount: Int { get }
    var rewardedBonusCount: Int { get }
    var rewardedAdsCompletedCount: Int { get }
    var todayCompletedCount: Int { get }
    var bonusQuota: Int { get }
    var freeRemainingCount: Int { get }
    var remainingFreeTranslations: Int { get }
    var totalRemainingQuota: Int { get }
    var isPremiumUser: Bool { get }
    var canTranslate: Bool { get }
    var isDailyLimitReached: Bool { get }
    var quotaDisplayString: String { get }
    
    func canClaimRewardedAd() -> Bool
    func recordSuccessfulTranslation(jobId: UUID) -> Bool
    func grantBonusTranslations(count: Int, sessionID: String?) -> Bool
    func checkAndResetDailyIfNeeded(on date: Date?)
    func resetForTesting(count: Int, bonusQuota: Int, rewardedGrants: Int, date: Date?)
}

/// Centralized manager for Photo Translation daily free quota (10 free daily)
/// and AdMob rewarded ad bonus integrations (+10 bonus per completed ad) in Asia/Taipei timezone.
@MainActor
public final class PhotoTranslationUsageManager: ObservableObject, PhotoTranslationUsageManagerProtocol {
    public static let shared = PhotoTranslationUsageManager()
    
    // Limits & Constants
    public static let maxFreeDailyTranslations: Int = 10
    public static let rewardedBonusTranslations: Int = 10
    public static let maxDailyRewardedGrants: Int = 1
    
    // Persistence Keys
    public let kDailyUsageDate = "photo_translation_usage_date"
    public let kDailyCompletedCount = "photo_translation_daily_completed_count"
    public let kDailyBonusQuota = "photo_translation_bonus_quota"
    public let kDailyRewardedGrantsCount = "photo_translation_daily_rewarded_grants"
    public let kRecordedJobIDs = "photo_translation_recorded_job_ids"
    public let kClaimedRewardSessionIDs = "photo_translation_claimed_session_ids"
    public let kPhotoTranslationUsageJson = "photo_translation_usage_json"
    
    // Published State
    @Published public private(set) var usage: PhotoTranslationUsage = PhotoTranslationUsage()
    @Published public private(set) var todayCompletedCount: Int = 0
    @Published public private(set) var bonusQuota: Int = 0
    @Published public private(set) var todayRewardedGrantsCount: Int = 0
    @Published public private(set) var todayDateString: String = ""
    
    public var freeUsedCount: Int { usage.freeUsedCount }
    public var rewardedBonusCount: Int { usage.rewardedBonusCount }
    public var rewardedAdsCompletedCount: Int { usage.rewardedAdsCompletedCount }
    
    public var isPremiumUser: Bool {
        isPremiumProvider()
    }
    
    private var userDefaults: UserDefaults
    public var dateProvider: () -> Date
    private let isPremiumProvider: @MainActor () -> Bool
    private var recordedJobIDs: Set<String> = []
    private var claimedRewardSessionIDs: Set<String> = []
    private var cancellables = Set<AnyCancellable>()
    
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
            
        // Listen to DailyRewardQuotaManager broadcasts if any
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
    
    public var maxDailyFreeCount: Int {
        Self.maxFreeDailyTranslations
    }
    
    public var freeRemainingCount: Int {
        if isPremiumUser { return Int.max }
        checkAndResetDailyIfNeeded()
        return max(0, maxDailyFreeCount - usage.freeUsedCount)
    }
    
    public var remainingFreeTranslations: Int {
        if isPremiumUser { return Int.max }
        checkAndResetDailyIfNeeded()
        return freeRemainingCount + usage.rewardedBonusCount
    }
    
    public var totalRemainingQuota: Int {
        remainingFreeTranslations
    }
    
    public var isDailyLimitReached: Bool {
        if isPremiumUser { return false }
        checkAndResetDailyIfNeeded()
        return usage.freeUsedCount >= maxDailyFreeCount && usage.rewardedBonusCount == 0
    }
    
    public var canTranslate: Bool {
        if isPremiumUser { return true }
        checkAndResetDailyIfNeeded()
        return usage.freeUsedCount < maxDailyFreeCount || usage.rewardedBonusCount > 0
    }
    
    /// Users can watch voluntary rewarded ads to earn extra 10 translations whenever they are on the free tier.
    public func canClaimRewardedAd() -> Bool {
        if isPremiumUser { return false }
        checkAndResetDailyIfNeeded()
        return true
    }
    
    public var canClaimRewardedTranslations: Bool {
        canClaimRewardedAd()
    }
    
    public var quotaDisplayString: String {
        if isPremiumUser {
            return "PRO 無限翻譯"
        }
        let remaining = freeRemainingCount
        if usage.rewardedBonusCount > 0 {
            return "今日免費翻譯：\(remaining) / \(maxDailyFreeCount)（廣告額度：+\(usage.rewardedBonusCount)）"
        } else {
            return "今日免費翻譯：\(remaining) / \(maxDailyFreeCount)"
        }
    }
    
    // MARK: - Quota Consumption
    
    /// Records a successful photo translation.
    /// Deducts quota ONLY if translation succeeds.
    /// Prevents duplicate deduction for the same translation job ID.
    @discardableResult
    public func recordSuccessfulTranslation(jobId: UUID) -> Bool {
        if isPremiumUser { return true }
        checkAndResetDailyIfNeeded()
        
        let idStr = jobId.uuidString
        if recordedJobIDs.contains(idStr) {
            return true // Already recorded for this job
        }
        
        guard canTranslate else { return false }
        
        if usage.freeUsedCount < maxDailyFreeCount {
            usage.freeUsedCount += 1
        } else if usage.rewardedBonusCount > 0 {
            usage.rewardedBonusCount -= 1
        } else {
            return false
        }
        
        recordedJobIDs.insert(idStr)
        syncPublishedFromUsage()
        saveState()
        return true
    }
    
    // MARK: - Rewarded Ad Grant
    
    /// Grants +10 bonus translations upon successful rewarded ad completion.
    /// Supports voluntary repeat viewing, and rejects duplicate session IDs.
    @discardableResult
    public func grantBonusTranslations(count: Int = 10, sessionID: String? = nil) -> Bool {
        checkAndResetDailyIfNeeded()
        guard !isPremiumUser else { return false }
        
        // Anti-duplicate session ID verification
        if let session = sessionID {
            guard !claimedRewardSessionIDs.contains(session) else {
                print("[PhotoTranslation] Duplicate rewarded ad session rejected: \(session)")
                return false
            }
            claimedRewardSessionIDs.insert(session)
        }
        
        usage.rewardedBonusCount += count
        usage.rewardedAdsCompletedCount += 1
        
        syncPublishedFromUsage()
        saveState()
        return true
    }
    
    // MARK: - Daily Rollover (Asia/Taipei)
    
    public func checkAndResetDailyIfNeeded(on date: Date? = nil) {
        let currentDateString = getTaipeiDateString(from: date)
        let savedDate = usage.dateKey.isEmpty ? userDefaults.string(forKey: kDailyUsageDate) : usage.dateKey
        
        if savedDate != currentDateString {
            // New day in Asia/Taipei timezone:
            // Reset free used count and daily ads count, clear recorded job IDs,
            // but PRESERVE rewarded bonus count!
            let preservedBonus = usage.rewardedBonusCount
            self.usage = PhotoTranslationUsage(
                dateKey: currentDateString,
                freeUsedCount: 0,
                rewardedBonusCount: preservedBonus,
                rewardedAdsCompletedCount: 0
            )
            self.recordedJobIDs = []
            self.todayDateString = currentDateString
            
            syncPublishedFromUsage()
            saveState()
        }
    }
    
    // MARK: - Persistence
    
    private func syncPublishedFromUsage() {
        self.todayCompletedCount = usage.freeUsedCount
        self.bonusQuota = usage.rewardedBonusCount
        self.todayRewardedGrantsCount = usage.rewardedAdsCompletedCount
        self.todayDateString = usage.dateKey
    }
    
    private func saveState() {
        userDefaults.set(usage.dateKey, forKey: kDailyUsageDate)
        userDefaults.set(usage.freeUsedCount, forKey: kDailyCompletedCount)
        userDefaults.set(usage.rewardedBonusCount, forKey: kDailyBonusQuota)
        userDefaults.set(usage.rewardedAdsCompletedCount, forKey: kDailyRewardedGrantsCount)
        userDefaults.set(Array(recordedJobIDs), forKey: kRecordedJobIDs)
        userDefaults.set(Array(claimedRewardSessionIDs), forKey: kClaimedRewardSessionIDs)
        
        if let encoded = try? JSONEncoder().encode(usage) {
            userDefaults.set(encoded, forKey: kPhotoTranslationUsageJson)
        }
        
        objectWillChange.send()
    }
    
    private func loadInitialState() {
        let currentDateStr = getTaipeiDateString()
        self.todayDateString = currentDateStr
        
        if let data = userDefaults.data(forKey: kPhotoTranslationUsageJson),
           let decoded = try? JSONDecoder().decode(PhotoTranslationUsage.self, from: data) {
            self.usage = decoded
        } else {
            let savedDate = userDefaults.string(forKey: kDailyUsageDate) ?? currentDateStr
            let savedCompleted = userDefaults.integer(forKey: kDailyCompletedCount)
            let savedBonus = userDefaults.integer(forKey: kDailyBonusQuota)
            let savedGrants = userDefaults.integer(forKey: kDailyRewardedGrantsCount)
            self.usage = PhotoTranslationUsage(
                dateKey: savedDate,
                freeUsedCount: savedCompleted,
                rewardedBonusCount: savedBonus,
                rewardedAdsCompletedCount: savedGrants
            )
        }
        
        let savedJobs = userDefaults.stringArray(forKey: kRecordedJobIDs) ?? []
        self.recordedJobIDs = Set(savedJobs)
        
        let savedSessions = userDefaults.stringArray(forKey: kClaimedRewardSessionIDs) ?? []
        self.claimedRewardSessionIDs = Set(savedSessions)
        
        syncPublishedFromUsage()
    }
    
    // MARK: - Testing Support
    
    public func resetForTesting(
        count: Int = 0,
        bonusQuota: Int = 0,
        rewardedGrants: Int = 0,
        date: Date? = nil
    ) {
        let dateStr = getTaipeiDateString(from: date)
        self.usage = PhotoTranslationUsage(
            dateKey: dateStr,
            freeUsedCount: count,
            rewardedBonusCount: bonusQuota,
            rewardedAdsCompletedCount: rewardedGrants
        )
        self.recordedJobIDs = []
        self.claimedRewardSessionIDs = []
        
        syncPublishedFromUsage()
        saveState()
    }
}
