import Foundation
import Combine

/// Supported Rewarded Ad reward types across EnglishCoach.
public enum DailyRewardType: String, Codable, CaseIterable {
    case combo = "combo"                         // 5 Words + 5 Quiz questions
    case voiceTranslation = "voice_translation" // 10 Voice Translation sentences
    case toeicListening = "toeic_listening"     // 1 TOEIC Listening material
    case toeicReading = "toeic_reading"         // 1 TOEIC Reading question
    case photoTranslation = "photo_translation" // 10 Photo Translations
}

/// Thread-safe, unified manager governing the single daily rewarded ad grant
/// shared across all features in EnglishCoach (Asia/Taipei timezone).
public final class DailyRewardQuotaManager: ObservableObject {
    public static let shared = DailyRewardQuotaManager()
    
    // MARK: - Persistence Keys
    public static let kSharedDailyRewardDate = "daily_reward_quota_date"
    public static let kSharedDailyRewardType = "daily_reward_quota_claimed_type"
    public static let kClaimedRewardSessionIDs = "daily_reward_claimed_session_ids"
    
    // MARK: - Configuration & TimeZone
    public static let taipeiTimeZone = TimeZone(identifier: "Asia/Taipei") ?? TimeZone(secondsFromGMT: 8 * 3600)!
    
    public var dateProvider: () -> Date
    private var userDefaults: UserDefaults
    private let lock = NSLock()
    
    // MARK: - Published State (MainActor compatible)
    @Published public private(set) var hasClaimedRewardToday: Bool = false
    @Published public private(set) var todayClaimedRewardType: DailyRewardType? = nil
    @Published public private(set) var todayDateString: String = ""
    
    private var claimedRewardSessionIDs: Set<String> = []
    
    public init(
        userDefaults: UserDefaults = .standard,
        dateProvider: (() -> Date)? = nil
    ) {
        self.userDefaults = userDefaults
        self.dateProvider = dateProvider ?? { Date() }
        loadPersistedState()
    }
    
    // MARK: - Date Formatting (Asia/Taipei)
    
    public func getTaipeiDateString(from date: Date? = nil) -> String {
        let targetDate = date ?? dateProvider()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = Self.taipeiTimeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: targetDate)
    }
    
    // MARK: - State Inspection
    
    /// Checks whether the user can claim ANY rewarded ad today.
    /// Returns false if user is Premium, or if the shared daily quota has already been consumed.
    public func canClaimDailyReward(on date: Date? = nil, isPremium: Bool) -> Bool {
        if isPremium { return false }
        lock.lock()
        defer { lock.unlock() }
        
        let targetDateStr = getTaipeiDateString(from: date)
        let savedDate = userDefaults.string(forKey: Self.kSharedDailyRewardDate)
        let savedType = userDefaults.string(forKey: Self.kSharedDailyRewardType)
        
        if savedDate == targetDateStr && savedType != nil {
            return false // Already claimed a rewarded ad today
        }
        return true
    }
    
    /// Returns the reward type claimed today (if any) under Asia/Taipei timezone.
    public func claimedRewardTypeToday(on date: Date? = nil) -> DailyRewardType? {
        lock.lock()
        defer { lock.unlock() }
        
        let targetDateStr = getTaipeiDateString(from: date)
        let savedDate = userDefaults.string(forKey: Self.kSharedDailyRewardDate)
        guard savedDate == targetDateStr, let typeRaw = userDefaults.string(forKey: Self.kSharedDailyRewardType) else {
            return nil
        }
        return DailyRewardType(rawValue: typeRaw)
    }
    
    public func isSessionClaimed(_ sessionID: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return claimedRewardSessionIDs.contains(sessionID)
    }
    
    // MARK: - Atomic Claim & Grant
    
    /// Atomically validates eligibility, prevents duplicate session IDs, ensures
    /// shared daily limit is not exceeded, executes the feature grant action,
    /// and commits persistence upon success.
    @discardableResult
    public func claimDailyReward(
        type: DailyRewardType,
        sessionID: String? = nil,
        on date: Date? = nil,
        isPremium: Bool,
        grantAction: () -> Bool
    ) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        
        // 1. Pro users do not use rewarded ads
        guard !isPremium else {
            return false
        }
        
        // 2. Anti-duplicate session tracking
        if let session = sessionID {
            guard !claimedRewardSessionIDs.contains(session) else {
                print("DailyRewardQuotaManager: Duplicate session callback rejected: \(session)")
                return false
            }
        }
        
        // 3. Shared Daily Limit Verification (Asia/Taipei)
        let targetDateStr = getTaipeiDateString(from: date)
        let savedDate = userDefaults.string(forKey: Self.kSharedDailyRewardDate)
        let savedType = userDefaults.string(forKey: Self.kSharedDailyRewardType)
        
        if savedDate == targetDateStr && savedType != nil {
            print("DailyRewardQuotaManager: Quota already consumed today (\(savedType ?? "")) on \(targetDateStr)")
            return false
        }
        
        // 4. Execute Feature Grant Action
        let grantSuccess = grantAction()
        guard grantSuccess else {
            print("DailyRewardQuotaManager: Grant action failed. Daily quota preserved.")
            return false
        }
        
        // 5. Commit and Persist Atomically
        userDefaults.set(targetDateStr, forKey: Self.kSharedDailyRewardDate)
        userDefaults.set(type.rawValue, forKey: Self.kSharedDailyRewardType)
        
        if let session = sessionID {
            claimedRewardSessionIDs.insert(session)
            userDefaults.set(Array(claimedRewardSessionIDs), forKey: Self.kClaimedRewardSessionIDs)
        }
        
        // 6. Update Published State
        let claimedType = type
        let dateStr = targetDateStr
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.todayDateString = dateStr
            self.todayClaimedRewardType = claimedType
            self.hasClaimedRewardToday = true
            NotificationCenter.default.post(name: .dailyRewardQuotaDidChange, object: nil)
        }
        
        return true
    }
    
    // MARK: - Rollover & Synchronization
    
    public func checkAndSynchronizeState(on date: Date? = nil) {
        lock.lock()
        defer { lock.unlock() }
        
        let targetDateStr = getTaipeiDateString(from: date)
        let savedDate = userDefaults.string(forKey: Self.kSharedDailyRewardDate)
        let savedTypeRaw = userDefaults.string(forKey: Self.kSharedDailyRewardType)
        
        let isToday = (savedDate == targetDateStr)
        let resolvedType = isToday ? savedTypeRaw.flatMap(DailyRewardType.init(rawValue:)) : nil
        let hasClaimed = (resolvedType != nil)
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.todayDateString = targetDateStr
            self.todayClaimedRewardType = resolvedType
            self.hasClaimedRewardToday = hasClaimed
        }
    }
    
    private func loadPersistedState() {
        let savedSessions = userDefaults.stringArray(forKey: Self.kClaimedRewardSessionIDs) ?? []
        self.claimedRewardSessionIDs = Set(savedSessions)
        
        let targetDateStr = getTaipeiDateString()
        let savedDate = userDefaults.string(forKey: Self.kSharedDailyRewardDate)
        let savedTypeRaw = userDefaults.string(forKey: Self.kSharedDailyRewardType)
        
        let isToday = (savedDate == targetDateStr)
        self.todayDateString = targetDateStr
        self.todayClaimedRewardType = isToday ? savedTypeRaw.flatMap(DailyRewardType.init(rawValue:)) : nil
        self.hasClaimedRewardToday = (self.todayClaimedRewardType != nil)
    }
    
    // MARK: - Testing Support
    
    public func setUserDefaultsForTesting(_ defaults: UserDefaults) {
        lock.lock()
        defer { lock.unlock() }
        self.userDefaults = defaults
        loadPersistedState()
    }
    
    public func resetForTesting(
        claimedType: DailyRewardType? = nil,
        date: Date? = nil,
        resetSessions: Bool = true
    ) {
        lock.lock()
        defer { lock.unlock() }
        
        let targetDateStr = getTaipeiDateString(from: date)
        if let type = claimedType {
            userDefaults.set(targetDateStr, forKey: Self.kSharedDailyRewardDate)
            userDefaults.set(type.rawValue, forKey: Self.kSharedDailyRewardType)
        } else {
            userDefaults.removeObject(forKey: Self.kSharedDailyRewardDate)
            userDefaults.removeObject(forKey: Self.kSharedDailyRewardType)
        }
        
        if resetSessions {
            claimedRewardSessionIDs.removeAll()
            userDefaults.removeObject(forKey: Self.kClaimedRewardSessionIDs)
        }
        
        self.todayDateString = targetDateStr
        self.todayClaimedRewardType = claimedType
        self.hasClaimedRewardToday = (claimedType != nil)
        
        NotificationCenter.default.post(name: .dailyRewardQuotaDidChange, object: nil)
    }
}

public extension Notification.Name {
    static let dailyRewardQuotaDidChange = Notification.Name("EnglishCoach.dailyRewardQuotaDidChange")
}
