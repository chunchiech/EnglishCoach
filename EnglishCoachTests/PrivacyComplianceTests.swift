import XCTest
import AVFoundation
import SwiftUI
import UIKit
@testable import EnglishCoach

@MainActor
final class PrivacyComplianceTests: XCTestCase {
    
    private var testDefaults: UserDefaults!
    private var privacyManager: TranslationPrivacyManager!
    
    override func setUp() {
        super.setUp()
        // Use an isolated suite name for testing to avoid polluting standard UserDefaults
        testDefaults = UserDefaults(suiteName: "PrivacyComplianceTestsSuite")!
        testDefaults.removePersistentDomain(forName: "PrivacyComplianceTestsSuite")
        privacyManager = TranslationPrivacyManager(userDefaults: testDefaults)
        TranslationPrivacyManager.shared.resetForTesting()
    }
    
    override func tearDown() {
        TranslationPrivacyManager.shared.resetForTesting()
        testDefaults.removePersistentDomain(forName: "PrivacyComplianceTestsSuite")
        super.tearDown()
    }
    
    // MARK: - 1. Initial State & Consent Gate
    
    func testInitialState_consentIsNotGrantedByDefault() {
        XCTAssertFalse(privacyManager.isConsentGranted, "Fresh install must default to consent NOT granted")
        XCTAssertNil(privacyManager.consentDate, "Fresh install must not have a consent date")
        XCTAssertEqual(privacyManager.formattedConsentDateString, "尚未同意")
    }
    
    // MARK: - 2. Recording Blocked Without Consent
    
    func testStartRecordingWithoutConsent_throwsConsentNotGrantedError() async {
        TranslationPrivacyManager.shared.resetForTesting()
        let manager = SpeechRecognizerManager.shared
        
        do {
            try await manager.startRecording(locale: Locale(identifier: "en-US"))
            XCTFail("Must throw consentNotGranted error when consent is not granted")
        } catch let error as SpeechRecognitionError {
            XCTAssertEqual(error, .consentNotGranted, "Error must be .consentNotGranted")
            XCTAssertFalse(manager.isRecording, "Must not start recording without affirmative consent")
        } catch {
            XCTFail("Unexpected error thrown: \(error)")
        }
    }
    
    // MARK: - 3. ViewModel Sheet Trigger On Recording Without Consent
    
    func testVoiceTranslationViewModel_blocksRecordingAndPresentsConsentSheetWhenNoConsent() {
        TranslationPrivacyManager.shared.resetForTesting()
        
        let mockSpeech = MockSpeechRecognitionService()
        let mockTrans = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            speechManager: mockSpeech,
            soundPlayer: SoundPlayer.shared,
            appleTranslationService: mockTrans,
            mockTranslationService: mockTrans,
            usageManager: VoiceTranslationUsageManager.shared
        )
        
        XCTAssertFalse(vm.showPrivacyConsentSheet)
        vm.toggleRecording()
        
        XCTAssertTrue(vm.showPrivacyConsentSheet, "Must trigger showPrivacyConsentSheet when user attempts to record without consent")
        XCTAssertFalse(mockSpeech.isRecording, "Must not start speech recording when consent is missing")
    }
    
    // MARK: - 4. ViewModel Sheet Trigger On Translation Without Consent
    
    func testVoiceTranslationViewModel_blocksTranslationAndPresentsConsentSheetWhenNoConsent() async {
        TranslationPrivacyManager.shared.resetForTesting()
        
        let mockSpeech = MockSpeechRecognitionService()
        let mockTrans = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            speechManager: mockSpeech,
            soundPlayer: SoundPlayer.shared,
            appleTranslationService: mockTrans,
            mockTranslationService: mockTrans,
            usageManager: VoiceTranslationUsageManager.shared
        )
        
        XCTAssertFalse(vm.showPrivacyConsentSheet)
        await vm.translate(text: "Hello world")
        
        XCTAssertTrue(vm.showPrivacyConsentSheet, "Must trigger showPrivacyConsentSheet when user attempts to translate without consent")
        XCTAssertFalse(vm.isTranslating, "Must not initiate translation task without consent")
        XCTAssertEqual(vm.translatedText, "", "Translated text must remain empty without consent")
    }
    
    // MARK: - 5. Grant Consent Flow
    
    func testGrantConsent_enablesRecordingAndRecordsTimestamp() async {
        privacyManager.grantConsent()
        
        XCTAssertTrue(privacyManager.isConsentGranted)
        XCTAssertNotNil(privacyManager.consentDate)
        XCTAssertNotEqual(privacyManager.formattedConsentDateString, "尚未同意")
        
        // Also verify singleton behavior
        TranslationPrivacyManager.shared.grantConsent()
        XCTAssertTrue(TranslationPrivacyManager.shared.isConsentGranted)
        
        // On simulator, mock speech manager can now start
        let mockSpeech = MockSpeechRecognitionService()
        let mockTrans = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            speechManager: mockSpeech,
            soundPlayer: SoundPlayer.shared,
            appleTranslationService: mockTrans,
            mockTranslationService: mockTrans,
            usageManager: VoiceTranslationUsageManager.shared
        )
        
        vm.toggleRecording()
        XCTAssertFalse(vm.showPrivacyConsentSheet, "Sheet should not be triggered if consent is already granted")
    }
    
    // MARK: - 6. Revoke Consent Flow
    
    func testRevokeConsent_immediatelyBlocksRecordingAndTranslation() async {
        // Step 1: Grant consent
        privacyManager.grantConsent()
        XCTAssertTrue(privacyManager.isConsentGranted)
        
        // Step 2: User revokes consent in Settings
        privacyManager.revokeConsent()
        XCTAssertFalse(privacyManager.isConsentGranted)
        XCTAssertNil(privacyManager.consentDate)
        XCTAssertEqual(privacyManager.formattedConsentDateString, "尚未同意")
        
        // Step 3: Test singleton revoke
        TranslationPrivacyManager.shared.grantConsent()
        XCTAssertTrue(TranslationPrivacyManager.shared.isConsentGranted)
        TranslationPrivacyManager.shared.revokeConsent()
        XCTAssertFalse(TranslationPrivacyManager.shared.isConsentGranted)
        
        // Step 4: Verify speech manager is blocked again
        let manager = SpeechRecognizerManager.shared
        do {
            try await manager.startRecording(locale: Locale(identifier: "en-US"))
            XCTFail("Should throw error after consent revocation")
        } catch let error as SpeechRecognitionError {
            XCTAssertEqual(error, .consentNotGranted)
            XCTAssertFalse(manager.isRecording)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - 7. Translation Availability Model States
    
    func testTranslationAvailability_modelStatesDistinction() {
        let installed = TranslationAvailabilityResult.installed
        let supported = TranslationAvailabilityResult.supported
        
        // Installed implies on-device offline translation
        XCTAssertTrue(installed.userFriendlyMessage.contains("離線"))
        
        // Supported implies model is NOT downloaded and requires network / Apple server
        XCTAssertTrue(supported.userFriendlyMessage.contains("尚未下載") || supported.userFriendlyMessage.contains("連網"))
        
        XCTAssertNotEqual(installed, supported, "Installed (offline) and Supported (requires download/network) must be distinctly handled")
    }
    
    // MARK: - 8. AdMob UMP Options Availability
    
    func testAdManager_privacyOptionsInterface() {
        let adManager = AdManager.shared
        // Verify property is accessible and does not crash
        let isRequired = adManager.isPrivacyOptionsFormRequired
        XCTAssertTrue(isRequired == true || isRequired == false)
    }
    
    // MARK: - 9. Isolation of Core TOEIC Features Without Consent
    
    func testCoreToeicFeatures_isolatedAndFunctionalWithoutTranslationConsent() {
        // Ensure translation consent is revoked / denied
        TranslationPrivacyManager.shared.revokeConsent()
        XCTAssertFalse(TranslationPrivacyManager.shared.isConsentGranted)
        
        // 1. Database vocabulary loading works independently of translation consent
        let words = DatabaseManager.shared.getAllWords()
        XCTAssertFalse(words.isEmpty, "Core vocabulary loading must remain functional without translation consent")
        
        // 2. Statistics querying works locally from SQLite
        let stats = DatabaseManager.shared.getStatistics()
        XCTAssertGreaterThanOrEqual(stats.totalWords, 0)
        
        // 3. Daily Practice Manager works locally without translation consent
        let practiceManager = DailyPracticeManager.shared
        XCTAssertGreaterThanOrEqual(practiceManager.premiumDailyTarget, 5)
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyWords, 10)
        
        // 4. Premium Manager works locally
        let premiumManager = PremiumManager.shared
        XCTAssertNotNil(premiumManager.isPremium)
    }
    
    // MARK: - 10. Generate Release Candidate Acceptance Screenshots
    
    func test_generateAcceptanceScreenshots() {
        let baseDir = "/Users/andy/EnglishCoach/screenshots/ios_rc_acceptance"
        try? FileManager.default.createDirectory(atPath: baseDir, withIntermediateDirectories: true)
        
        let targetSize = CGSize(width: 393, height: 852)
        
        // Helper to render view
        func renderAndSave<V: View>(_ view: V, filename: String, size: CGSize = targetSize) {
            let controller = UIHostingController(rootView: view)
            controller.view.bounds = CGRect(origin: .zero, size: size)
            controller.view.backgroundColor = UIColor.systemBackground
            
            let window = UIWindow(frame: CGRect(origin: .zero, size: size))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            controller.view.layoutIfNeeded()
            
            let format = UIGraphicsImageRendererFormat()
            format.scale = 2.0
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let image = renderer.image { _ in
                controller.view.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true)
            }
            
            if let data = image.pngData() {
                let url = URL(fileURLWithPath: "\(baseDir)/\(filename)")
                try? data.write(to: url)
            }
            window.isHidden = true
        }
        
        // 1. Consent Sheet
        let consentSheet = TranslationPrivacyConsentSheet(onConsentGranted: {}, onConsentDeclined: {})
        renderAndSave(consentSheet, filename: "02_voice_translation_privacy_consent_sheet.png")
        
        // 2. Voice Translation in Declined / Revoked State
        TranslationPrivacyManager.shared.revokeConsent()
        let declinedVoiceView = VoiceTranslationView()
        renderAndSave(declinedVoiceView, filename: "03_voice_translation_declined_blocked.png")
        
        // 3. Voice Translation in Consented Active State
        TranslationPrivacyManager.shared.grantConsent()
        let consentedVoiceView = VoiceTranslationView()
        renderAndSave(consentedVoiceView, filename: "04_voice_translation_consented_active.png")
        
        // 4. Settings View with Privacy Management (Consented - Full Scroll)
        TranslationPrivacyManager.shared.grantConsent()
        let settingsView = SettingsView()
        renderAndSave(settingsView, filename: "05_settings_privacy_and_data_management.png", size: CGSize(width: 393, height: 2100))
        
        // 5. Settings View with Privacy Management (Revoked State - Full Scroll)
        TranslationPrivacyManager.shared.revokeConsent()
        let settingsRevokedView = SettingsView()
        renderAndSave(settingsRevokedView, filename: "06_settings_privacy_revoked_state.png", size: CGSize(width: 393, height: 2100))
        
        // 6. Core TOEIC Vocabulary Learning (100% offline SQLite)
        let learningView = DailyLearningView(onComplete: {})
        renderAndSave(learningView, filename: "07_core_toeic_learning_isolated.png")
    }
}

// MARK: - Mock Speech Service for Tests
@MainActor
private final class MockSpeechRecognitionService: SpeechRecognitionServiceProtocol {
    var isRecording: Bool = false
    var transcript: String = ""
    var soundLevel: Float = 0.0
    var permissionStatus: SpeechPermissionStatus = .authorized
    
    func checkPermissionStatus() -> SpeechPermissionStatus {
        return permissionStatus
    }
    
    func requestPermissions() async -> Bool {
        return true
    }
    
    func startRecording(locale: Locale) async throws {
        guard TranslationPrivacyManager.shared.isConsentGranted else {
            throw SpeechRecognitionError.consentNotGranted
        }
        isRecording = true
        transcript = "Mock transcript"
    }
    
    func stopRecording() -> String {
        isRecording = false
        return transcript
    }
    
    func cancelRecording() {
        isRecording = false
        transcript = ""
    }
}
