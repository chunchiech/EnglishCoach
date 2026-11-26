import Foundation
import AVFoundation
import os

@MainActor
public final class SoundPlayer: NSObject, ObservableObject {
    public static let shared = SoundPlayer()
    private let logger = Logger(subsystem: "com.andy.englishcoach", category: "SoundPlayer")
    
    // Mutable synthesizer so stopSpeaking can cleanly re-instantiate and purge aborted AudioQueue buffers
    private var synthesizer = AVSpeechSynthesizer()
    private let defaultEnglishVoice = AVSpeechSynthesisVoice(language: "en-US")
    
    @Published public private(set) var isSpeaking: Bool = false
    @Published public private(set) var currentlyPlayingText: String? = nil
    @Published public private(set) var currentlyPlayingLanguage: String? = nil
    @Published public private(set) var isAudioSessionConfigured: Bool = false
    
    // Active playback tracking
    public struct ActivePlayback: Equatable {
        public let id: UUID
        public let text: String
        public let kind: PlaybackKind
        
        public enum PlaybackKind: Equatable {
            case word
            case example
            case generic
        }
    }
    
    public private(set) var activePlayback: ActivePlayback? = nil
    private static let audioSessionQueue = DispatchQueue(label: "com.andy.englishcoach.soundplayer.audiosession", qos: .userInitiated)
    
    override private init() {
        super.init()
        synthesizer.delegate = self
        configureAudioSessionAsync()
    }
    
    public func configureAudioSessionAsync(completion: (@MainActor @Sendable () -> Void)? = nil) {
        SoundPlayer.audioSessionQueue.async {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                try session.setActive(true, options: .notifyOthersOnDeactivation)
            } catch {
                print("SoundPlayer: Failed to configure AVAudioSession asynchronously: \(error.localizedDescription)")
            }
            Task { @MainActor in
                SoundPlayer.shared.isAudioSessionConfigured = true
                completion?()
            }
        }
    }
    
    public func resolveVoice(for languageCode: String) -> AVSpeechSynthesisVoice? {
        if languageCode == "zh-TW" || languageCode.hasPrefix("zh-Hant") {
            return AVSpeechSynthesisVoice(language: "zh-TW")
                ?? AVSpeechSynthesisVoice(language: "zh-HK")
                ?? AVSpeechSynthesisVoice(language: "zh-CN")
        } else if languageCode.hasPrefix("zh") {
            return AVSpeechSynthesisVoice(language: "zh-CN")
                ?? AVSpeechSynthesisVoice(language: "zh-TW")
        } else if languageCode.hasPrefix("ja") {
            return AVSpeechSynthesisVoice(language: "ja-JP")
        } else if languageCode.hasPrefix("ko") {
            return AVSpeechSynthesisVoice(language: "ko-KR")
        } else {
            return AVSpeechSynthesisVoice(language: "en-US")
                ?? AVSpeechSynthesisVoice(language: "en-GB")
                ?? defaultEnglishVoice
        }
    }
    
    /// Pronounces current vocabulary word only. Stops when finished; does NOT auto-chain to example.
    public func speakCurrentWord(_ word: String) {
        let trimmed = word.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stopSpeaking(reason: "speakCurrentWord: empty word")
            return
        }
        let playId = UUID()
        let playTag = playId.uuidString.prefix(8)
        logger.info("[Play: \(playTag)] speakCurrentWord: '\(trimmed)'")
        stopSpeaking(reason: "speakCurrentWord: starting new word \(playTag)")
        self.activePlayback = ActivePlayback(id: playId, text: trimmed, kind: .word)
        executeSpeak(text: trimmed, language: "en-US", rate: 0.48, playbackId: playId)
    }
    
    /// Pronounces current example sentence only when card is flipped to back.
    public func speakCurrentExample(_ sentence: String) {
        let trimmed = sentence.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stopSpeaking(reason: "speakCurrentExample: empty sentence")
            return
        }
        let playId = UUID()
        let playTag = playId.uuidString.prefix(8)
        logger.info("[Play: \(playTag)] speakCurrentExample: '\(trimmed)'")
        stopSpeaking(reason: "speakCurrentExample: starting new example \(playTag)")
        self.activePlayback = ActivePlayback(id: playId, text: trimmed, kind: .example)
        executeSpeak(text: trimmed, language: "en-US", rate: 0.45, playbackId: playId)
    }
    
    /// Backward-compatible method: only pronounces word, does not chain to example.
    public func startLearningSequence(word: String, example: String?) {
        speakCurrentWord(word)
    }
    
    /// Manual word pronunciation.
    public func speakWord(_ word: String) {
        speakCurrentWord(word)
    }
    
    /// Manual sentence pronunciation.
    public func speakSentence(_ sentence: String) {
        speakCurrentExample(sentence)
    }
    
    /// General speak method.
    public func speak(_ text: String, language: String = "en-US", rate: Float = 0.48) {
        let trimmed = text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stopSpeaking(reason: "speak: empty text")
            return
        }
        let playId = UUID()
        stopSpeaking(reason: "speak: generic text")
        self.activePlayback = ActivePlayback(id: playId, text: trimmed, kind: .generic)
        executeSpeak(text: trimmed, language: language, rate: rate, playbackId: playId)
    }
    
    /// Immediately stops all speech, cancels pending sequence, and purges audio queue buffer.
    public func stopSpeaking(reason: String = "unspecified") {
        let oldPlayTag = self.activePlayback?.id.uuidString.prefix(8) ?? "none"
        logger.info("[SoundPlayer] stopSpeaking called, reason='\(reason)', activePlay=\(oldPlayTag)")
        self.activePlayback = nil
        
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        // Re-instantiate synthesizer to purge aborted AudioQueue buffers and eliminate audio crackle
        resetSynthesizer()
        
        self.isSpeaking = false
        self.currentlyPlayingText = nil
        self.currentlyPlayingLanguage = nil
    }
    
    private func resetSynthesizer() {
        synthesizer.delegate = nil
        synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = self
    }
    
    private func executeSpeak(text: String, language: String, rate: Float, playbackId: UUID? = nil) {
        self.isSpeaking = true
        self.currentlyPlayingText = text
        self.currentlyPlayingLanguage = language
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = resolveVoice(for: language)
        utterance.rate = rate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        let playTag = playbackId?.uuidString.prefix(8) ?? "manual"
        logger.info("[Play: \(playTag)] executeSpeak: text='\(text)', length=\(text.count), utteranceString='\(utterance.speechString)'")
        
        if !isAudioSessionConfigured {
            configureAudioSessionAsync { [weak self] in
                guard let self = self else { return }
                if let pid = playbackId, self.activePlayback?.id != pid {
                    self.logger.warning("[Play: \(pid.uuidString.prefix(8))] Discarding utterance because playback was cancelled during audio session setup")
                    return
                }
                guard self.currentlyPlayingText == text else { return }
                self.logger.info("[Play: \(playTag)] synthesizer.speak (after session configuration)")
                self.synthesizer.speak(utterance)
            }
        } else {
            logger.info("[Play: \(playTag)] synthesizer.speak immediate")
            synthesizer.speak(utterance)
        }
    }
    
    // MARK: - Internal Playback Lifecycle Handlers (Directly Testable)
    
    internal func handleSpeechFinished(for text: String, from synthesizer: AVSpeechSynthesizer? = nil) {
        if let synth = synthesizer, synth !== self.synthesizer {
            logger.warning("[SoundPlayer] Discarding handleSpeechFinished from decommissioned synthesizer for '\(text)'")
            return
        }
        
        logger.info("[SoundPlayer] handleSpeechFinished: '\(text)'")
        
        // When speech finishes, simply reset playing state. No auto-chaining to example!
        if currentlyPlayingText == text {
            self.isSpeaking = false
            self.currentlyPlayingText = nil
            self.currentlyPlayingLanguage = nil
            self.activePlayback = nil
        }
    }
    
    internal func handleSpeechCancelled(for text: String, from synthesizer: AVSpeechSynthesizer? = nil) {
        if let synth = synthesizer, synth !== self.synthesizer {
            logger.warning("[SoundPlayer] Discarding handleSpeechCancelled from decommissioned synthesizer for '\(text)'")
            return
        }
        logger.info("[SoundPlayer] handleSpeechCancelled: '\(text)'")
        if currentlyPlayingText == text {
            self.isSpeaking = false
            self.currentlyPlayingText = nil
            self.currentlyPlayingLanguage = nil
        }
        self.activePlayback = nil
    }
}

// MARK: - AVSpeechSynthesizerDelegate
extension SoundPlayer: AVSpeechSynthesizerDelegate {
    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let text = utterance.speechString
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            guard synthesizer === self.synthesizer else { return }
            self.logger.info("[SoundPlayer] didStart: '\(text)'")
        }
    }
    
    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let text = utterance.speechString
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            guard synthesizer === self.synthesizer else {
                self.logger.warning("[SoundPlayer] Ignored didFinish from old/decommissioned synthesizer for '\(text)'")
                return
            }
            self.handleSpeechFinished(for: text, from: synthesizer)
        }
    }
    
    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let text = utterance.speechString
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            guard synthesizer === self.synthesizer else {
                self.logger.warning("[SoundPlayer] Ignored didCancel from old/decommissioned synthesizer for '\(text)'")
                return
            }
            self.handleSpeechCancelled(for: text, from: synthesizer)
        }
    }
}

