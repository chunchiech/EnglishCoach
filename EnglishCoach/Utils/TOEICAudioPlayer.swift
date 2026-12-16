import Foundation
import AVFoundation
import SwiftUI

@MainActor
public final class TOEICAudioPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    public static let shared = TOEICAudioPlayer()
    
    private var synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer? = nil
    
    @Published public private(set) var isPlaying: Bool = false
    @Published public var playbackRate: Float = 1.0 // 0.8x, 1.0x, 1.2x
    @Published public private(set) var currentPlayingId: String? = nil
    
    private let maleVoice = AVSpeechSynthesisVoice(identifier: "com.apple.ttsbundle.Samantha-compact")
        ?? AVSpeechSynthesisVoice(language: "en-US")
    private let femaleVoice = AVSpeechSynthesisVoice(identifier: "com.apple.ttsbundle.Alex-compact")
        ?? AVSpeechSynthesisVoice(language: "en-US")
    
    public override init() {
        super.init()
        synthesizer.delegate = self
        configureAudioSession()
    }
    
    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("TOEICAudioPlayer: audio session error: \(error.localizedDescription)")
        }
    }
    
    public func playAudio(for question: TOEICQuestion) {
        stop()
        currentPlayingId = question.id
        
        // Check if bundled audio file exists
        if let fileName = question.audioFileName,
           let url = Bundle.main.url(forResource: fileName, withExtension: nil) {
            playAudioFile(url: url)
            return
        }
        
        // Otherwise synthesize speech
        playScript(question.audioScript)
    }
    
    public func playGroupAudio(for group: TOEICQuestionGroup) {
        stop()
        currentPlayingId = group.id
        
        if let fileName = group.audioFileName,
           let url = Bundle.main.url(forResource: fileName, withExtension: nil) {
            playAudioFile(url: url)
            return
        }
        
        playScript(group.script)
    }
    
    public func playScript(_ script: String) {
        stop()
        isPlaying = true
        
        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            isPlaying = false
            return
        }
        
        // Handle dialogue lines if Man: / Woman: present (Part 3)
        let lines = trimmed.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        
        for line in lines {
            let utterance = AVSpeechUtterance(string: line)
            let baseRate: Float = AVSpeechUtteranceDefaultSpeechRate
            utterance.rate = baseRate * (playbackRate == 0.8 ? 0.85 : (playbackRate == 1.2 ? 1.15 : 1.0))
            utterance.pitchMultiplier = 1.0
            utterance.preUtteranceDelay = 0.2
            utterance.postUtteranceDelay = 0.35
            
            if line.hasPrefix("Man:") || line.hasPrefix("(A)") || line.hasPrefix("(C)") {
                utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            } else if line.hasPrefix("Woman:") || line.hasPrefix("(B)") || line.hasPrefix("(D)") {
                utterance.voice = AVSpeechSynthesisVoice(language: "en-GB") ?? AVSpeechSynthesisVoice(language: "en-US")
            } else {
                utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            }
            synthesizer.speak(utterance)
        }
    }
    
    private func playAudioFile(url: URL) {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.enableRate = true
            audioPlayer?.rate = playbackRate
            audioPlayer?.play()
            isPlaying = true
        } catch {
            print("TOEICAudioPlayer: Error playing audio file: \(error.localizedDescription)")
            isPlaying = false
        }
    }
    
    public func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        if let player = audioPlayer, player.isPlaying {
            player.stop()
        }
        audioPlayer = nil
        isPlaying = false
        currentPlayingId = nil
    }
    
    public func setSpeed(_ speed: Float) {
        playbackRate = speed
        if let player = audioPlayer {
            player.rate = speed
        }
    }
    
    // MARK: - AVSpeechSynthesizerDelegate
    
    public nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if !synthesizer.isSpeaking {
                self.isPlaying = false
                self.currentPlayingId = nil
            }
        }
    }
    
    public nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isPlaying = false
            self.currentPlayingId = nil
        }
    }
}
