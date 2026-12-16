import Foundation
import AVFoundation
import os

@MainActor
public final class SoundPlayer: NSObject, ObservableObject {
    public static let shared = SoundPlayer()
    private let logger = Logger(subsystem: "com.andy.englishcoach", category: "SoundPlayer")
    
    // Persistent synthesizer to prevent audio queue underflow, XPC invalidation, and multi-thread mutex deadlocks
    private var synthesizer = AVSpeechSynthesizer()
    private let defaultEnglishVoice = AVSpeechSynthesisVoice(language: "en-US")
    
    @Published public private(set) var isSpeaking: Bool = false
    @Published public private(set) var currentlyPlayingText: String? = nil
    @Published public private(set) var currentlyPlayingLanguage: String? = nil
    @Published public private(set) var isAudioSessionConfigured: Bool = false
    
    // Active playback tracking
    public struct ActivePlayback: Equatable {
        public let id: UUID
        public let wordId: String?
        public let text: String
        public let kind: PlaybackKind
        
        public enum PlaybackKind: Equatable {
            case word
            case example
            case generic
        }
        
        public init(id: UUID, wordId: String? = nil, text: String, kind: PlaybackKind) {
            self.id = id
            self.wordId = wordId
            self.text = text
            self.kind = kind
        }
    }
    
    // Utterance lifecycle tracking record
    public struct UtteranceRecord: Identifiable, Equatable {
        public let id: UUID
        public let wordId: String?
        public let text: String
        public let kind: ActivePlayback.PlaybackKind
        public let speakTime: Date
        public var didStartTime: Date?
        public var didFinishTime: Date?
        public var didCancelTime: Date?
        public var stopReason: String?
        public var isSpeaking: Bool
        public var isPaused: Bool
        public var audioSessionCategory: String?
        public var audioSessionMode: String?
        public var audioRoute: String?
        public var isOtherAudioPlaying: Bool?
        
        public init(
            id: UUID,
            wordId: String? = nil,
            text: String,
            kind: ActivePlayback.PlaybackKind,
            speakTime: Date = Date(),
            didStartTime: Date? = nil,
            didFinishTime: Date? = nil,
            didCancelTime: Date? = nil,
            stopReason: String? = nil,
            isSpeaking: Bool = true,
            isPaused: Bool = false,
            audioSessionCategory: String? = nil,
            audioSessionMode: String? = nil,
            audioRoute: String? = nil,
            isOtherAudioPlaying: Bool? = nil
        ) {
            self.id = id
            self.wordId = wordId
            self.text = text
            self.kind = kind
            self.speakTime = speakTime
            self.didStartTime = didStartTime
            self.didFinishTime = didFinishTime
            self.didCancelTime = didCancelTime
            self.stopReason = stopReason
            self.isSpeaking = isSpeaking
            self.isPaused = isPaused
            self.audioSessionCategory = audioSessionCategory
            self.audioSessionMode = audioSessionMode
            self.audioRoute = audioRoute
            self.isOtherAudioPlaying = isOtherAudioPlaying
        }
    }
    
    public private(set) var activePlayback: ActivePlayback? = nil
    @Published public private(set) var utteranceHistory: [UtteranceRecord] = []
    public private(set) var currentUtteranceRecord: UtteranceRecord? = nil
    private static let audioSessionQueue = DispatchQueue(label: "com.andy.englishcoach.soundplayer.audiosession", qos: .userInitiated)
    
    private var activeUtteranceCount: Int = 0
    
    public var isSynthesizerBusy: Bool {
        return synthesizer.isSpeaking || isSpeaking || activeUtteranceCount > 0
    }
    
    override private init() {
        super.init()
        synthesizer.delegate = self
        setupAudioSessionObservers()
        ensureAudioSessionActive()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupAudioSessionObservers() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let userInfo = notification.userInfo,
                  let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }
            if type == .began {
                self.stopSpeaking(reason: "AVAudioSession interruption began")
            }
        }
        
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.logger.warning("[SoundPlayer] Media services were reset, rebuilding synthesizer")
            self.rebuildSynthesizerAfterMediaReset()
        }
    }
    
    private func rebuildSynthesizerAfterMediaReset() {
        synthesizer.delegate = nil
        synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = self
        isAudioSessionConfigured = false
        ensureAudioSessionActive()
    }
    
    public func ensureAudioSessionActive(completion: (@MainActor @Sendable () -> Void)? = nil) {
        let currentSession = AVAudioSession.sharedInstance()
        if currentSession.category == .playback && isAudioSessionConfigured {
            completion?()
            return
        }
        
        SoundPlayer.audioSessionQueue.async {
            do {
                let session = AVAudioSession.sharedInstance()
                if session.category != .playback {
                    try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                }
                try session.setActive(true)
            } catch {
                print("SoundPlayer: Failed to activate AVAudioSession asynchronously: \(error.localizedDescription)")
            }
            DispatchQueue.main.async {
                SoundPlayer.shared.isAudioSessionConfigured = true
                completion?()
            }
        }
    }
    
    public static func configureAudioSessionForRecording() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            SoundPlayer.audioSessionQueue.async {
                let audioSession = AVAudioSession.sharedInstance()
                var lastErr: Error? = nil
                for attempt in 1...12 {
                    do {
                        try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothHFP, .duckOthers])
                        try audioSession.setActive(true)
                        DispatchQueue.main.async {
                            SoundPlayer.shared.isAudioSessionConfigured = false
                        }
                        continuation.resume()
                        return
                    } catch {
                        lastErr = error
                        print("[SoundPlayer] configureAudioSessionForRecording attempt \(attempt) failed: \(error)")
                        // Attempt deactivation before retry if failed with CannotInterruptOthers (561015905)
                        try? audioSession.setActive(false, options: .notifyOthersOnDeactivation)
                        Thread.sleep(forTimeInterval: 0.15 * Double(attempt))
                    }
                }
                continuation.resume(throwing: lastErr ?? NSError(domain: "AVAudioSession", code: -1, userInfo: [NSLocalizedDescriptionKey: "Session activation failed"]))
            }
        }
    }
    
    public static func restoreAudioSessionToPlayback() {
        SoundPlayer.audioSessionQueue.async {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                try session.setActive(true)
            } catch {
                print("[SoundPlayer] AVAudioSession restore to playback error: \(error.localizedDescription)")
            }
            DispatchQueue.main.async {
                SoundPlayer.shared.isAudioSessionConfigured = true
            }
        }
    }
    
    public func configureAudioSessionAsync(completion: (@MainActor @Sendable () -> Void)? = nil) {
        ensureAudioSessionActive(completion: completion)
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
    public func speakCurrentWord(_ word: String, wordId: String? = nil) {
        let trimmed = word.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stopSpeaking(reason: "speakCurrentWord: empty word")
            return
        }
        let playId = UUID()
        let playTag = playId.uuidString.prefix(8)
        let wordTag = wordId ?? "none"
        logger.info("[Play: \(playTag)] speakCurrentWord: '\(trimmed)', wordId=\(wordTag)")
        stopSpeaking(reason: "speakCurrentWord: starting new word \(playTag)")
        self.activePlayback = ActivePlayback(id: playId, wordId: wordId, text: trimmed, kind: .word)
        executeSpeak(text: trimmed, language: "en-US", rate: 0.48, playbackId: playId, wordId: wordId)
    }
    
    /// Pronounces current example sentence only when card is flipped to back.
    public func speakCurrentExample(_ sentence: String, wordId: String? = nil) {
        let trimmed = sentence.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stopSpeaking(reason: "speakCurrentExample: empty sentence")
            return
        }
        let playId = UUID()
        let playTag = playId.uuidString.prefix(8)
        let wordTag = wordId ?? "none"
        logger.info("[Play: \(playTag)] speakCurrentExample: '\(trimmed)', wordId=\(wordTag)")
        stopSpeaking(reason: "speakCurrentExample: starting new example \(playTag)")
        self.activePlayback = ActivePlayback(id: playId, wordId: wordId, text: trimmed, kind: .example)
        executeSpeak(text: trimmed, language: "en-US", rate: 0.45, playbackId: playId, wordId: wordId)
    }
    
    /// Backward-compatible method: only pronounces word, does not chain to example.
    public func startLearningSequence(word: String, example: String?, wordId: String? = nil) {
        speakCurrentWord(word, wordId: wordId)
    }
    
    /// Manual word pronunciation.
    public func speakWord(_ word: String, wordId: String? = nil) {
        speakCurrentWord(word, wordId: wordId)
    }
    
    /// Manual sentence pronunciation.
    public func speakSentence(_ sentence: String, wordId: String? = nil) {
        speakCurrentExample(sentence, wordId: wordId)
    }
    
    /// General speak method.
    public func speak(_ text: String, language: String = "en-US", rate: Float = 0.48, wordId: String? = nil) {
        let trimmed = text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            stopSpeaking(reason: "speak: empty text")
            return
        }
        let playId = UUID()
        stopSpeaking(reason: "speak: generic text")
        self.activePlayback = ActivePlayback(id: playId, wordId: wordId, text: trimmed, kind: .generic)
        executeSpeak(text: trimmed, language: language, rate: rate, playbackId: playId, wordId: wordId)
    }
    
    /// Immediately stops all speech, cancels pending playback, and releases audio queue resources.
    public func stopSpeaking(reason: String = "unspecified") {
        let oldPlayTag = self.activePlayback?.id.uuidString.prefix(8) ?? "none"
        let currentText = self.currentlyPlayingText ?? "none"
        logger.info("[SoundPlayer] stopSpeaking called, reason='\(reason)', activePlay=\(oldPlayTag), currentText='\(currentText)'")
        
        if var record = self.currentUtteranceRecord {
            record.stopReason = reason
            self.currentUtteranceRecord = record
            if let idx = self.utteranceHistory.lastIndex(where: { $0.id == record.id }) {
                self.utteranceHistory[idx] = record
            }
        }
        
        self.activePlayback = nil
        synthesizer.stopSpeaking(at: .immediate)
        self.activeUtteranceCount = 0
        
        self.isSpeaking = false
        self.currentlyPlayingText = nil
        self.currentlyPlayingLanguage = nil
    }
    
    /// Targeted stopSpeaking that only stops speech if currently active playback matches the specified kind.
    public func stopSpeaking(onlyIfKind kind: ActivePlayback.PlaybackKind, reason: String = "unspecified") {
        guard let current = activePlayback, current.kind == kind else {
            let activeDesc = activePlayback == nil ? "none" : "\(activePlayback!.kind)"
            logger.info("[SoundPlayer] Ignored stopSpeaking(onlyIfKind: \(String(describing: kind))), active is \(activeDesc) ('\(self.currentlyPlayingText ?? "none")'), reason='\(reason)'")
            return
        }
        stopSpeaking(reason: reason)
    }
    
    /// Targeted stopSpeaking that only stops speech if currently active playback matches the specified ID.
    public func stopSpeaking(onlyIfPlaybackId id: UUID, reason: String = "unspecified") {
        guard let current = activePlayback, current.id == id else {
            let activeTag = self.activePlayback?.id.uuidString.prefix(8) ?? "none"
            logger.info("[SoundPlayer] Ignored stopSpeaking(onlyIfPlaybackId: \(id.uuidString.prefix(8))), active is \(activeTag), reason='\(reason)'")
            return
        }
        stopSpeaking(reason: reason)
    }
    
    /// Targeted stopSpeaking that only stops speech if currently active playback matches the specified wordId.
    public func stopSpeaking(onlyIfWordId wordId: String, reason: String = "unspecified") {
        guard let current = activePlayback, current.wordId == wordId else {
            logger.info("[SoundPlayer] Ignored stopSpeaking(onlyIfWordId: \(wordId)), active is \(self.activePlayback?.wordId ?? "none"), reason='\(reason)'")
            return
        }
        stopSpeaking(reason: reason)
    }
    
    public func clearUtteranceHistory() {
        utteranceHistory.removeAll()
        currentUtteranceRecord = nil
    }
    
    public func getLatestUtteranceRecord() -> UtteranceRecord? {
        return currentUtteranceRecord
    }
    
    private func executeSpeak(text: String, language: String, rate: Float, playbackId: UUID? = nil, wordId: String? = nil) {
        self.isSpeaking = true
        self.currentlyPlayingText = text
        self.currentlyPlayingLanguage = language
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = resolveVoice(for: language)
        utterance.rate = rate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        let playTag = playbackId?.uuidString.prefix(8) ?? "manual"
        let wordTag = wordId ?? "none"
        let now = Date()
        
        let currentSession = AVAudioSession.sharedInstance()
        let catDesc = currentSession.category.rawValue
        let modeDesc = currentSession.mode.rawValue
        let routeDesc = currentSession.currentRoute.outputs.map { $0.portType.rawValue }.joined(separator: ",")
        let otherAudio = currentSession.isOtherAudioPlaying
        
        let record = UtteranceRecord(
            id: playbackId ?? UUID(),
            wordId: wordId,
            text: text,
            kind: self.activePlayback?.kind ?? .generic,
            speakTime: now,
            didStartTime: nil,
            didFinishTime: nil,
            didCancelTime: nil,
            stopReason: nil,
            isSpeaking: true,
            isPaused: self.synthesizer.isPaused,
            audioSessionCategory: catDesc,
            audioSessionMode: modeDesc,
            audioRoute: routeDesc,
            isOtherAudioPlaying: otherAudio
        )
        self.currentUtteranceRecord = record
        self.utteranceHistory.append(record)
        
        logger.info("[Play: \(playTag)] executeSpeak: text='\(text)', wordId=\(wordTag), utteranceId=\(record.id.uuidString), speakTime=\(now), sessionCat=\(catDesc), mode=\(modeDesc), route=\(routeDesc), otherAudio=\(otherAudio)")
        
        if !isAudioSessionConfigured || currentSession.category != .playback {
            ensureAudioSessionActive { [weak self] in
                guard let self = self else { return }
                if let pid = playbackId, self.activePlayback?.id != pid {
                    self.logger.warning("[Play: \(pid.uuidString.prefix(8))] Discarding utterance because playback was cancelled before dispatch")
                    return
                }
                guard self.currentlyPlayingText == text else { return }
                self.logger.info("[Play: \(playTag)] synthesizer.speak after session ready")
                self.activeUtteranceCount += 1
                self.synthesizer.speak(utterance)
            }
        } else {
            if let pid = playbackId, self.activePlayback?.id != pid {
                self.logger.warning("[Play: \(pid.uuidString.prefix(8))] Discarding utterance because playback was cancelled before dispatch")
                return
            }
            guard self.currentlyPlayingText == text else { return }
            self.logger.info("[Play: \(playTag)] synthesizer.speak immediate")
            self.activeUtteranceCount += 1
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
        let now = Date()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            guard synthesizer === self.synthesizer else { return }
            let playTag = self.currentUtteranceRecord?.id.uuidString.prefix(8) ?? "unknown"
            self.logger.info("[Play: \(playTag)] didStart: '\(text)' at \(now)")
            if var record = self.currentUtteranceRecord, record.text == text {
                record.didStartTime = now
                record.isSpeaking = true
                record.isPaused = self.synthesizer.isPaused
                self.currentUtteranceRecord = record
                if let idx = self.utteranceHistory.lastIndex(where: { $0.id == record.id }) {
                    self.utteranceHistory[idx] = record
                }
            }
        }
    }
    
    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let text = utterance.speechString
        let now = Date()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.activeUtteranceCount = max(0, self.activeUtteranceCount - 1)
            guard synthesizer === self.synthesizer else {
                self.logger.warning("[SoundPlayer] Ignored didFinish from old/decommissioned synthesizer for '\(text)'")
                return
            }
            let playTag = self.currentUtteranceRecord?.id.uuidString.prefix(8) ?? "unknown"
            self.logger.info("[Play: \(playTag)] didFinish: '\(text)' at \(now)")
            if var record = self.currentUtteranceRecord, record.text == text {
                record.didFinishTime = now
                record.isSpeaking = false
                record.isPaused = self.synthesizer.isPaused
                self.currentUtteranceRecord = record
                if let idx = self.utteranceHistory.lastIndex(where: { $0.id == record.id }) {
                    self.utteranceHistory[idx] = record
                }
            }
            self.handleSpeechFinished(for: text, from: synthesizer)
        }
    }
    
    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let text = utterance.speechString
        let now = Date()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.activeUtteranceCount = max(0, self.activeUtteranceCount - 1)
            guard synthesizer === self.synthesizer else {
                self.logger.warning("[SoundPlayer] Ignored didCancel from old/decommissioned synthesizer for '\(text)'")
                return
            }
            let playTag = self.currentUtteranceRecord?.id.uuidString.prefix(8) ?? "unknown"
            let reason = self.currentUtteranceRecord?.stopReason ?? "unknown"
            self.logger.info("[Play: \(playTag)] didCancel: '\(text)' at \(now), stopReason='\(reason)'")
            if var record = self.currentUtteranceRecord, record.text == text {
                record.didCancelTime = now
                record.isSpeaking = false
                record.isPaused = self.synthesizer.isPaused
                self.currentUtteranceRecord = record
                if let idx = self.utteranceHistory.lastIndex(where: { $0.id == record.id }) {
                    self.utteranceHistory[idx] = record
                }
            }
            self.handleSpeechCancelled(for: text, from: synthesizer)
        }
    }
}

