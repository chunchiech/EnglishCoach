import Foundation
import Combine

/// Dedicated manager for tracking continuous learning days (Study Streak) in Asia/Taipei timezone.
/// Adheres strictly to Phase 9 specifications:
/// - Valid learning activities increment streak (quizzes, reading, listening, speech).
/// - Multiple activities on the same day count as 1 day only.
/// - Consecutive days increment streak (+1).
/// - Skipping a day resets streak to 1 on the next valid study day.
/// - Persisted across app restarts.
/// - Independent of SM-2 algorithm.
@MainActor
public final class StudyStreakManager: ObservableObject {
    public static let shared = StudyStreakManager()
    
    // Persistence Keys
    public static let kCurrentStreak = "study_streak_current_count"
    public static let kLastStudyDate = "study_streak_last_study_date"
    public static let kStudyDatesHistory = "study_streak_recorded_dates_history"
    
    public static let taipeiTimeZone = TimeZone(identifier: "Asia/Taipei") ?? TimeZone(secondsFromGMT: 8 * 3600)!
    
    @Published public private(set) var currentStreak: Int = 0
    @Published public private(set) var lastStudyDateString: String = ""
    @Published public private(set) var recordedDates: Set<String> = []
    
    private let userDefaults: UserDefaults
    public var dateProvider: () -> Date
    
    public init(
        userDefaults: UserDefaults = .standard,
        dateProvider: (() -> Date)? = nil
    ) {
        self.userDefaults = userDefaults
        self.dateProvider = dateProvider ?? { Date() }
        loadPersistedState()
        refreshStreak()
    }
    
    // MARK: - Date Formatting (Asia/Taipei)
    
    public func getTaipeiDateString(from date: Date? = nil) -> String {
        let target = date ?? dateProvider()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = Self.taipeiTimeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: target)
    }
    
    public func getTaipeiCalendar() -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Self.taipeiTimeZone
        return cal
    }
    
    // MARK: - Record Study Activity
    
    /// Records a valid study activity for today.
    /// Returns the updated current streak count.
    @discardableResult
    public func recordStudyActivity(on date: Date? = nil) -> Int {
        let currentDate = date ?? dateProvider()
        let todayStr = getTaipeiDateString(from: currentDate)
        let calendar = getTaipeiCalendar()
        
        // Same day completion: already recorded, do not duplicate increment
        if lastStudyDateString == todayStr {
            if currentStreak == 0 {
                currentStreak = 1
                saveState()
            }
            return currentStreak
        }
        
        // Calculate day difference from last recorded study date
        if let lastDate = parseDate(from: lastStudyDateString) {
            let startOfLast = calendar.startOfDay(for: lastDate)
            let startOfToday = calendar.startOfDay(for: currentDate)
            let components = calendar.dateComponents([.day], from: startOfLast, to: startOfToday)
            let daysDifference = components.day ?? 0
            
            if daysDifference == 1 {
                // Consecutive day! Increment streak
                currentStreak += 1
            } else if daysDifference > 1 {
                // Streak broken! Reset to 1 for today
                currentStreak = 1
            } else if daysDifference == 0 {
                // Same day guard
                if currentStreak == 0 { currentStreak = 1 }
            }
        } else {
            // First ever study activity
            currentStreak = 1
        }
        
        lastStudyDateString = todayStr
        recordedDates.insert(todayStr)
        saveState()
        return currentStreak
    }
    
    /// Evaluates if the current streak is still alive or lapsed.
    public func refreshStreak(on date: Date? = nil) {
        let currentDate = date ?? dateProvider()
        let todayStr = getTaipeiDateString(from: currentDate)
        let calendar = getTaipeiCalendar()
        
        guard let lastDate = parseDate(from: lastStudyDateString) else {
            return
        }
        
        let startOfLast = calendar.startOfDay(for: lastDate)
        let startOfToday = calendar.startOfDay(for: currentDate)
        let components = calendar.dateComponents([.day], from: startOfLast, to: startOfToday)
        let daysDiff = components.day ?? 0
        
        if daysDiff > 1 {
            // Missed more than yesterday: streak has broken, but keeps memory until next study
            // However, current active streak displayed for today is 0 until user studies today
            currentStreak = 0
            saveState()
        }
    }
    
    // MARK: - Safe Historical Evaluation
    
    /// Evaluates historical activity dates to backfill streak if valid
    public func evaluateHistoricalStreak(dates: [String]) {
        guard !dates.isEmpty else { return }
        let sorted = dates.sorted()
        for d in sorted {
            if let dateObj = parseDate(from: d) {
                recordStudyActivity(on: dateObj)
            }
        }
    }
    
    // MARK: - Testing Support
    
    public func resetForTesting(streak: Int = 0, lastDate: String = "", dates: Set<String> = []) {
        self.currentStreak = streak
        self.lastStudyDateString = lastDate
        self.recordedDates = dates
        saveState()
    }
    
    // MARK: - Persistence
    
    private func saveState() {
        userDefaults.set(currentStreak, forKey: Self.kCurrentStreak)
        userDefaults.set(lastStudyDateString, forKey: Self.kLastStudyDate)
        userDefaults.set(Array(recordedDates), forKey: Self.kStudyDatesHistory)
        objectWillChange.send()
    }
    
    private func loadPersistedState() {
        self.currentStreak = userDefaults.integer(forKey: Self.kCurrentStreak)
        self.lastStudyDateString = userDefaults.string(forKey: Self.kLastStudyDate) ?? ""
        if let history = userDefaults.stringArray(forKey: Self.kStudyDatesHistory) {
            self.recordedDates = Set(history)
        }
    }
    
    private func parseDate(from string: String) -> Date? {
        guard !string.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = Self.taipeiTimeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.date(from: string)
    }
}
