import XCTest
@testable import EnglishCoach

@MainActor
final class TOEICListeningPhase2AudioTests: XCTestCase {
    
    private var sut: TOEICListeningAudioPlayer!
    private var bank: TOEICListeningBank!
    
    override func setUp() {
        super.setUp()
        sut = TOEICListeningAudioPlayer.shared
        sut.isAudioHardwareEnabled = false
        sut.isDebounceEnabled = false
        sut.stop()
        sut.playbackSpeed = 1.0
        bank = TOEICListeningBank.shared
    }
    
    override func tearDown() {
        sut.stop()
        sut.isAudioHardwareEnabled = true
        sut.isDebounceEnabled = true
        super.tearDown()
    }
    
    // MARK: - 1. Test 5-Level Playback Speed Mapping
    func test1_fiveLevelSpeedMappingAccuracy() {
        let speeds: [Float] = [0.5, 0.75, 1.0, 1.25, 1.5]
        var previousRate: Float = 0.0
        
        for speed in speeds {
            let rate = TOEICListeningAudioPlayer.utteranceRate(for: speed)
            
            // Verify strictly bounded in AVSpeechUtterance allowed range (0.0 < rate < 1.0)
            XCTAssertGreaterThan(rate, 0.25, "0.5x 語速不得過慢導致語音斷裂發音失真")
            XCTAssertLessThan(rate, 0.70, "1.5x 語速不得過快導致語音無法辨識")
            
            // Verify monotonic increase
            XCTAssertGreaterThan(rate, previousRate, "語速映射必須隨設定倍數嚴格單調遞增")
            previousRate = rate
        }
        
        // Exact calibrated check
        XCTAssertEqual(TOEICListeningAudioPlayer.utteranceRate(for: 0.5), 0.36, accuracy: 0.001)
        XCTAssertEqual(TOEICListeningAudioPlayer.utteranceRate(for: 0.75), 0.43, accuracy: 0.001)
        XCTAssertEqual(TOEICListeningAudioPlayer.utteranceRate(for: 1.0), 0.50, accuracy: 0.001)
        XCTAssertEqual(TOEICListeningAudioPlayer.utteranceRate(for: 1.25), 0.57, accuracy: 0.001)
        XCTAssertEqual(TOEICListeningAudioPlayer.utteranceRate(for: 1.5), 0.64, accuracy: 0.001)
    }
    
    // MARK: - 2. Test Playback State Machine (Play, Pause, Resume, Stop)
    func test2_playbackStateMachine() {
        guard let material = bank.getMaterials(for: .part1).first else {
            XCTFail("Part 1 教材應存在")
            return
        }
        
        XCTAssertEqual(sut.status, .idle)
        XCTAssertFalse(sut.isPlaying)
        XCTAssertFalse(sut.isPaused)
        
        // Play
        sut.play(material: material, startIndex: 0)
        XCTAssertTrue(sut.isPlaying)
        XCTAssertFalse(sut.isPaused)
        XCTAssertEqual(sut.status, .playing)
        XCTAssertEqual(sut.currentMaterial?.id, material.id)
        XCTAssertEqual(sut.currentSentenceIndex, 0)
        XCTAssertEqual(sut.currentSentence?.id, material.sentences.first?.id)
        
        // Pause
        sut.pause()
        XCTAssertFalse(sut.isPlaying)
        XCTAssertTrue(sut.isPaused)
        XCTAssertEqual(sut.status, .paused)
        
        // Resume
        sut.resume()
        XCTAssertTrue(sut.isPlaying)
        XCTAssertFalse(sut.isPaused)
        XCTAssertEqual(sut.status, .playing)
        
        // Stop
        sut.stop()
        XCTAssertFalse(sut.isPlaying)
        XCTAssertFalse(sut.isPaused)
        XCTAssertEqual(sut.status, .idle)
    }
    
    // MARK: - 3. Test Replay Functionality
    func test3_replayFromBeginning() {
        guard let material = bank.getMaterials(for: .part2).first else {
            XCTFail("Part 2 教材應存在")
            return
        }
        
        // Start from sentence 2
        sut.play(material: material, startIndex: 2)
        XCTAssertEqual(sut.currentSentenceIndex, 2)
        
        // Call Replay
        sut.replay()
        XCTAssertEqual(sut.currentSentenceIndex, 0, "Replay 必須重置為第 0 句開始朗讀")
        XCTAssertTrue(sut.isPlaying)
        XCTAssertEqual(sut.status, .playing)
    }
    
    // MARK: - 4. Test Material Switching (Previous & Next)
    func test4_materialSwitching() {
        let p1Materials = bank.getMaterials(for: .part1)
        XCTAssertGreaterThanOrEqual(p1Materials.count, 2)
        
        let first = p1Materials[0]
        let second = p1Materials[1]
        
        var switchedToId: String? = nil
        sut.onMaterialSwitched = { _, newMat in
            switchedToId = newMat.id
        }
        
        sut.play(material: first)
        XCTAssertEqual(sut.currentMaterial?.id, first.id)
        
        // Play Next
        sut.playNextMaterial(in: p1Materials)
        XCTAssertEqual(sut.currentMaterial?.id, second.id, "下一段應切換至 index 1")
        XCTAssertEqual(switchedToId, second.id)
        XCTAssertEqual(sut.currentSentenceIndex, 0, "切換教材必須從第 0 句開始")
        
        // Play Previous
        sut.playPreviousMaterial(in: p1Materials)
        XCTAssertEqual(sut.currentMaterial?.id, first.id, "上一段應切換回 index 0")
    }
    
    // MARK: - 5. Test Part 3 Multi-turn Speaker Voice Resolution
    func test5_part3SpeakerVoiceDifferentiation() {
        let maleVoice = sut.resolveVoice(for: "男聲", part: .part3)
        let femaleVoice = sut.resolveVoice(for: "女聲", part: .part3)
        let defaultVoice = sut.resolveVoice(for: nil, part: .part1)
        
        XCTAssertFalse(maleVoice.language.isEmpty)
        XCTAssertFalse(femaleVoice.language.isEmpty)
        XCTAssertFalse(defaultVoice.language.isEmpty)
        
        // English language prefix
        XCTAssertTrue(maleVoice.language.hasPrefix("en"))
        XCTAssertTrue(femaleVoice.language.hasPrefix("en"))
    }
    
    // MARK: - 6. Test Long Talk (Part 4) Integrity
    func test6_part4LongTalkIntegrity() {
        guard let part4 = bank.getMaterials(for: .part4).first else {
            XCTFail("Part 4 教材應存在")
            return
        }
        
        XCTAssertGreaterThanOrEqual(part4.sentences.count, 3, "Part 4 長篇獨白應切分為多個句子")
        sut.play(material: part4, startIndex: 0)
        XCTAssertEqual(sut.currentMaterial?.id, part4.id)
        XCTAssertTrue(sut.isPlaying)
        XCTAssertEqual(sut.currentSentence?.englishText, part4.sentences[0].englishText)
        
        // Play sentence in the middle
        sut.playSentence(at: 2)
        XCTAssertEqual(sut.currentSentenceIndex, 2)
        XCTAssertEqual(sut.currentSentence?.englishText, part4.sentences[2].englishText)
    }
    
    // MARK: - 7. Test Debounce Against Rapid Consecutive Clicks
    func test7_rapidConsecutiveClicksProtection() {
        guard let mat = bank.getMaterials(for: .part1).first else { return }
        
        sut.isDebounceEnabled = true
        sut.play(material: mat)
        
        // Initial state is playing
        XCTAssertTrue(sut.isPlaying)
        
        // Rapid togglePlayPause calls in 0ms (simulating button bounce)
        sut.togglePlayPause() // First toggle succeeds -> pauses
        XCTAssertTrue(sut.isPaused)
        
        // Second rapid toggle in 0ms should be debounced and discarded
        sut.togglePlayPause()
        XCTAssertTrue(sut.isPaused, "極短時間內的連續重複點擊應被防抖機制攔截，防止快速頻繁切換導致狀態錯亂")
    }
}
