import Foundation
import Speech
import AVFoundation

public enum SpeechPermissionStatus: Equatable {
    case notDetermined
    case authorized
    case denied
    case restricted
}

public enum SpeechRecognitionError: LocalizedError, Equatable {
    case microphonePermissionDenied
    case speechPermissionDenied
    case consentNotGranted
    case recognizerUnavailable(locale: String)
    case audioEngineError(String)
    case noSpeechDetected
    case audioInterrupted
    case unknown(String)
    
    public var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied:
            return "麥克風權限已被拒絕。請至「設定」開啟麥克風權限以使用語音翻譯。"
        case .speechPermissionDenied:
            return "語音辨識權限已被拒絕。請至「設定」開啟語音辨識權限。"
        case .consentNotGranted:
            return "尚未同意語音與即時翻譯隱私處理說明，無法啟動麥克風錄音。"
        case .recognizerUnavailable(let locale):
            return "目前語系 (\(locale)) 的語音辨識服務暫時不可用，請檢查系統設定或連線。"
        case .audioEngineError(let reason):
            return "音訊引擎啟動失敗：\(reason)"
        case .noSpeechDetected:
            return "未偵測到清晰聲音，請靠近麥克風再試一次。"
        case .audioInterrupted:
            return "錄音因系統音訊中斷（如來電或切換）而終止。"
        case .unknown(let msg):
            return "語音辨識發生未預期錯誤：\(msg)"
        }
    }
}

@MainActor
public protocol SpeechRecognitionServiceProtocol: AnyObject {
    var isRecording: Bool { get }
    var transcript: String { get }
    var soundLevel: Float { get }
    var permissionStatus: SpeechPermissionStatus { get }
    
    func checkPermissionStatus() -> SpeechPermissionStatus
    func requestPermissions() async -> Bool
    func startRecording(locale: Locale) async throws
    func stopRecording() -> String
    func cancelRecording()
}

@MainActor
public final class SpeechRecognizerManager: NSObject, ObservableObject, SpeechRecognitionServiceProtocol {
    public static let shared = SpeechRecognizerManager()
    
    // Published UI States
    @Published public private(set) var isRecording: Bool = false
    @Published public private(set) var transcript: String = ""
    @Published public private(set) var soundLevel: Float = 0.0
    @Published public private(set) var permissionStatus: SpeechPermissionStatus = .notDetermined
    @Published public var errorMessage: String? = nil
    
    // Audio & Speech Components
    private let audioEngine = AVAudioEngine()
    private var isTapInstalled: Bool = false
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    
    // Silence detection timer
    private var silenceTimer: Task<Void, Never>? = nil
    private var lastSpokenTime: Date = Date()
    private let silenceTimeoutSeconds: TimeInterval = 5.0
    
    // Testing Hooks to simulate permission states for unit tests & verification
    public var simulatedRecordPermission: AVAudioSession.RecordPermission? = nil
    public var simulatedSpeechAuthStatus: SFSpeechRecognizerAuthorizationStatus? = nil
    
    public override init() {
        super.init()
        self.permissionStatus = checkPermissionStatus()
        setupInterruptionObserver()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        silenceTimer?.cancel()
    }
    
    // MARK: - Permissions
    
    public func resetPermissionsForTesting() {
        simulatedRecordPermission = nil
        simulatedSpeechAuthStatus = nil
        self.permissionStatus = checkPermissionStatus()
        self.errorMessage = nil
    }
    
    public func checkPermissionStatus() -> SpeechPermissionStatus {
        if let simMic = simulatedRecordPermission, let simSpeech = simulatedSpeechAuthStatus {
            if simSpeech == .authorized && simMic == .granted {
                return .authorized
            } else if simSpeech == .denied || simMic == .denied {
                return .denied
            } else if simSpeech == .restricted {
                return .restricted
            } else {
                return .notDetermined
            }
        } else if let simMic = simulatedRecordPermission {
            if simMic == .denied { return .denied }
            if simMic == .undetermined { return .notDetermined }
        } else if let simSpeech = simulatedSpeechAuthStatus {
            if simSpeech == .denied { return .denied }
            if simSpeech == .restricted { return .restricted }
            if simSpeech == .notDetermined { return .notDetermined }
        }
        
        #if targetEnvironment(simulator)
        return .authorized
        #else
        let speechAuth = SFSpeechRecognizer.authorizationStatus()
        let micAuth = AVAudioSession.sharedInstance().recordPermission
        
        if speechAuth == .authorized && micAuth == .granted {
            return .authorized
        } else if speechAuth == .denied || micAuth == .denied {
            return .denied
        } else if speechAuth == .restricted {
            return .restricted
        } else {
            return .notDetermined
        }
        #endif
    }
    
    public func requestPermissions() async -> Bool {
        // Handle simulated permission hooks for testing
        if let simMic = simulatedRecordPermission {
            guard simMic == .granted else {
                self.permissionStatus = .denied
                self.errorMessage = SpeechRecognitionError.microphonePermissionDenied.localizedDescription
                return false
            }
        }
        if let simSpeech = simulatedSpeechAuthStatus {
            guard simSpeech == .authorized else {
                self.permissionStatus = .denied
                self.errorMessage = SpeechRecognitionError.speechPermissionDenied.localizedDescription
                return false
            }
            self.permissionStatus = .authorized
            self.errorMessage = nil
            return true
        }
        
        #if targetEnvironment(simulator)
        self.permissionStatus = .authorized
        self.errorMessage = nil
        return true
        #else
        // 1. Microphone Permission
        let micGranted = await withCheckedContinuation { continuation in
            if #available(iOS 17.0, *) {
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            } else {
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        }
        guard micGranted else {
            self.permissionStatus = .denied
            self.errorMessage = SpeechRecognitionError.microphonePermissionDenied.localizedDescription
            return false
        }
        
        // 2. Speech Recognition Permission
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        
        switch speechStatus {
        case .authorized:
            self.permissionStatus = .authorized
            self.errorMessage = nil
            return true
        case .denied:
            self.permissionStatus = .denied
            self.errorMessage = SpeechRecognitionError.speechPermissionDenied.localizedDescription
            return false
        case .restricted:
            self.permissionStatus = .restricted
            self.errorMessage = SpeechRecognitionError.speechPermissionDenied.localizedDescription
            return false
        case .notDetermined:
            self.permissionStatus = .notDetermined
            return false
        @unknown default:
            self.permissionStatus = .notDetermined
            return false
        }
        #endif
    }
    
    // MARK: - Recording Operations
    
    public func startRecording(locale: Locale) async throws {
        // 0. Ensure affirmative privacy consent has been granted
        guard TranslationPrivacyManager.shared.isConsentGranted else {
            let error = SpeechRecognitionError.consentNotGranted
            self.errorMessage = error.localizedDescription
            throw error
        }
        
        // 1. Ensure permissions
        if checkPermissionStatus() != .authorized {
            let granted = await requestPermissions()
            guard granted else {
                let mic = simulatedRecordPermission ?? AVAudioSession.sharedInstance().recordPermission
                let speech = simulatedSpeechAuthStatus ?? SFSpeechRecognizer.authorizationStatus()
                if mic == .denied {
                    throw SpeechRecognitionError.microphonePermissionDenied
                } else if speech == .denied || speech == .restricted {
                    throw SpeechRecognitionError.speechPermissionDenied
                }
                throw SpeechRecognitionError.microphonePermissionDenied
            }
        }
        
        // 2. Stop any existing playback or active recording safely
        if SoundPlayer.shared.isSynthesizerBusy {
            SoundPlayer.shared.stopSpeaking(reason: "startRecording invoked")
            for _ in 1...10 {
                if !SoundPlayer.shared.isSynthesizerBusy { break }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        } else {
            SoundPlayer.shared.stopSpeaking(reason: "startRecording cleanup")
        }
        stopActiveRecordingResources()
        
        #if targetEnvironment(simulator)
        // Simulator does not provide functional audio input tap hardware.
        // Provide simulated speech recognition so that UI recording and translation flow can be verified.
        self.transcript = ""
        self.isRecording = true
        self.errorMessage = nil
        self.lastSpokenTime = Date()
        
        let sampleText = locale.identifier.hasPrefix("zh")
            ? "早安，請問最近的火車站站在哪裡？"
            : "Good morning, where is the nearest train station?"
            
        Task { [weak self] in
            for level in [0.25, 0.65, 0.9, 0.45, 0.2] {
                guard let self = self, self.isRecording else { break }
                await MainActor.run {
                    self.soundLevel = Float(level)
                }
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            guard let self = self, self.isRecording else { return }
            await MainActor.run {
                self.transcript = sampleText
                self.soundLevel = 0.0
            }
        }
        return
        #else
        // 3. Initialize Speech Recognizer with specified Locale
        let recognizer = SFSpeechRecognizer(locale: locale)
        guard let recognizer = recognizer, recognizer.isAvailable else {
            let error = SpeechRecognitionError.recognizerUnavailable(locale: locale.identifier)
            self.errorMessage = error.localizedDescription
            throw error
        }
        self.speechRecognizer = recognizer
        
        // 4. Configure Audio Session via serialized audioSessionQueue to prevent multi-thread contention
        do {
            try await SoundPlayer.configureAudioSessionForRecording()
        } catch {
            let err = SpeechRecognitionError.audioEngineError("無法設定音訊會話: \(error.localizedDescription)")
            self.errorMessage = err.localizedDescription
            throw err
        }
        
        // 5. Build recognition request & audio engine
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // Prefer on-device recognition if available
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.recognitionRequest = request
        
        let inputNode = audioEngine.inputNode
        if isTapInstalled {
            inputNode.removeTap(onBus: 0)
            isTapInstalled = false
        }
        audioEngine.stop()
        audioEngine.reset()
        
        var recordingFormat = inputNode.outputFormat(forBus: 0)
        
        // Settle hardware format if queried during audio route transition
        if recordingFormat.sampleRate == 0 || recordingFormat.channelCount == 0 {
            for _ in 1...6 {
                try? await Task.sleep(nanoseconds: 30_000_000)
                recordingFormat = inputNode.outputFormat(forBus: 0)
                if recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0 {
                    break
                }
            }
        }
        
        guard recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0 else {
            let error = SpeechRecognitionError.audioEngineError("無法取得有效的音訊輸入格式")
            self.errorMessage = error.localizedDescription
            throw error
        }
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] (buffer: AVAudioPCMBuffer, _: AVAudioTime) in
            // Guard against empty or zero-byte buffers from hardware/route changes to prevent AVAudioBuffer.mm assertion crash
            guard buffer.frameLength > 0,
                  buffer.floatChannelData != nil,
                  buffer.audioBufferList.pointee.mBuffers.mDataByteSize > 0 else {
                return
            }
            request.append(buffer)
            self?.calculateAudioLevel(from: buffer)
        }
        self.isTapInstalled = true
        
        // 6. Start audio engine
        do {
            audioEngine.prepare()
            try audioEngine.start()
        } catch {
            if isTapInstalled {
                inputNode.removeTap(onBus: 0)
                isTapInstalled = false
            }
            audioEngine.stop()
            audioEngine.reset()
            let err = SpeechRecognitionError.audioEngineError("無法啟動 AudioEngine: \(error.localizedDescription)")
            self.errorMessage = err.localizedDescription
            throw err
        }
        
        // 7. Start recognition task
        self.transcript = ""
        self.isRecording = true
        self.errorMessage = nil
        self.lastSpokenTime = Date()
        
        startSilenceDetection()
        
        self.recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    if !text.isEmpty {
                        self.transcript = text
                        self.lastSpokenTime = Date()
                    }
                    if result.isFinal {
                        _ = self.stopRecording()
                    }
                }
                
                if let error = error {
                    // Ignore normal cancellation errors
                    let nsError = error as NSError
                    if nsError.domain == "kAFAssistantErrorDomain" && (nsError.code == 216 || nsError.code == 209) {
                        return
                    }
                    if self.isRecording {
                        self.errorMessage = error.localizedDescription
                        self.stopRecording()
                    }
                }
            }
        }
        #endif
    }
    
    private func stopActiveRecordingResources() {
        silenceTimer?.cancel()
        silenceTimer = nil
        
        if isTapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            isTapInstalled = false
        }
        audioEngine.stop()
        audioEngine.reset()
        
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        recognitionTask?.cancel()
        recognitionTask = nil
        
        isRecording = false
        soundLevel = 0.0
    }
    
    @discardableResult
    public func stopRecording() -> String {
        stopActiveRecordingResources()
        SoundPlayer.restoreAudioSessionToPlayback()
        return transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    public func cancelRecording() {
        stopActiveRecordingResources()
        transcript = ""
        SoundPlayer.restoreAudioSessionToPlayback()
    }
    
    // MARK: - Silence Detection
    
    private func startSilenceDetection() {
        silenceTimer?.cancel()
        silenceTimer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000) // check every 1s
                guard let self = self else { return }
                
                if self.isRecording {
                    let elapsed = Date().timeIntervalSince(self.lastSpokenTime)
                    if elapsed >= self.silenceTimeoutSeconds {
                        // If user hasn't spoken for 5s, stop recording automatically
                        _ = self.stopRecording()
                        break
                    }
                } else {
                    break
                }
            }
        }
    }
    
    // MARK: - Audio Level Metering
    
    private func calculateAudioLevel(from buffer: AVAudioPCMBuffer) {
        guard buffer.frameLength > 0 else { return }
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0 else { return }
        let channelDataArray = Array(UnsafeBufferPointer(start: channelData, count: frameCount))
        
        var sum: Float = 0
        for sample in channelDataArray {
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(frameCount))
        guard rms.isFinite else { return }
        // Normalize between 0.0 and 1.0
        let level = min(1.0, max(0.0, rms * 5.0))
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isRecording else { return }
            self.soundLevel = level
        }
    }
    
    // MARK: - Audio Interruption
    
    private func setupInterruptionObserver() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            DispatchQueue.main.async { [weak self] in
                guard let self = self,
                      let userInfo = notification.userInfo,
                      let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                      let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
                    return
                }
                
                if type == .began && self.isRecording {
                    self.cancelRecording()
                    self.errorMessage = SpeechRecognitionError.audioInterrupted.localizedDescription
                }
            }
        }
    }
}
