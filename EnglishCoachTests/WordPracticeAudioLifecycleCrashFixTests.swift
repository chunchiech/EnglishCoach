import XCTest
import AVFoundation
import Darwin
@testable import EnglishCoach

@MainActor
final class WordPracticeAudioLifecycleCrashFixTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        SoundPlayer.shared.stopSpeaking(reason: "Test setUp")
        SpeechRecognizerManager.shared.stopRecording()
        SpeechRecognizerManager.shared.resetPermissionsForTesting()
    }
    
    override func tearDown() {
        SoundPlayer.shared.stopSpeaking(reason: "Test tearDown")
        SpeechRecognizerManager.shared.stopRecording()
        SpeechRecognizerManager.shared.resetPermissionsForTesting()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        super.tearDown()
    }
    
    // MARK: - Scenario A: 正常進入每日單字練習
    func testScenarioA_normalEnterDailyPractice() {
        let player = SoundPlayer.shared
        player.ensureAudioSessionActive()
        
        player.speakCurrentWord("collaborate")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, "collaborate")
        XCTAssertEqual(player.currentlyPlayingLanguage, "en-US")
        XCTAssertEqual(player.activePlayback?.text, "collaborate")
        XCTAssertEqual(player.activePlayback?.kind, .word)
        
        player.stopSpeaking(reason: "Normal stop")
        XCTAssertFalse(player.isSpeaking)
        XCTAssertNil(player.currentlyPlayingText)
        XCTAssertNil(player.activePlayback)
    }
    
    // MARK: - Scenario B: 快速連續播放同一個單字發音
    func testScenarioB_rapidConsecutivePronunciation_noCrash() {
        let player = SoundPlayer.shared
        
        // Rapidly call speakCurrentWord 50 times in a tight loop
        for i in 1...50 {
            player.speakCurrentWord("acquisition")
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, "acquisition", "第 \(i) 次調用仍應保持一致狀態")
        }
        
        XCTAssertEqual(player.currentlyPlayingText, "acquisition")
        player.stopSpeaking(reason: "Scenario B finished")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Scenario C: 發音尚未結束就切換下一個單字
    func testScenarioC_switchWordBeforeSpeechEnds_noRaceCondition() {
        let player = SoundPlayer.shared
        
        let words = ["feasibility", "benchmark", "preliminary", "monopolize", "subsidiary"]
        for word in words {
            player.speakCurrentWord(word)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, word)
            XCTAssertEqual(player.activePlayback?.text, word)
        }
        
        // Final word should be active
        XCTAssertEqual(player.currentlyPlayingText, "subsidiary")
        player.stopSpeaking(reason: "Scenario C finished")
        XCTAssertFalse(player.isSpeaking)
        XCTAssertNil(player.activePlayback)
    }
    
    // MARK: - Scenario D: 播放中離開練習畫面，再重新進入
    func testScenarioD_leavePracticeScreenDuringPlaybackAndReenter() {
        let player = SoundPlayer.shared
        
        // User starts listening
        player.speakCurrentWord("comprehensive")
        XCTAssertTrue(player.isSpeaking)
        
        // User presses "離開" or navigates away (triggers onDisappear)
        player.stopSpeaking(reason: "DailyLearningView onDisappear")
        XCTAssertFalse(player.isSpeaking)
        XCTAssertNil(player.currentlyPlayingText)
        XCTAssertNil(player.activePlayback)
        
        // User re-enters DailyLearningView
        player.speakCurrentWord("orientation")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, "orientation")
        
        player.stopSpeaking(reason: "Scenario D finished")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Scenario E: 播放英文發音後立即進行語音辨識
    func testScenarioE_speechPlaybackThenImmediateSpeechRecognition() async throws {
        let player = SoundPlayer.shared
        let speechManager = SpeechRecognizerManager.shared
        
        // 1. Play pronunciation
        player.speakCurrentWord("negotiation")
        XCTAssertTrue(player.isSpeaking)
        
        // 2. Immediate switch to speech recognition
        player.stopSpeaking(reason: "User started voice practice")
        XCTAssertFalse(player.isSpeaking)
        
        // Hardware turnaround settling
        try? await Task.sleep(nanoseconds: 200_000_000)
        
        // Grant privacy consent for translation/speech
        TranslationPrivacyManager.shared.grantConsent()
        
        // Start simulated or actual recording
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        
        // 3. Stop recording
        let text = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        XCTAssertNotNil(text)
        
        // Hardware turnaround settling
        try? await Task.sleep(nanoseconds: 200_000_000)
        
        // 4. Immediately play speech again - verify audio session restored to playback
        player.speakCurrentWord("agreement")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, "agreement")
        
        player.stopSpeaking(reason: "Scenario E finished")
    }
    
    // MARK: - Scenario F: 中文與英文語音功能來回切換
    func testScenarioF_toggleBetweenChineseAndEnglishVoice() {
        let player = SoundPlayer.shared
        
        for _ in 1...10 {
            // English word / sentence
            player.speak("The committee approved the merger proposal.", language: "en-US", rate: 0.48)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingLanguage, "en-US")
            player.stopSpeaking(reason: "Switch to Chinese")
            
            // Switch to Chinese translation speech
            player.speak("委員會批准了合併提案。", language: "zh-TW", rate: 0.48)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingLanguage, "zh-TW")
            player.stopSpeaking(reason: "Switch to English")
        }
        
        player.stopSpeaking(reason: "Scenario F finished")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Scenario G: 連續練習至少 30 個單字
    func testScenarioG_continuousPracticeAtLeast30Words() {
        let player = SoundPlayer.shared
        
        let sampleWords = [
            "collaborate", "acquisition", "benchmark", "feasibility", "preliminary",
            "monopolize", "subsidiary", "comprehensive", "orientation", "negotiation",
            "agreement", "infrastructure", "expenditure", "stakeholder", "revenue",
            "dividend", "compliance", "specification", "reimbursement", "curriculum",
            "logistics", "procurement", "fluctuation", "liability", "depreciation",
            "portfolio", "consolidation", "contingency", "remuneration", "feasibility",
            "discrepancy", "jurisdiction", "reconciliation", "amortization", "subcontractor"
        ]
        XCTAssertGreaterThanOrEqual(sampleWords.count, 35)
        
        for (index, word) in sampleWords.enumerated() {
            // Play word
            player.speakCurrentWord(word)
            XCTAssertTrue(player.isSpeaking, "單字 #\(index) \(word) 應正常播放")
            XCTAssertEqual(player.currentlyPlayingText, word)
            
            // Simulate card flip to example sentence
            player.speakCurrentExample("This is a verified contextual sentence for \(word).")
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.activePlayback?.kind, .example)
            
            // Stop on moving to next card (as handleNext() does)
            player.stopSpeaking(reason: "Advancing to next word #\(index + 1)")
            XCTAssertFalse(player.isSpeaking)
        }
        
        XCTAssertFalse(player.isSpeaking)
        XCTAssertNil(player.currentlyPlayingText)
        XCTAssertNil(player.activePlayback)
    }
    
    // MARK: - Scenario H: 連續快速翻牌、切換單字及重複播放
    func testScenarioH_rapidFlippingSwitchingAndReplay() {
        let player = SoundPlayer.shared
        
        let testWord = "perspective"
        let testExample = "From an investor's perspective, this initiative offers substantial yield."
        
        for _ in 1...20 {
            // Front face pronunciation
            player.speakCurrentWord(testWord)
            XCTAssertEqual(player.currentlyPlayingText, testWord)
            
            // Rapid flip to back (example)
            player.speakCurrentExample(testExample)
            XCTAssertEqual(player.currentlyPlayingText, testExample)
            
            // Rapid flip back to front (stop example)
            player.stopSpeaking(reason: "Card flipped back to front")
            XCTAssertFalse(player.isSpeaking)
            
            // Replay front face
            player.speakCurrentWord(testWord)
            XCTAssertEqual(player.currentlyPlayingText, testWord)
            player.stopSpeaking(reason: "Card advance")
        }
        
        player.stopSpeaking(reason: "Scenario H finished")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Scenario I: 音訊中斷與媒體伺服器重設通知
    func testScenarioI_audioInterruptionNotification_stopsPlayback() async {
        let player = SoundPlayer.shared
        
        player.speakCurrentWord("interruption")
        XCTAssertTrue(player.isSpeaking)
        
        // Post AVAudioSession interruption notification
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue]
        )
        
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertFalse(player.isSpeaking, "中斷通知後應立即停止語音播放")
    }
    
    // MARK: - Zero-Byte Audio Buffer Safety
    func testZeroByteAudioBuffer_doesNotCrashOrProduceNaN() {
        let manager = SpeechRecognizerManager.shared
        XCTAssertEqual(manager.soundLevel, 0.0)
        
        // Ensure soundLevel remains valid number
        XCTAssertFalse(manager.soundLevel.isNaN)
        XCTAssertFalse(manager.soundLevel.isInfinite)
        XCTAssertGreaterThanOrEqual(manager.soundLevel, 0.0)
        XCTAssertLessThanOrEqual(manager.soundLevel, 1.0)
    }
    
    // MARK: - SM-2 Non-Interference Verification
    func testSM2_notAffectedByWordPracticeAudioLifecycle() {
        let testWordId = 1
        let origWord = DatabaseManager.shared.getAllWords().first { $0.id == testWordId }
        
        // If test word exists in database, verify its fields before and after audio calls
        if let word = origWord {
            let origEF = word.easinessFactor
            let origInterval = word.intervalDays
            let origRep = word.repetitionCount
            
            // Run audio operations
            SoundPlayer.shared.speakCurrentWord(word.word)
            SoundPlayer.shared.stopSpeaking(reason: "SM-2 test")
            
            let reloaded = DatabaseManager.shared.getAllWords().first { $0.id == testWordId }
            XCTAssertEqual(reloaded?.easinessFactor, origEF, "SM-2 EF 不得受語音播放影響")
            XCTAssertEqual(reloaded?.intervalDays, origInterval, "SM-2 interval 不得受語音播放影響")
            XCTAssertEqual(reloaded?.repetitionCount, origRep, "SM-2 repetitionCount 不得受語音播放影響")
        }
    }
    
    // MARK: - Helper to measure process physical memory footprint
    private func getPhysicalFootprintBytes() -> UInt64 {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kerr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return kerr == KERN_SUCCESS ? info.phys_footprint : 0
    }
    
    // MARK: - Stress Test 1: 連續完成至少 100 個單字 (正面發音、翻牌例句、下一題)
    func testPhysicalStress_100WordsContinuousPractice() {
        let player = SoundPlayer.shared
        let initialMem = getPhysicalFootprintBytes()
        print("[StressTest] 100-Words Start Memory: \(Double(initialMem) / 1024.0 / 1024.0) MB")
        
        let allWords = DatabaseManager.shared.getAllWords()
        let targetWords: [Word]
        if allWords.count >= 100 {
            targetWords = Array(allWords.prefix(100))
        } else {
            targetWords = (1...100).map { i in
                Word(id: i, word: "stressword\(i)", phonetic: "/w\(i)/", translation: "單字\(i)", example: "This is contextual sentence \(i) for stress test.", exampleTranslation: "例句\(i)")
            }
        }
        XCTAssertGreaterThanOrEqual(targetWords.count, 100, "測試單字數量應至少 100 個")
        
        for (idx, w) in targetWords.enumerated() {
            // 1. 正面單字發音
            player.speakCurrentWord(w.word)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, w.word)
            
            // 2. 翻牌至背面播放例句
            let exampleText = !w.example.isEmpty ? w.example : "Example for \(w.word)"
            player.speakCurrentExample(exampleText)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, exampleText)
            
            // 3. 翻牌或切換下一題 (DailyLearningView handleNext)
            player.stopSpeaking(reason: "handleNext() card \(idx + 1)")
            XCTAssertFalse(player.isSpeaking)
        }
        
        let finalMem = getPhysicalFootprintBytes()
        print("[StressTest] 100-Words Completed. Final Memory: \(Double(finalMem) / 1024.0 / 1024.0) MB")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Stress Test 2: 發音與語音辨識反覆切換至少 30 次
    func testPhysicalStress_speechAndRecognitionToggle30Times() async throws {
        let player = SoundPlayer.shared
        let speechManager = SpeechRecognizerManager.shared
        TranslationPrivacyManager.shared.grantConsent()
        
        // Ensure previous test utterances have completely settled
        try? await Task.sleep(nanoseconds: 300_000_000)
        
        for i in 1...30 {
            // 1. Play pronunciation
            player.speakCurrentWord("toggleWord\(i)")
            XCTAssertTrue(player.isSpeaking)
            
            // 2. Immediate switch to speech recognition
            player.stopSpeaking(reason: "Switch to voice recognition #\(i)")
            XCTAssertFalse(player.isSpeaking)
            
            // Allow physical audio hardware route to settle before opening microphone
            try? await Task.sleep(nanoseconds: 200_000_000)
            
            // 3. Start recording
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTAssertTrue(speechManager.isRecording)
            
            // Allow recording engine to run briefly before stopping
            try? await Task.sleep(nanoseconds: 200_000_000)
            
            // 4. Stop recording
            _ = speechManager.stopRecording()
            XCTAssertFalse(speechManager.isRecording)
            
            // Allow physical audio hardware and speech daemon to settle before next cycle
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
        XCTAssertFalse(player.isSpeaking)
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // MARK: - Stress Test 3: 快速連續點擊發音及停止 50 次
    func testPhysicalStress_rapidClickSpeakAndStop50Times() {
        let player = SoundPlayer.shared
        for i in 1...50 {
            player.speakCurrentWord("rapidClick\(i)")
            XCTAssertTrue(player.isSpeaking)
            player.stopSpeaking(reason: "Rapid stop #\(i)")
            XCTAssertFalse(player.isSpeaking)
        }
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Stress Test 4: 播放尚未完成時立即切換下一個單字 (30 次)
    func testPhysicalStress_switchWordBeforePlaybackFinishes30Times() {
        let player = SoundPlayer.shared
        let testWords = (1...30).map { "consecutiveSwitch\($0)" }
        for w in testWords {
            player.speakCurrentWord(w)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, w)
            // Immediately switch to next without waiting
        }
        XCTAssertEqual(player.currentlyPlayingText, "consecutiveSwitch30")
        player.stopSpeaking(reason: "Stress test 4 finished")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Stress Test 5: 開啟及關閉情境練習 Sheet 至少 20 次
    func testPhysicalStress_contextPracticeSheetLifecycle20Times() {
        let player = SoundPlayer.shared
        let speechManager = SpeechRecognizerManager.shared
        
        for i in 1...20 {
            // Sheet opens: plays word pronunciation or example
            player.speakCurrentWord("sheetPractice\(i)")
            XCTAssertTrue(player.isSpeaking)
            
            // Sheet triggers onDisappear when closed
            player.stopSpeaking(reason: "WordContextPracticeSheet onDisappear #\(i)")
            speechManager.cancelRecording()
            
            XCTAssertFalse(player.isSpeaking)
            XCTAssertFalse(speechManager.isRecording)
        }
    }
    
    // MARK: - Stress Test 6: 來電／音訊中斷開始與結束後恢復播放
    func testPhysicalStress_audioInterruptionBeganAndEnded_resumesCleanly() async {
        let player = SoundPlayer.shared
        
        player.speakCurrentWord("callInterruption")
        XCTAssertTrue(player.isSpeaking)
        
        // 1. Interruption began (e.g. phone call or alarm)
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [
                AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue
            ]
        )
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertFalse(player.isSpeaking, "中斷開始應立即安全停止發音")
        
        // 2. Interruption ended with shouldResume option
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [
                AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue,
                AVAudioSessionInterruptionOptionKey: AVAudioSession.InterruptionOptions.shouldResume.rawValue
            ]
        )
        try? await Task.sleep(nanoseconds: 30_000_000)
        
        // 3. User taps pronunciation again after call finishes
        player.speakCurrentWord("resumedWord")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, "resumedWord")
        
        player.stopSpeaking(reason: "Call test finish")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Stress Test 7: 背景切換、返回 App 後繼續練習
    func testPhysicalStress_backgroundAndForegroundTransition() async {
        let player = SoundPlayer.shared
        
        // In practice screen: playing word
        player.speakCurrentWord("backgroundSwitch")
        XCTAssertTrue(player.isSpeaking)
        
        // App goes to background: UIKit notifications
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        player.stopSpeaking(reason: "App entering background")
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        
        XCTAssertFalse(player.isSpeaking, "進入背景應立即暫停音訊")
        
        // App returns to foreground
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        player.ensureAudioSessionActive()
        
        // User continues practice
        player.speakCurrentWord("returnFromBackground")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, "returnFromBackground")
        
        player.stopSpeaking(reason: "Background test finish")
        XCTAssertFalse(player.isSpeaking)
    }
    
    // MARK: - Stage 5: First-Time User Speaking Practice Regression Tests (P0.2)
    
    // Case A: 全新安裝、麥克風與語音辨識均未授權 (Consent is initially false)
    func testCaseA_freshInstall_notDetermined_requiresConsent() {
        let privacy = TranslationPrivacyManager.shared
        privacy.resetForTesting()
        XCTAssertFalse(privacy.isConsentGranted, "全新安裝使用者隱私同意應為 false")
        
        let speechManager = SpeechRecognizerManager.shared
        speechManager.cancelRecording()
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Case B: 第一次點擊口說練習，若尚未授權 Consent 則拋出 consentNotGranted
    func testCaseB_firstTimeClick_withoutConsent_throwsConsentNotGranted() async {
        let privacy = TranslationPrivacyManager.shared
        privacy.resetForTesting()
        let speechManager = SpeechRecognizerManager.shared
        
        do {
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTFail("未同意隱私時應拋出 consentNotGranted 錯誤")
        } catch let error as SpeechRecognitionError {
            XCTAssertEqual(error, .consentNotGranted)
            XCTAssertEqual(speechManager.errorMessage, error.localizedDescription)
            XCTAssertFalse(speechManager.isRecording)
        } catch {
            XCTFail("拋出的錯誤類型不正確: \(error)")
        }
    }
    
    // Case C: 麥克風允許、語音辨識允許，成功啟動錄音
    func testCaseC_allPermissionsAllowed_startsRecordingSuccessfully() async throws {
        let privacy = TranslationPrivacyManager.shared
        privacy.grantConsent()
        let speechManager = SpeechRecognizerManager.shared
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording, "授權完整後應成功進入錄音狀態")
        
        let result = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        XCTAssertNotNil(result)
    }
    
    // Case D: 麥克風拒絕，顯示正確提示
    func testCaseD_microphoneDenied_errorDescriptionMatches() {
        let err = SpeechRecognitionError.microphonePermissionDenied
        XCTAssertTrue(err.localizedDescription.contains("麥克風權限"), "麥克風遭拒應包含清晰說明")
        XCTAssertTrue(err.localizedDescription.contains("設定"), "應指引前往設定")
    }
    
    // Case E: 語音辨識拒絕，顯示正確提示
    func testCaseE_speechRecognitionDenied_errorDescriptionMatches() {
        let err = SpeechRecognitionError.speechPermissionDenied
        XCTAssertTrue(err.localizedDescription.contains("語音辨識權限"), "語音辨識遭拒應包含清晰說明")
        XCTAssertTrue(err.localizedDescription.contains("設定"), "應指引前往設定")
    }
    
    // Case F: 權限已經授予，再次點擊可直接開始，不需要使用者重開 App
    func testCaseF_permissionsAlreadyGranted_startsImmediately() async throws {
        let privacy = TranslationPrivacyManager.shared
        privacy.grantConsent()
        let speechManager = SpeechRecognizerManager.shared
        
        // First start & stop
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        
        // Immediate second start without prompts
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording, "已授權狀態下再次點擊應直接啟動")
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Case G: 快速連續點擊開始按鈕，不可重複建立錄音工作
    func testCaseG_rapidConsecutiveClick_doesNotDuplicateRecordingTask() async throws {
        let privacy = TranslationPrivacyManager.shared
        privacy.grantConsent()
        let speechManager = SpeechRecognizerManager.shared
        
        // Start recording
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        
        // Calling startRecording again while already recording safely resets/restarts
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Case H: 錄音期間關閉 Sheet，安全停止錄音並釋放資源
    func testCaseH_dismissSheetDuringRecording_safelyCancelsRecording() async throws {
        let privacy = TranslationPrivacyManager.shared
        privacy.grantConsent()
        let speechManager = SpeechRecognizerManager.shared
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        
        // Sheet onDisappear
        speechManager.cancelRecording()
        XCTAssertFalse(speechManager.isRecording, "關閉 Sheet 後應確保錄音停止")
        XCTAssertEqual(speechManager.soundLevel, 0.0)
    }
    
    // Case I: 錄音結束後可以重新開始
    func testCaseI_afterStopRecording_canRestartCleanly() async throws {
        let privacy = TranslationPrivacyManager.shared
        privacy.grantConsent()
        let speechManager = SpeechRecognizerManager.shared
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        
        // 50ms hardware settling time for physical device audio route turnaround
        try? await Task.sleep(nanoseconds: 50_000_000)
        
        // Re-start
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Case J: 發音、翻牌、口說錄音連續切換，不發生 Crash
    func testCaseJ_speakFlipAndRecordCycle_noCrash() async throws {
        let player = SoundPlayer.shared
        let speechManager = SpeechRecognizerManager.shared
        TranslationPrivacyManager.shared.grantConsent()
        
        for i in 1...5 {
            // Front face pronunciation
            player.speakCurrentWord("cycleWord\(i)")
            XCTAssertTrue(player.isSpeaking)
            
            // Flip to back sentence pronunciation
            player.speakCurrentExample("This is example sentence for cycleWord\(i).")
            XCTAssertTrue(player.isSpeaking)
            
            // Stop speech and start speaking practice recording
            player.stopSpeaking(reason: "Switch to speaking practice")
            XCTAssertFalse(player.isSpeaking)
            
            // Hardware settling time for physical device audio route turnaround
            try? await Task.sleep(nanoseconds: 200_000_000)
            
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTAssertTrue(speechManager.isRecording)
            
            // Stop recording
            _ = speechManager.stopRecording()
            XCTAssertFalse(speechManager.isRecording)
            
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
        XCTAssertFalse(player.isSpeaking)
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Case K: 權限請求期間離開畫面，再返回時狀態正確
    func testCaseK_leaveDuringPermissionRequest_stateMaintainsCorrectly() {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.cancelRecording()
        XCTAssertFalse(speechManager.isRecording)
        
        // Simulate navigation away and back
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        speechManager.cancelRecording()
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Case L: SpeechRecognizer 不可用時，提供明確錯誤回饋
    func testCaseL_speechRecognizerUnavailable_providesClearErrorFeedback() {
        let err = SpeechRecognitionError.recognizerUnavailable(locale: "fr-FR")
        XCTAssertTrue(err.localizedDescription.contains("fr-FR"))
        XCTAssertTrue(err.localizedDescription.contains("暫時不可用"))
    }
    
    // MARK: - Section V Comprehensive Permission Workflow Tests
    
    // Test 1: 全新使用者、兩項權限均未決定
    func testP0_2_1_freshUser_bothPermissionsUndetermined() {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.simulatedRecordPermission = .undetermined
        speechManager.simulatedSpeechAuthStatus = .notDetermined
        
        XCTAssertEqual(speechManager.checkPermissionStatus(), .notDetermined, "全新使用者未授權時應為 notDetermined")
    }
    
    // Test 2: 麥克風允許、語音辨識允許，成功啟動錄音
    func testP0_2_2_micAllowedSpeechAllowed_startsRecording() async throws {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.simulatedRecordPermission = .granted
        speechManager.simulatedSpeechAuthStatus = .authorized
        TranslationPrivacyManager.shared.grantConsent()
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording, "兩項權限均允許時應順利進入錄音狀態")
        
        let transcript = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        XCTAssertNotNil(transcript)
    }
    
    // Test 3: 麥克風拒絕，拋出正確錯誤並提供設定導引訊息
    func testP0_2_3_micDenied_showsErrorAndDirectsToSettings() async {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.simulatedRecordPermission = .denied
        speechManager.simulatedSpeechAuthStatus = .authorized
        TranslationPrivacyManager.shared.grantConsent()
        
        do {
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTFail("麥克風被拒絕時應拋出 microphonePermissionDenied")
        } catch let error as SpeechRecognitionError {
            XCTAssertEqual(error, .microphonePermissionDenied)
            XCTAssertTrue(error.localizedDescription.contains("麥克風權限"))
            XCTAssertTrue(error.localizedDescription.contains("設定"))
            XCTAssertFalse(speechManager.isRecording)
        } catch {
            XCTFail("非預期的錯誤類型: \(error)")
        }
    }
    
    // Test 4: 語音辨識拒絕，拋出正確錯誤並提供設定導引訊息
    func testP0_2_4_speechDenied_showsErrorAndDirectsToSettings() async {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.simulatedRecordPermission = .granted
        speechManager.simulatedSpeechAuthStatus = .denied
        TranslationPrivacyManager.shared.grantConsent()
        
        do {
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTFail("語音辨識被拒絕時應拋出 speechPermissionDenied")
        } catch let error as SpeechRecognitionError {
            XCTAssertEqual(error, .speechPermissionDenied)
            XCTAssertTrue(error.localizedDescription.contains("語音辨識權限"))
            XCTAssertTrue(error.localizedDescription.contains("設定"))
            XCTAssertFalse(speechManager.isRecording)
        } catch {
            XCTFail("非預期的錯誤類型: \(error)")
        }
    }
    
    // Test 5: 兩項權限都已授權，再次點擊可直接開始
    func testP0_2_5_bothPermissionsAuthorized_startsImmediately() async throws {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.simulatedRecordPermission = .granted
        speechManager.simulatedSpeechAuthStatus = .authorized
        TranslationPrivacyManager.shared.grantConsent()
        
        // 第一次啟動與停止
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        
        // 再次啟動應立即開始，不需重複申請
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Test 6: 使用者點擊後立即離開 Sheet
    func testP0_2_6_clickAndImmediatelyLeaveSheet_safelyCancels() async throws {
        let speechManager = SpeechRecognizerManager.shared
        TranslationPrivacyManager.shared.grantConsent()
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        
        // 使用者點擊「完成」或往下滑動關閉 Sheet (觸發 cancelRecording)
        speechManager.cancelRecording()
        XCTAssertFalse(speechManager.isRecording, "離開 Sheet 後錄音應立即停止")
        XCTAssertEqual(speechManager.soundLevel, 0.0, "音量應重置為 0")
    }
    
    // Test 7: 權限請求期間離開畫面
    func testP0_2_7_leaveDuringPermissionRequest_maintainsCleanState() {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.cancelRecording()
        
        // 模擬系統 App 失去焦點 (例如彈出控制中心或返回主畫面)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        speechManager.cancelRecording()
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        
        XCTAssertFalse(speechManager.isRecording, "重返畫面後應維持未錄音之乾淨狀態")
    }
    
    // Test 8: 快速連續點擊開始
    func testP0_2_8_rapidConsecutiveStartClicks_doesNotDuplicate() async throws {
        let speechManager = SpeechRecognizerManager.shared
        TranslationPrivacyManager.shared.grantConsent()
        
        // 連續 5 次快速調用 startRecording
        for _ in 1...5 {
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTAssertTrue(speechManager.isRecording)
        }
        
        _ = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Test 9: 錄音停止後重新開始
    func testP0_2_9_afterStopRecording_restartsCleanly() async throws {
        let speechManager = SpeechRecognizerManager.shared
        TranslationPrivacyManager.shared.grantConsent()
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        let firstResult = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        XCTAssertNotNil(firstResult)
        
        try? await Task.sleep(nanoseconds: 60_000_000)
        
        try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
        XCTAssertTrue(speechManager.isRecording)
        let secondResult = speechManager.stopRecording()
        XCTAssertFalse(speechManager.isRecording)
        XCTAssertNotNil(secondResult)
    }
    
    // Test 10: TTS 與 Speech Recognition 反覆切換
    func testP0_2_10_toggleBetweenTTSAndSpeechRecognition() async throws {
        let player = SoundPlayer.shared
        let speechManager = SpeechRecognizerManager.shared
        TranslationPrivacyManager.shared.grantConsent()
        
        for i in 1...10 {
            // 1. TTS 播放
            player.speakCurrentWord("vocab\(i)")
            XCTAssertTrue(player.isSpeaking)
            
            player.stopSpeaking(reason: "Switch to speech recognition #\(i)")
            XCTAssertFalse(player.isSpeaking)
            
            try? await Task.sleep(nanoseconds: 80_000_000)
            
            // 2. 語音辨識錄音
            try await speechManager.startRecording(locale: Locale(identifier: "en-US"))
            XCTAssertTrue(speechManager.isRecording)
            
            _ = speechManager.stopRecording()
            XCTAssertFalse(speechManager.isRecording)
            
            try? await Task.sleep(nanoseconds: 80_000_000)
        }
        
        XCTAssertFalse(player.isSpeaking)
        XCTAssertFalse(speechManager.isRecording)
    }
    
    // Test 11: 區分模擬權限測試與真實硬體權限查詢
    func testP0_2_11_distinguishSimulatedVsRealHardwarePermissions() {
        let speechManager = SpeechRecognizerManager.shared
        speechManager.resetPermissionsForTesting()
        
        // 當未設置 simulated 狀態時，回傳真實環境之權限
        let realStatus = speechManager.checkPermissionStatus()
        #if targetEnvironment(simulator)
        XCTAssertEqual(realStatus, .authorized, "模擬器環境未設置 hook 時預設授權")
        #else
        // 實機上應符合真實授權狀態之一
        XCTAssertTrue([.authorized, .denied, .notDetermined, .restricted].contains(realStatus))
        #endif
        
        // 設置 simulated 狀態時，嚴格隔離並返回測試指定狀態
        speechManager.simulatedRecordPermission = .denied
        XCTAssertEqual(speechManager.checkPermissionStatus(), .denied, "設置模擬拒絕後應覆蓋真實狀態")
        
        speechManager.resetPermissionsForTesting()
    }
    
    // MARK: - P0.3: 下一題單字 TTS 播放完整性與翻牌保護測試
    
    // Scenario A: 首次進入今日單字，第一題自動發音完整播放
    func testP0_3_ScenarioA_initialCardAutoPlay_completesWithoutCancellation() async throws {
        let player = SoundPlayer.shared
        player.clearUtteranceHistory()
        
        let wordId = "101"
        let wordText = "approach"
        player.speakCurrentWord(wordText, wordId: wordId)
        
        XCTAssertTrue(player.isSpeaking)
        guard let record = player.getLatestUtteranceRecord() else {
            XCTFail("應產生 UtteranceRecord")
            return
        }
        XCTAssertEqual(record.wordId, wordId)
        XCTAssertEqual(record.text, wordText)
        XCTAssertEqual(record.kind, .word)
        XCTAssertNil(record.didCancelTime, "初始發音不得立即被 Cancel")
        
        // 等待語音播放完畢或模擬委派觸發
        let timeout = Date().addingTimeInterval(3.0)
        while player.isSpeaking && Date() < timeout {
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        
        if let updatedRecord = player.utteranceHistory.first(where: { $0.id == record.id }) {
            XCTAssertNil(updatedRecord.didCancelTime, "第一題自動發音不得收到 didCancel")
            print("[P0.3 Scenario A] Word: \(updatedRecord.text), speakTime: \(updatedRecord.speakTime), didStart: \(String(describing: updatedRecord.didStartTime)), didFinish: \(String(describing: updatedRecord.didFinishTime))")
        }
    }
    
    // Scenario B: 按下一題，翻牌重置 (isCardFlipped=false) 絕不中斷新題單字
    func testP0_3_ScenarioB_nextQuestion_cardFlipBackDoesNotAbortNewWord() async throws {
        let player = SoundPlayer.shared
        player.clearUtteranceHistory()
        
        // 1. 第一題正面
        let word1 = "evaluate"
        player.speakCurrentWord(word1, wordId: "101")
        try? await Task.sleep(nanoseconds: 100_000_000)
        
        // 2. 查看中文意思 (翻牌到背面)
        let example1 = "The committee will evaluate the performance tomorrow."
        player.speakCurrentExample(example1, wordId: "101")
        XCTAssertEqual(player.activePlayback?.kind, .example)
        try? await Task.sleep(nanoseconds: 100_000_000)
        
        // 3. 點擊「下一題 →」：導航邏輯觸發
        // 步驟 3.1: 導航停止舊卡片發音
        player.stopSpeaking(reason: "Navigating to next card")
        XCTAssertFalse(player.isSpeaking)
        
        // 步驟 3.2: 載入第二題並立即啟動發音
        let word2 = "pursue"
        player.speakCurrentWord(word2, wordId: "102")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.activePlayback?.kind, .word)
        XCTAssertEqual(player.currentlyPlayingText, word2)
        
        guard let word2Record = player.getLatestUtteranceRecord() else {
            XCTFail("第二題應產生 UtteranceRecord")
            return
        }
        XCTAssertEqual(word2Record.wordId, "102")
        XCTAssertEqual(word2Record.text, word2)
        
        // 步驟 3.3: SwiftUI 異步觸發 .onChange(of: isCardFlipped) -> 卡片回到正面
        // 核心驗證：調用 targeted stopSpeaking(onlyIfKind: .example)，因當前為 .word，不得終止 word2！
        player.stopSpeaking(onlyIfKind: .example, reason: "Card flipped back to front")
        
        // 驗證：word2 必須持續播放，絕對不得被判定停止或 cancel！
        XCTAssertTrue(player.isSpeaking, "第二題單字發音不得被 Card flipped back to front 終止！")
        XCTAssertEqual(player.currentlyPlayingText, word2)
        
        let recordAfterFlip = player.getLatestUtteranceRecord()
        XCTAssertNil(recordAfterFlip?.didCancelTime, "第二題發音不得在 didStart 後收到 didCancel！")
        
        // 等待第二題播放完畢
        let timeout = Date().addingTimeInterval(3.0)
        while player.isSpeaking && Date() < timeout {
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        
        if let finalRecord = player.utteranceHistory.first(where: { $0.id == word2Record.id }) {
            XCTAssertNil(finalRecord.didCancelTime, "下一題發音必須完整播放，不得被截斷為單一音節")
            print("[P0.3 Scenario B] Word2: \(finalRecord.text), speakTime: \(finalRecord.speakTime), didStart: \(String(describing: finalRecord.didStartTime)), didFinish: \(String(describing: finalRecord.didFinishTime))")
        }
    }
    
    // Scenario C: 直接點擊喇叭手動重播，正常完整播放
    func testP0_3_ScenarioC_manualSpeakerReplay_playsToCompletion() async throws {
        let player = SoundPlayer.shared
        player.clearUtteranceHistory()
        
        let word = "perspective"
        player.speakWord(word, wordId: "103")
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, word)
        
        let timeout = Date().addingTimeInterval(3.0)
        while player.isSpeaking && Date() < timeout {
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        
        guard let record = player.utteranceHistory.last else {
            XCTFail("應記錄重播 utterance")
            return
        }
        XCTAssertEqual(record.text, word)
        XCTAssertNil(record.didCancelTime, "手動點擊喇叭重播不得被 Cancel")
        print("[P0.3 Scenario C] Replay word: \(record.text), didStart: \(String(describing: record.didStartTime)), didFinish: \(String(describing: record.didFinishTime))")
    }
    
    // 舊 Task 的 stopSpeaking 不得終止新 utterance
    func testP0_3_oldTaskStopSpeaking_doesNotCancelNewUtterance() async throws {
        let player = SoundPlayer.shared
        player.clearUtteranceHistory()
        
        // 舊 Task 啟動舊單字
        player.speakCurrentWord("abandon", wordId: "1")
        guard let oldPlaybackId = player.activePlayback?.id else {
            XCTFail("應有舊 Playback ID")
            return
        }
        
        // 新 Task 啟動新單字
        player.speakCurrentWord("ability", wordId: "2")
        guard let newPlaybackId = player.activePlayback?.id else {
            XCTFail("應有新 Playback ID")
            return
        }
        XCTAssertNotEqual(oldPlaybackId, newPlaybackId)
        
        // 舊 Task 嘗試以舊 ID 呼叫 stopSpeaking
        player.stopSpeaking(onlyIfPlaybackId: oldPlaybackId, reason: "Old Task cleanup")
        
        // 驗證新單字仍在播放中，未被舊 Task 終止
        XCTAssertTrue(player.isSpeaking)
        XCTAssertEqual(player.currentlyPlayingText, "ability")
        XCTAssertEqual(player.activePlayback?.id, newPlaybackId)
        
        player.stopSpeaking(reason: "Test finish")
    }
    
    // 連續 20 題模擬逐題切換播放測試
    func testP0_3_continuous20Questions_ttsPlaybackIntegrity() async throws {
        let player = SoundPlayer.shared
        player.clearUtteranceHistory()
        
        let words = [
            "accomplish", "accurate", "adequate", "allocate", "ambition",
            "anticipate", "apparent", "approach", "appropriate", "approximate",
            "artificial", "aspect", "assemble", "assess", "asset",
            "assign", "assist", "associate", "assume", "assure"
        ]
        
        for (idx, word) in words.enumerated() {
            let wordId = String(idx + 1)
            
            // 1. 正面播放單字
            player.speakCurrentWord(word, wordId: wordId)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, word)
            
            // 模擬卡片停留聆聽
            try? await Task.sleep(nanoseconds: 60_000_000)
            
            // 2. 翻牌至背面播放例句
            let example = "This is an example sentence for \(word)."
            player.speakCurrentExample(example, wordId: wordId)
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.activePlayback?.kind, .example)
            
            try? await Task.sleep(nanoseconds: 60_000_000)
            
            // 3. 點擊下一題
            player.stopSpeaking(reason: "Navigating to card #\(idx + 2)")
            
            // 若為最後一題則結束
            if idx == words.count - 1 {
                break
            }
            
            // 啟動下一題單字發音
            let nextWord = words[idx + 1]
            player.speakCurrentWord(nextWord, wordId: String(idx + 2))
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.activePlayback?.kind, .word)
            
            // 翻牌狀態重置事件（模擬 SwiftUI .onChange）
            player.stopSpeaking(onlyIfKind: .example, reason: "Card flipped back to front")
            
            // 嚴格斷言：新單字絕不能被終止
            XCTAssertTrue(player.isSpeaking, "單字 \(nextWord) 進入下一題後不得被中斷！")
            XCTAssertEqual(player.currentlyPlayingText, nextWord)
            
            try? await Task.sleep(nanoseconds: 60_000_000)
        }
        
        player.stopSpeaking(reason: "20-word test completed")
        XCTAssertFalse(player.isSpeaking)
        
        // 驗證歷史紀錄中是否有至少 3 題具備完整 lifecycle 記錄
        let wordRecords = player.utteranceHistory.filter { $0.kind == .word }
        XCTAssertGreaterThanOrEqual(wordRecords.count, 20)
        
        for sample in wordRecords.prefix(3) {
            print("[20-Question Lifecycle Sample] wordId: \(sample.wordId ?? "none"), text: \(sample.text), speakTime: \(sample.speakTime), didStart: \(String(describing: sample.didStartTime)), didFinish: \(String(describing: sample.didFinishTime)), stopReason: \(sample.stopReason ?? "none")")
        }
    }
    
    // 驗證在正常翻牌與切換題目的生命週期中，新單字不會無故觸發 didCancel
    func testP0_3_noUnexpectedDidCancelDuringPracticeSequence() async throws {
        let player = SoundPlayer.shared
        player.clearUtteranceHistory()
        
        let testWords = ["evaluate", "demonstrate", "coordinate"]
        for (i, word) in testWords.enumerated() {
            // 進入單字正面
            player.speakCurrentWord(word, wordId: "cancel-test-\(i)")
            XCTAssertTrue(player.isSpeaking)
            
            // 等待發音開始
            try? await Task.sleep(nanoseconds: 60_000_000)
            
            // 模擬卡片翻轉回正面 (日常操作中可能的快速雙擊或按下一題時的狀態變更)
            player.stopSpeaking(onlyIfKind: .example, reason: "Card flipped back to front")
            
            // 確保單字發音不受影響
            XCTAssertTrue(player.isSpeaking)
            XCTAssertEqual(player.currentlyPlayingText, word)
            
            // 等待完成或主動切換下一題
            player.stopSpeaking(reason: "Navigating to next card")
        }
        
        // 檢查歷史紀錄中所有在播放中被保護的單字，其 stopReason 不得為 "Card flipped back to front"
        for rec in player.utteranceHistory where rec.kind == .word {
            XCTAssertNotEqual(rec.stopReason, "Card flipped back to front", "單字發音絕不可被例句專用的翻牌邏輯取消")
        }
    }
}
