import Foundation
import AVFoundation
import Combine
import UIKit

// MARK: - Playback State Enum

public enum TOEICPlaybackStatus: String, Equatable {
    case idle = "準備就緒"
    case playing = "播放中"
    case paused = "已暫停"
    case finished = "播放完畢"
}

// MARK: - TOEIC Listening Audio Player (純學習音訊播放控制器)

@MainActor
public final class TOEICListeningAudioPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    public static let shared = TOEICListeningAudioPlayer()
    
    // Synthesizer
    private var synthesizer = AVSpeechSynthesizer()
    
    // Playback State
    @Published public private(set) var status: TOEICPlaybackStatus = .idle
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var isPaused: Bool = false
    @Published public private(set) var currentMaterial: TOEICListeningMaterial? = nil
    @Published public private(set) var currentSentenceIndex: Int = 0 {
        didSet {
            activeSentenceIndex = currentSentenceIndex
        }
    }
    @Published public private(set) var activeSentenceIndex: Int = 0
    @Published public private(set) var currentSentence: TOEICListeningSentence? = nil
    @Published public private(set) var hasFinishedCurrentMaterial: Bool = false
    
    // 5-Level Playback Speed: 0.5x, 0.75x, 1.0x, 1.25x, 1.5x (Default: 1.0x)
    @Published public var playbackSpeed: Float = 1.0 {
        didSet {
            guard oldValue != playbackSpeed else { return }
            handleSpeedChanged()
        }
    }
    
    // Preferred Voice Language: "en-US" (default) or "en-GB"
    @Published public var preferredVoiceLanguage: String = "en-US"
    
    // Debounce & Concurrency Protection
    private var currentSessionID: UUID = UUID()
    private var lastActionTime: TimeInterval = 0
    private let actionDebounceInterval: TimeInterval = 0.15
    public var isDebounceEnabled: Bool = true
    public var isAudioHardwareEnabled: Bool = true
    
    // Phase 3 Handshake Callbacks
    public var onSentenceStarted: ((_ sentence: TOEICListeningSentence, _ index: Int) -> Void)?
    public var onSentenceFinished: ((_ sentence: TOEICListeningSentence, _ index: Int) -> Void)?
    public var onMaterialFinished: ((_ material: TOEICListeningMaterial) -> Void)?
    public var onMaterialSwitched: ((_ oldMaterial: TOEICListeningMaterial?, _ newMaterial: TOEICListeningMaterial) -> Void)?
    
    public override init() {
        super.init()
        synthesizer.delegate = self
        configureAudioSession()
        setupNotificationObservers()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Audio Session Management
    
    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("TOEICListeningAudioPlayer: Audio session configuration error: \(error.localizedDescription)")
        }
    }
    
    private func setupNotificationObservers() {
        // Handle audio interruptions (e.g. Phone call, alarm)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
        
        // Handle app entering background
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }
    
    @objc private func handleAudioInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }
        
        let action = { [weak self] in
            guard let self = self else { return }
            switch type {
            case .began:
                if self.isPlaying {
                    self.pause()
                }
            case .ended:
                if let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt {
                    let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                    if options.contains(.shouldResume) && self.isPaused {
                        self.resume()
                    }
                }
            @unknown default:
                break
            }
        }
        
        if Thread.isMainThread {
            action()
        } else {
            DispatchQueue.main.async(execute: action)
        }
    }
    
    @objc private func handleAppDidEnterBackground() {
        // Audio session category is .playback, so it can continue, but keep session cleanly active
        do {
            try AVAudioSession.sharedInstance().setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("TOEICListeningAudioPlayer: Background audio session refresh error: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Natural Speed Mapping (AVSpeechUtterance rate)
    
    /// Maps 0.5x ~ 1.5x speeds to perception-aligned AVSpeechUtterance rates.
    ///
    /// Explanation:
    /// Apple's AVSpeechUtteranceDefaultSpeechRate is 0.5 (~175 words/min).
    /// Raw multipliers (like 0.5 * 0.5 = 0.25) cause unnatural phonetic slurring.
    /// Raw multipliers on high end (like 0.5 * 1.5 = 0.75) exceed 300 words/min and become unintelligible.
    /// We use a smooth perceptual curve preserving natural formant frequencies:
    /// - 0.50x -> rate 0.36 (~120 words/min, crystal-clear slow study)
    /// - 0.75x -> rate 0.43 (~145 words/min, comfortable learner pace)
    /// - 1.00x -> rate 0.50 (~175 words/min, standard TOEIC tempo)
    /// - 1.25x -> rate 0.57 (~210 words/min, fast challenge drill)
    /// - 1.50x -> rate 0.64 (~245 words/min, high-speed auditory drill)
    public static func utteranceRate(for speed: Float) -> Float {
        let base = AVSpeechUtteranceDefaultSpeechRate // 0.5
        if speed < 0.6 {
            return base * 0.72 // 0.36
        } else if speed < 0.88 {
            return base * 0.86 // 0.43
        } else if speed < 1.12 {
            return base * 1.00 // 0.50
        } else if speed < 1.38 {
            return base * 1.14 // 0.57
        } else {
            return base * 1.28 // 0.64
        }
    }
    
    // MARK: - Voice Resolution (US / UK & Role-based)
    
    public func resolveVoice(for speaker: String?, part: TOEICListeningPart) -> AVSpeechSynthesisVoice {
        if preferredVoiceLanguage == "en-GB" {
            return AVSpeechSynthesisVoice(language: "en-GB") ?? AVSpeechSynthesisVoice(language: "en-US")!
        }
        
        // Multi-speaker distinction in Part 3 Conversations
        if part == .part3, let speaker = speaker {
            let lower = speaker.lowercased()
            if speaker == "男聲" || lower == "man" || lower.hasPrefix("man") {
                // Primary Male voice
                if let v = AVSpeechSynthesisVoice(identifier: "com.apple.voice.compact.en-US.Alex") {
                    return v
                }
                if let v = AVSpeechSynthesisVoice(identifier: "com.apple.eloquence.en-US.Eddy") {
                    return v
                }
                return AVSpeechSynthesisVoice(language: "en-US")!
            } else if speaker == "女聲" || lower == "woman" || lower.hasPrefix("woman") {
                // Secondary/Female voice (or British voice for clear timbre differentiation)
                if let v = AVSpeechSynthesisVoice(identifier: "com.apple.voice.compact.en-US.Samantha") {
                    return v
                }
                if let v = AVSpeechSynthesisVoice(language: "en-GB") {
                    return v
                }
                return AVSpeechSynthesisVoice(language: "en-US")!
            }
        }
        
        // Default standard American English
        return AVSpeechSynthesisVoice(language: "en-US") ?? AVSpeechSynthesisVoice(language: "en-GB")!
    }
    
    // MARK: - Playback Control
    
    /// Loads and plays a material from sentence 0.
    public func play(material: TOEICListeningMaterial, startIndex: Int = 0) {
        let oldMaterial = currentMaterial
        let isSwitching = oldMaterial?.id != material.id
        
        stopInternal(purgeBuffers: true)
        
        self.currentMaterial = material
        self.currentSentenceIndex = max(0, min(startIndex, max(0, material.sentences.count - 1)))
        self.currentSentence = material.sentences.indices.contains(currentSentenceIndex) ? material.sentences[currentSentenceIndex] : nil
        self.hasFinishedCurrentMaterial = false
        self.status = .playing
        self.isPlaying = true
        self.isPaused = false
        
        if isSwitching {
            onMaterialSwitched?(oldMaterial, material)
        }
        
        speakCurrentSentence()
    }
    
    /// Toggles play and pause.
    public func togglePlayPause() {
        guard isActionAllowed() else { return }
        
        if isPlaying {
            pause()
        } else if isPaused {
            resume()
        } else if let mat = currentMaterial {
            play(material: mat, startIndex: currentSentenceIndex)
        }
    }
    
    /// Pauses current playback.
    public func pause() {
        guard isPlaying else { return }
        
        if synthesizer.isSpeaking {
            synthesizer.pauseSpeaking(at: .word)
        }
        self.isPlaying = false
        self.isPaused = true
        self.status = .paused
    }
    
    /// Resumes playback.
    public func resume() {
        guard isPaused else { return }
        
        if synthesizer.isPaused {
            synthesizer.continueSpeaking()
            self.isPlaying = true
            self.isPaused = false
            self.status = .playing
        } else {
            // Synthesizer state was disrupted; speak from current sentence
            self.isPlaying = true
            self.isPaused = false
            self.status = .playing
            speakCurrentSentence()
        }
    }
    
    /// Replays the current material from the beginning (sentence 0).
    public func replay() {
        guard let mat = currentMaterial else { return }
        
        stopInternal(purgeBuffers: true)
        play(material: mat, startIndex: 0)
    }
    
    /// Plays a specific sentence directly (user tap).
    public func playSentence(at index: Int) {
        guard let mat = currentMaterial, mat.sentences.indices.contains(index) else { return }
        
        stopInternal(purgeBuffers: true)
        self.currentSentenceIndex = index
        self.currentSentence = mat.sentences[index]
        self.hasFinishedCurrentMaterial = false
        self.status = .playing
        self.isPlaying = true
        self.isPaused = false
        
        speakCurrentSentence()
    }
    
    /// Stops all speech immediately and resets state.
    public func stop() {
        stopInternal(purgeBuffers: true)
        self.isPlaying = false
        self.isPaused = false
        self.status = .idle
    }
    
    /// Navigates to and plays the previous material in the given list.
    public func playPreviousMaterial(in materials: [TOEICListeningMaterial]) {
        guard let current = currentMaterial,
              let currentIndex = materials.firstIndex(where: { $0.id == current.id }) else { return }
        
        if currentIndex > 0 {
            let prevMaterial = materials[currentIndex - 1]
            play(material: prevMaterial, startIndex: 0)
        } else if let last = materials.last {
            play(material: last, startIndex: 0)
        }
    }
    
    /// Navigates to and plays the next material in the given list.
    public func playNextMaterial(in materials: [TOEICListeningMaterial]) {
        guard let current = currentMaterial,
              let currentIndex = materials.firstIndex(where: { $0.id == current.id }) else { return }
        
        if currentIndex + 1 < materials.count {
            let nextMaterial = materials[currentIndex + 1]
            play(material: nextMaterial, startIndex: 0)
        } else if let first = materials.first {
            play(material: first, startIndex: 0)
        }
    }
    
    public func setSpeed(_ speed: Float) {
        self.playbackSpeed = speed
    }
    
    // MARK: - Internal Engine
    
    private func speakCurrentSentence() {
        guard let mat = currentMaterial,
              mat.sentences.indices.contains(currentSentenceIndex) else {
            handleMaterialFinished()
            return
        }
        
        let sentence = mat.sentences[currentSentenceIndex]
        self.currentSentence = sentence
        
        // Prepare Speech Utterance
        let utterance = AVSpeechUtterance(string: sentence.englishText)
        utterance.rate = Self.utteranceRate(for: playbackSpeed)
        utterance.pitchMultiplier = 1.0
        utterance.voice = resolveVoice(for: sentence.speaker, part: mat.part)
        
        // Pacing & Delays by Part
        switch mat.part {
        case .part1:
            utterance.preUtteranceDelay = 0.15
            utterance.postUtteranceDelay = 0.65 // Absorbing gap between options
        case .part2:
            utterance.preUtteranceDelay = 0.10
            utterance.postUtteranceDelay = (currentSentenceIndex == 0) ? 0.85 : 0.60
        case .part3:
            utterance.preUtteranceDelay = 0.10
            utterance.postUtteranceDelay = 0.35 // Natural conversational cadence
        case .part4:
            utterance.preUtteranceDelay = 0.05
            utterance.postUtteranceDelay = 0.28 // Sentence break in speech
        }
        
        onSentenceStarted?(sentence, currentSentenceIndex)
        
        // Speak
        if isAudioHardwareEnabled {
            synthesizer.speak(utterance)
        }
    }
    
    private func handleSpeedChanged() {
        guard isPlaying, let mat = currentMaterial else { return }
        // Seamlessly apply new speed to current sentence without losing position
        let savedIndex = currentSentenceIndex
        stopInternal(purgeBuffers: true)
        self.currentMaterial = mat
        self.currentSentenceIndex = savedIndex
        self.status = .playing
        self.isPlaying = true
        self.isPaused = false
        speakCurrentSentence()
    }
    
    private func stopInternal(purgeBuffers: Bool) {
        currentSessionID = UUID()
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
    
    private func handleMaterialFinished() {
        self.isPlaying = false
        self.isPaused = false
        self.status = .finished
        self.hasFinishedCurrentMaterial = true
        if let mat = currentMaterial {
            onMaterialFinished?(mat)
        }
    }
    
    private func isActionAllowed() -> Bool {
        guard isDebounceEnabled else { return true }
        let now = Date().timeIntervalSince1970
        guard now - lastActionTime >= actionDebounceInterval else {
            return false // Reject rapid click flood
        }
        lastActionTime = now
        return true
    }
    
    // MARK: - Sentence Progression Engine
    
    /// Advances playback to the next sentence or completes the material.
    public func advanceToNextSentenceOrFinish() {
        guard isPlaying, let mat = currentMaterial else { return }
        
        if let sentence = currentSentence {
            onSentenceFinished?(sentence, currentSentenceIndex)
        }
        
        if currentSentenceIndex + 1 < mat.sentences.count {
            currentSentenceIndex += 1
            speakCurrentSentence()
        } else {
            handleMaterialFinished()
        }
    }
    
    /// Simulates utterance completion for testing and headless verification.
    public func simulateSentenceFinished() {
        advanceToNextSentenceOrFinish()
    }
    
    // MARK: - AVSpeechSynthesizerDelegate
    
    public nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            guard self.isPlaying else { return }
            self.advanceToNextSentenceOrFinish()
        }
    }
    
    public nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        // Cancelled due to user stop or sentence skip; no-op
    }
}
