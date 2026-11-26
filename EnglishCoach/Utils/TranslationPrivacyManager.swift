import Foundation
import Combine

/// Manages user consent for Speech Recognition and Apple Translation features,
/// ensuring compliance with App Store Review Guidelines 5.1.1(i) and 5.1.2(i).
@MainActor
public final class TranslationPrivacyManager: ObservableObject {
    public static let shared = TranslationPrivacyManager()
    
    // UserDefaults Keys
    public static let kSpeechTranslationConsentKey = "hasGrantedSpeechTranslationConsent"
    public static let kSpeechTranslationConsentDateKey = "speechTranslationConsentDate"
    
    private let userDefaults: UserDefaults
    
    @Published public private(set) var isConsentGranted: Bool
    @Published public private(set) var consentDate: Date?
    
    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.isConsentGranted = userDefaults.bool(forKey: Self.kSpeechTranslationConsentKey)
        if let timestamp = userDefaults.object(forKey: Self.kSpeechTranslationConsentDateKey) as? Date {
            self.consentDate = timestamp
        } else if let timeInterval = userDefaults.object(forKey: Self.kSpeechTranslationConsentDateKey) as? TimeInterval {
            self.consentDate = Date(timeIntervalSince1970: timeInterval)
        } else {
            self.consentDate = nil
        }
    }
    
    /// Grants affirmative user consent for speech recognition and translation data processing.
    public func grantConsent() {
        let now = Date()
        isConsentGranted = true
        consentDate = now
        userDefaults.set(true, forKey: Self.kSpeechTranslationConsentKey)
        userDefaults.set(now.timeIntervalSince1970, forKey: Self.kSpeechTranslationConsentDateKey)
    }
    
    /// Declines consent; speech and translation data processing remains strictly disabled.
    public func declineConsent() {
        isConsentGranted = false
        userDefaults.set(false, forKey: Self.kSpeechTranslationConsentKey)
    }
    
    /// Revokes previously granted consent; immediately disables recording and translation features.
    public func revokeConsent() {
        isConsentGranted = false
        consentDate = nil
        userDefaults.set(false, forKey: Self.kSpeechTranslationConsentKey)
        userDefaults.removeObject(forKey: Self.kSpeechTranslationConsentDateKey)
    }
    
    /// Human-readable date string of when consent was granted, for display in Settings.
    public var formattedConsentDateString: String {
        guard let date = consentDate else { return "尚未同意" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        return formatter.string(from: date)
    }
    
    /// Testing reset method to isolate test cases.
    public func resetForTesting() {
        isConsentGranted = false
        consentDate = nil
        userDefaults.removeObject(forKey: Self.kSpeechTranslationConsentKey)
        userDefaults.removeObject(forKey: Self.kSpeechTranslationConsentDateKey)
    }
}
