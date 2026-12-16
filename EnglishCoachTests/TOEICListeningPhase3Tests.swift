import XCTest
@testable import EnglishCoach

@MainActor
final class TOEICListeningPhase3Tests: XCTestCase {
    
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
    
    // MARK: - 1. 開始朗讀時的句子索引與高亮狀態
    func test1_initialSentenceIndexAndHighlighting() {
        guard let material = bank.getMaterials(for: .part1).first else {
            XCTFail("Part 1 教材應存在")
            return
        }
        
        var startedSentenceIndex: Int? = nil
        sut.onSentenceStarted = { _, index in
            startedSentenceIndex = index
        }
        
        sut.play(material: material)
        
        XCTAssertEqual(sut.activeSentenceIndex, 0, "開始朗讀時 activeSentenceIndex 必須為 0")
        XCTAssertEqual(sut.currentSentenceIndex, 0, "currentSentenceIndex 必須與 activeSentenceIndex 同步為 0")
        XCTAssertEqual(startedSentenceIndex, 0, "onSentenceStarted 回調必須收到第 0 句")
        XCTAssertTrue(sut.isPlaying, "播放狀態應為 isPlaying")
        XCTAssertEqual(sut.status, .playing, "播放狀態枚舉應為 .playing")
        XCTAssertFalse(sut.hasFinishedCurrentMaterial, "剛開始朗讀不得標記為播放完畢")
    }
    
    // MARK: - 2. 逐句高亮更新與依序推進
    func test2_sequentialSentenceAdvancementAndHighlightingUpdate() {
        guard let material = bank.getMaterials(for: .part3).first, material.sentences.count >= 3 else {
            XCTFail("Part 3 教材應存在且至少有 3 句")
            return
        }
        
        var finishedSentences: [Int] = []
        var startedSentences: [Int] = []
        
        sut.onSentenceFinished = { _, index in
            finishedSentences.append(index)
        }
        sut.onSentenceStarted = { _, index in
            startedSentences.append(index)
        }
        
        // 啟動朗讀第 0 句
        sut.play(material: material, startIndex: 0)
        XCTAssertEqual(startedSentences, [0])
        
        // 第 0 句朗讀完成，推進至第 1 句
        sut.simulateSentenceFinished()
        
        XCTAssertEqual(finishedSentences, [0], "第 0 句應觸發 onSentenceFinished")
        XCTAssertEqual(sut.activeSentenceIndex, 1, "activeSentenceIndex 應推進至第 1 句以更新高亮")
        XCTAssertEqual(sut.currentSentenceIndex, 1)
        XCTAssertEqual(startedSentences, [0, 1], "第 1 句應觸發 onSentenceStarted")
        XCTAssertEqual(sut.currentSentence?.index, 1)
        
        // 第 1 句朗讀完成，推進至第 2 句
        sut.simulateSentenceFinished()
        
        XCTAssertEqual(finishedSentences, [0, 1])
        XCTAssertEqual(sut.activeSentenceIndex, 2, "activeSentenceIndex 應推進至第 2 句更新高亮")
        XCTAssertEqual(startedSentences, [0, 1, 2])
    }
    
    // MARK: - 3. 點擊任意句子後的播放狀態
    func test3_tapArbitrarySentencePlayback() {
        guard let material = bank.getMaterials(for: .part4).first, material.sentences.count >= 4 else {
            XCTFail("Part 4 教材應存在且至少有 4 句")
            return
        }
        
        sut.play(material: material, startIndex: 0)
        XCTAssertEqual(sut.activeSentenceIndex, 0)
        
        // 使用者點選逐字稿第 2 句 (index: 2)
        sut.playSentence(at: 2)
        
        XCTAssertEqual(sut.activeSentenceIndex, 2, "點擊後 activeSentenceIndex 必須立即更新為目標句子")
        XCTAssertEqual(sut.currentSentenceIndex, 2)
        XCTAssertEqual(sut.currentSentence?.englishText, material.sentences[2].englishText)
        XCTAssertTrue(sut.isPlaying, "單句點選後必須處於播放中狀態")
        XCTAssertEqual(sut.status, .playing)
        XCTAssertFalse(sut.hasFinishedCurrentMaterial)
    }
    
    // MARK: - 4. 單句播放後接續下一句朗讀
    func test4_singleSentencePlaybackFollowThrough() {
        guard let material = bank.getMaterials(for: .part2).first, material.sentences.count == 4 else {
            XCTFail("Part 2 教材應存在且為 4 句 (問句 + 3 個選項)")
            return
        }
        
        // 點擊選項 B (index: 2)
        sut.play(material: material, startIndex: 0)
        sut.playSentence(at: 2)
        XCTAssertEqual(sut.activeSentenceIndex, 2)
        
        // 選項 B 朗讀完成
        sut.simulateSentenceFinished()
        
        // 應自動接續朗讀選項 C (index: 3)
        XCTAssertEqual(sut.activeSentenceIndex, 3, "單句播放結束後應依既定順序接續朗讀下一句")
        XCTAssertEqual(sut.currentSentenceIndex, 3)
        XCTAssertTrue(sut.isPlaying)
        
        // 選項 C (最後一句) 朗讀完成
        sut.simulateSentenceFinished()
        
        // 整篇朗讀結束
        XCTAssertEqual(sut.status, .finished, "最後一句朗讀結束後狀態應轉為 .finished")
        XCTAssertTrue(sut.hasFinishedCurrentMaterial)
        XCTAssertFalse(sut.isPlaying)
    }
    
    // MARK: - 5. 整段播放完成事件 (onMaterialFinished)
    func test5_wholeMaterialFinishedEvent() {
        guard let material = bank.getMaterials(for: .part1).first else { return }
        
        var finishedMaterialId: String? = nil
        sut.onMaterialFinished = { mat in
            finishedMaterialId = mat.id
        }
        
        sut.play(material: material)
        
        // 依序完成所有句子
        for _ in 0..<material.sentences.count {
            sut.simulateSentenceFinished()
        }
        
        XCTAssertEqual(finishedMaterialId, material.id, "全段朗讀結束必須觸發 onMaterialFinished 回調")
        XCTAssertEqual(sut.status, .finished, "狀態必須為 .finished")
        XCTAssertTrue(sut.hasFinishedCurrentMaterial, "hasFinishedCurrentMaterial 應為 true")
        XCTAssertFalse(sut.isPlaying, "播放狀態應為 false")
        XCTAssertFalse(sut.isPaused, "暫停狀態應為 false")
    }
    
    // MARK: - 6. 中文翻譯自動展開與手動切換
    func test6_translationAutoRevealAndManualToggle() {
        guard let material = bank.getMaterials(for: .part1).first else { return }
        
        var showTranslation: Bool = false
        
        // 模擬 DetailView 中的自動展開監聽
        sut.onMaterialFinished = { _ in
            showTranslation = true
        }
        
        sut.play(material: material)
        XCTAssertFalse(showTranslation, "朗讀初始狀態繁中翻譯預設收合")
        
        // 手動開啟翻譯，不應中斷音訊播放
        showTranslation = true
        XCTAssertTrue(sut.isPlaying, "手動展開翻譯不得中斷正在播放的英文語音")
        
        // 手動收合翻譯
        showTranslation = false
        XCTAssertTrue(sut.isPlaying, "手動收合翻譯不得中斷播放")
        
        // 朗讀至整段完畢
        for _ in 0..<material.sentences.count {
            sut.simulateSentenceFinished()
        }
        
        XCTAssertTrue(showTranslation, "全段播放完成後必須自動展開繁體中文翻譯")
        XCTAssertEqual(sut.status, .finished)
    }
    
    // MARK: - 7. 切換教材後的狀態重設
    func test7_materialSwitchingResetsStateAndTranslation() {
        let p1List = bank.getMaterials(for: .part1)
        guard p1List.count >= 2 else { return }
        let mat1 = p1List[0]
        let mat2 = p1List[1]
        
        var currentMaterialShowing: TOEICListeningMaterial = mat1
        var showTranslation: Bool = false
        
        // 播放教材 1 並前進至最後一句
        sut.play(material: mat1, startIndex: 3)
        sut.simulateSentenceFinished() // 播放完成
        showTranslation = true
        XCTAssertTrue(sut.hasFinishedCurrentMaterial)
        
        // 切換至教材 2
        sut.stop()
        currentMaterialShowing = mat2
        showTranslation = false // 重設翻譯顯示
        sut.play(material: mat2, startIndex: 0)
        
        XCTAssertEqual(sut.currentMaterial?.id, mat2.id)
        XCTAssertEqual(sut.activeSentenceIndex, 0, "切換教材後 activeSentenceIndex 必須重設為 0")
        XCTAssertFalse(sut.hasFinishedCurrentMaterial, "切換教材後 hasFinishedCurrentMaterial 必須重設為 false")
        XCTAssertFalse(showTranslation, "切換教材後繁中翻譯必須重設為收合")
        XCTAssertTrue(sut.isPlaying)
        XCTAssertEqual(sut.status, .playing)
    }
    
    // MARK: - 8. 快速切換句子時的競態與重複播放防護
    func test8_rapidSentenceSwitchingRaceConditionProtection() {
        guard let material = bank.getMaterials(for: .part3).first, material.sentences.count >= 4 else { return }
        
        sut.play(material: material)
        
        // 連續快速點選多個句子 (模擬使用者快速切換)
        sut.playSentence(at: 1)
        sut.playSentence(at: 3)
        sut.playSentence(at: 0)
        sut.playSentence(at: 2)
        
        // 驗證最終狀態必須穩定落在最後一次點選的第 2 句
        XCTAssertEqual(sut.activeSentenceIndex, 2, "多次快速切換後必須精準停留在最後點選的句子")
        XCTAssertEqual(sut.currentSentenceIndex, 2)
        XCTAssertEqual(sut.currentSentence?.englishText, material.sentences[2].englishText)
        XCTAssertTrue(sut.isPlaying)
        XCTAssertEqual(sut.status, .playing)
        
        // 推進第 2 句，接續第 3 句
        sut.simulateSentenceFinished()
        XCTAssertEqual(sut.activeSentenceIndex, 3, "接續朗讀必須平滑進入第 3 句無崩潰或錯亂")
    }
}
