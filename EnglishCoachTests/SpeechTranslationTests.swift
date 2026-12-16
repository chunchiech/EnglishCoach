import XCTest
import AVFoundation
@testable import EnglishCoach

@MainActor
final class SpeechTranslationTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        VoiceTranslationUsageManager.shared.resetForTesting(count: 0, rewardedGrants: 0, date: Date())
        TranslationPrivacyManager.shared.grantConsent()
    }
    
    override func tearDown() {
        VoiceTranslationUsageManager.shared.resetForTesting(count: 0, rewardedGrants: 0, date: Date())
        TranslationPrivacyManager.shared.resetForTesting()
        super.tearDown()
    }
    
    // MARK: - Translation Model & Mock Tests
    
    func testMockTranslationService_returnsIsMockTrue() async throws {
        let mockService = MockTranslationService()
        
        let enLang = Locale.Language(identifier: "en-US")
        let zhLang = Locale.Language(identifier: "zh-Hant")
        
        let result = try await mockService.translate(text: "Hello world", from: enLang, to: zhLang)
        
        XCTAssertTrue(result.isMock, "MockTranslationService 必須回傳 isMock == true，不可假裝為真機實作")
        XCTAssertTrue(result.text.contains("Hello world"))
        XCTAssertEqual(result.sourceLanguage, "en")
        XCTAssertEqual(result.targetLanguage, "zh")
    }
    
    func testMockTranslationService_chineseToEnglish() async throws {
        let mockService = MockTranslationService()
        
        let zhLang = Locale.Language(identifier: "zh-Hant")
        let enLang = Locale.Language(identifier: "en-US")
        
        let result = try await mockService.translate(text: "你好世界", from: zhLang, to: enLang)
        
        XCTAssertTrue(result.isMock)
        XCTAssertTrue(result.text.contains("你好世界"))
        XCTAssertEqual(result.sourceLanguage, "zh")
        XCTAssertEqual(result.targetLanguage, "en")
    }
    
    func testMockTranslationService_simulatesErrors() async {
        let mockService = MockTranslationService()
        mockService.shouldThrowError = .unsupportedSystemVersion("iOS 18.0")
        
        let enLang = Locale.Language(identifier: "en-US")
        let zhLang = Locale.Language(identifier: "zh-Hant")
        
        do {
            _ = try await mockService.translate(text: "Test", from: enLang, to: zhLang)
            XCTFail("Should throw unsupportedSystemVersion error")
        } catch let error as TranslationError {
            XCTAssertEqual(error, .unsupportedSystemVersion("iOS 18.0"))
            XCTAssertNotNil(error.errorDescription)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }
    
    func testTranslationAvailabilityResult_messages() {
        let installed = TranslationAvailabilityResult.installed
        XCTAssertTrue(installed.userFriendlyMessage.contains("離線"))
        
        let supported = TranslationAvailabilityResult.supported
        XCTAssertTrue(supported.userFriendlyMessage.contains("尚未下載"))
        
        let unsupported = TranslationAvailabilityResult.unsupported
        XCTAssertTrue(unsupported.userFriendlyMessage.contains("不支援"))
        
        let oldOS = TranslationAvailabilityResult.unsupportedSystemVersion(minVersion: "iOS 18.0")
        XCTAssertTrue(oldOS.userFriendlyMessage.contains("iOS 18.0"))
        
        let sim = TranslationAvailabilityResult.simulatorNotSupported
        XCTAssertTrue(sim.userFriendlyMessage.contains("模擬器"))
    }
    
    // MARK: - Speech Recognition Error Tests
    
    func testSpeechRecognitionError_descriptions() {
        let micError = SpeechRecognitionError.microphonePermissionDenied
        XCTAssertTrue(micError.errorDescription?.contains("麥克風") == true)
        
        let speechError = SpeechRecognitionError.speechPermissionDenied
        XCTAssertTrue(speechError.errorDescription?.contains("語音辨識") == true)
        
        let unavailError = SpeechRecognitionError.recognizerUnavailable(locale: "zh-TW")
        XCTAssertTrue(unavailError.errorDescription?.contains("zh-TW") == true)
        
        let interruptError = SpeechRecognitionError.audioInterrupted
        XCTAssertTrue(interruptError.errorDescription?.contains("中斷") == true)
    }
    
    func testSpeechRecognizerManager_initialState() {
        let manager = SpeechRecognizerManager.shared
        XCTAssertFalse(manager.isRecording)
        XCTAssertEqual(manager.soundLevel, 0.0)
        
        // Cancel should safely reset state
        manager.cancelRecording()
        XCTAssertFalse(manager.isRecording)
        XCTAssertEqual(manager.transcript, "")
    }
    
    // MARK: - SoundPlayer Multi-Language Tests
    
    func testSoundPlayer_resolveVoice() {
        let soundPlayer = SoundPlayer.shared
        
        let zhVoice = soundPlayer.resolveVoice(for: "zh-TW")
        XCTAssertNotNil(zhVoice, "應能取得中文語音")
        XCTAssertTrue(zhVoice?.language.hasPrefix("zh") == true)
        
        let enVoice = soundPlayer.resolveVoice(for: "en-US")
        XCTAssertNotNil(enVoice, "應能取得英文語音")
        XCTAssertTrue(enVoice?.language.hasPrefix("en") == true)
    }
    
    func testSoundPlayer_stopSpeaking() {
        let soundPlayer = SoundPlayer.shared
        soundPlayer.stopSpeaking()
        XCTAssertFalse(soundPlayer.isSpeaking)
        XCTAssertNil(soundPlayer.currentlyPlayingText)
    }
    
    // MARK: - Voice Translation UI & ViewModel Tests
    
    func testTranslationDirection_toggleAndProperties() {
        var direction = TranslationDirection.englishToChinese
        XCTAssertEqual(direction.sourceLocale.identifier, "en-US")
        XCTAssertEqual(direction.targetLocale.identifier, "zh-TW")
        XCTAssertEqual(direction.sourceFlag, "🇺🇸")
        XCTAssertEqual(direction.targetFlag, "🇹🇼")
        XCTAssertEqual(direction.targetSpeechLanguageCode, "zh-TW")
        
        direction.toggle()
        XCTAssertEqual(direction, .chineseToEnglish)
        XCTAssertEqual(direction.sourceLocale.identifier, "zh-TW")
        XCTAssertEqual(direction.targetLocale.identifier, "en-US")
        XCTAssertEqual(direction.sourceFlag, "🇹🇼")
        XCTAssertEqual(direction.targetFlag, "🇺🇸")
        XCTAssertEqual(direction.targetSpeechLanguageCode, "en-US")
    }
    
    func testVoiceTranslationViewModel_initialState() {
        let vm = VoiceTranslationViewModel()
        XCTAssertEqual(vm.direction, .englishToChinese)
        XCTAssertTrue(vm.recognizedText.isEmpty)
        XCTAssertTrue(vm.translatedText.isEmpty)
        XCTAssertFalse(vm.isTranslating)
        XCTAssertFalse(vm.isMockResult)
        XCTAssertNil(vm.errorMessage)
    }
    
    func testVoiceTranslationViewModel_translateMockSuccess() async {
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        
        await vm.translate(text: "Hello world")
        
        XCTAssertFalse(vm.isTranslating)
        XCTAssertTrue(vm.isMockResult, "在模擬器或 Mock 模式下，isMockResult 必須為 true")
        XCTAssertTrue(vm.translatedText.contains("Hello world"))
        XCTAssertNil(vm.errorMessage)
    }
    
    func testVoiceTranslationViewModel_toggleDirectionSwapsTexts() async {
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        
        vm.recognizedText = "Good morning"
        vm.translatedText = "早安"
        
        vm.toggleDirection()
        
        XCTAssertEqual(vm.direction, .chineseToEnglish)
        XCTAssertEqual(vm.recognizedText, "早安")
        XCTAssertEqual(vm.translatedText, "Good morning")
    }
    
    func testVoiceTranslationViewModel_clearAllResetsState() {
        let vm = VoiceTranslationViewModel()
        vm.recognizedText = "Some text"
        vm.translatedText = "某些文字"
        vm.errorMessage = "Some error"
        vm.isMockResult = true
        
        vm.clearAll()
        
        XCTAssertTrue(vm.recognizedText.isEmpty)
        XCTAssertTrue(vm.translatedText.isEmpty)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.isMockResult)
        XCTAssertFalse(vm.isTranslating)
    }
    
    // MARK: - Phase 4.1 Regression & Recovery Tests
    
    func testVoiceTranslationViewModel_zhToEn_successAndRecovery() async {
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        vm.direction = .chineseToEnglish
        
        await vm.translate(text: "你好我是學生")
        
        XCTAssertFalse(vm.isTranslating, "翻譯完成後 isTranslating 必須恢復為 false")
        XCTAssertTrue(vm.isMockResult)
        XCTAssertTrue(vm.translatedText.contains("你好我是學生"))
        XCTAssertNil(vm.errorMessage)
    }
    
    func testVoiceTranslationViewModel_zhToEn_failureAndRecovery() async {
        let mockService = MockTranslationService()
        mockService.shouldThrowError = .translationFailed("語言模型尚未就緒或逾時")
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        vm.direction = .chineseToEnglish
        
        await vm.translate(text: "你好我是學生")
        
        XCTAssertFalse(vm.isTranslating, "翻譯失敗後 isTranslating 必須強制復原為 false，不可無限 loading")
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertTrue(vm.errorMessage?.contains("語言模型尚未就緒或逾時") == true)
        XCTAssertNil(vm.statusMessage)
    }
    
    func testVoiceTranslationViewModel_enToZh_successAndRecovery() async {
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        vm.direction = .englishToChinese
        
        await vm.translate(text: "Hello, I am a student.")
        
        XCTAssertFalse(vm.isTranslating, "翻譯完成後 isTranslating 必須為 false")
        XCTAssertTrue(vm.isMockResult)
        XCTAssertTrue(vm.translatedText.contains("Hello, I am a student."))
        XCTAssertNil(vm.errorMessage)
    }
    
    func testVoiceTranslationViewModel_enToZh_failureAndRecovery() async {
        let mockService = MockTranslationService()
        mockService.shouldThrowError = .translationFailed("網路中斷")
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        vm.direction = .englishToChinese
        
        await vm.translate(text: "Hello, I am a student.")
        
        XCTAssertFalse(vm.isTranslating, "翻譯失敗後 isTranslating 必須重置為 false")
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertTrue(vm.errorMessage?.contains("網路中斷") == true)
    }
    
    func testVoiceTranslationViewModel_rapidDirectionToggle_preventsStaleOverwrite() async {
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        vm.direction = .englishToChinese
        
        let oldRequestID = vm.currentRequestID
        
        // Rapid direction switch
        vm.toggleDirection()
        XCTAssertEqual(vm.direction, .chineseToEnglish)
        XCTAssertNotEqual(vm.currentRequestID, oldRequestID, "切換方向時必須產生新 requestID 以作廢先前未完成的請求")
        XCTAssertFalse(vm.isTranslating)
        
        await vm.translate(text: "你好")
        XCTAssertFalse(vm.isTranslating)
        XCTAssertTrue(vm.translatedText.contains("你好"))
        XCTAssertEqual(vm.direction, .chineseToEnglish)
    }
    
    func testVoiceTranslationViewModel_retryAfterFailure_succeeds() async {
        let mockService = MockTranslationService()
        mockService.shouldThrowError = .translationFailed("首次請求逾時")
        let vm = VoiceTranslationViewModel(mockTranslationService: mockService)
        vm.direction = .chineseToEnglish
        
        await vm.translate(text: "你好我是學生")
        XCTAssertFalse(vm.isTranslating)
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertTrue(vm.translatedText.isEmpty)
        
        // Clear simulated error to simulate network recovery or asset ready
        mockService.shouldThrowError = nil
        
        // Retry
        await vm.retryTranslation()
        XCTAssertFalse(vm.isTranslating, "重試後 isTranslating 必須恢復為 false")
        XCTAssertNil(vm.errorMessage, "重試成功後 errorMessage 必須清空")
        XCTAssertTrue(vm.translatedText.contains("你好我是學生"), "重試必須順利取得翻譯結果")
    }
}

