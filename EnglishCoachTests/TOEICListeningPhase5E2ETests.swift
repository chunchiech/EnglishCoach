import XCTest
import UIKit
import AVFoundation
@testable import EnglishCoach

@MainActor
final class TOEICListeningPhase5E2ETests: XCTestCase {
    
    private var sutPlayer: TOEICListeningAudioPlayer!
    private var sutUsage: TOEICListeningUsageManager!
    private var quotaManager: DailyRewardQuotaManager!
    private var bank: TOEICListeningBank!
    private var mockDefaults: UserDefaults!
    
    override func setUp() {
        super.setUp()
        mockDefaults = UserDefaults(suiteName: "TOEICListeningPhase5E2ETests")!
        mockDefaults.removePersistentDomain(forName: "TOEICListeningPhase5E2ETests")
        
        quotaManager = DailyRewardQuotaManager.shared
        quotaManager.setUserDefaultsForTesting(mockDefaults)
        quotaManager.resetForTesting(claimedType: nil, date: nil)
        
        sutPlayer = TOEICListeningAudioPlayer.shared
        sutPlayer.isAudioHardwareEnabled = false
        sutPlayer.isDebounceEnabled = false
        sutPlayer.stop()
        sutPlayer.playbackSpeed = 1.0
        
        sutUsage = TOEICListeningUsageManager(
            userDefaults: mockDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        
        bank = TOEICListeningBank.shared
    }
    
    override func tearDown() {
        sutPlayer.stop()
        sutPlayer.isAudioHardwareEnabled = true
        sutPlayer.isDebounceEnabled = true
        quotaManager.resetForTesting(claimedType: nil, date: nil)
        mockDefaults.removePersistentDomain(forName: "TOEICListeningPhase5E2ETests")
        super.tearDown()
    }
    
    // MARK: - A. Part 1–4 教材端到端完整性驗收
    
    func testA1_allPart1MaterialsHaveValidImagesAndTranscripts() {
        let p1Materials = bank.getMaterials(for: .part1)
        XCTAssertEqual(p1Materials.count, 25, "Part 1 應具備 25 段標準教材")
        
        for material in p1Materials {
            XCTAssertFalse(material.id.isEmpty)
            XCTAssertEqual(material.part, .part1)
            XCTAssertNotNil(material.imageName, "Part 1 教材必須包含圖片資源名稱")
            
            // 驗證圖片資源存在於 Assets
            if let imgName = material.imageName {
                let img = UIImage(named: imgName)
                XCTAssertNotNil(img, "圖片資產 \(imgName) 必須能在 Bundle 正常讀取")
            }
            
            // 驗證描述句 (A, B, C, D)
            XCTAssertEqual(material.sentences.count, 4, "Part 1 應有 4 個描述句選項")
            for (index, sentence) in material.sentences.enumerated() {
                XCTAssertEqual(sentence.index, index)
                XCTAssertFalse(sentence.englishText.isEmpty, "英文描述不可為空")
                XCTAssertFalse(sentence.chineseTranslation.isEmpty, "繁中翻譯不可為空")
            }
            XCTAssertNotNil(material.keyClue)
        }
    }
    
    func testA2_part2QuestionAndResponseSequencing() {
        let p2Materials = bank.getMaterials(for: .part2)
        XCTAssertEqual(p2Materials.count, 25, "Part 2 應具備 25 段問答教材")
        
        for material in p2Materials {
            XCTAssertFalse(material.id.isEmpty)
            XCTAssertEqual(material.part, .part2)
            XCTAssertEqual(material.sentences.count, 4, "Part 2 應包含 1 問句 + 3 回應選項")
            
            // 第 0 句為問句
            XCTAssertEqual(material.sentences[0].index, 0)
            XCTAssertFalse(material.sentences[0].englishText.isEmpty)
            
            // 1~3 句為應答
            for i in 1...3 {
                XCTAssertEqual(material.sentences[i].index, i)
                XCTAssertFalse(material.sentences[i].englishText.isEmpty)
                XCTAssertFalse(material.sentences[i].chineseTranslation.isEmpty)
            }
        }
    }
    
    func testA3_part3DialogueSpeakersAndOrder() {
        let p3Materials = bank.getMaterials(for: .part3)
        XCTAssertEqual(p3Materials.count, 9, "Part 3 應具備 9 組完整商務對話")
        
        for material in p3Materials {
            XCTAssertFalse(material.id.isEmpty)
            XCTAssertEqual(material.part, .part3)
            XCTAssertGreaterThanOrEqual(material.sentences.count, 3, "Part 3 每組對話至少有 3 輪發言")
            
            // 驗證角色標籤
            let speakers = Set(material.sentences.compactMap { $0.speaker })
            XCTAssertGreaterThanOrEqual(speakers.count, 2, "Part 3 對話應涵蓋至少 2 位不同對話角色")
        }
    }
    
    func testA4_part4MonologuesIntegrity() {
        let p4Materials = bank.getMaterials(for: .part4)
        XCTAssertEqual(p4Materials.count, 9, "Part 4 應具備 9 組簡短廣播與獨白")
        
        for material in p4Materials {
            XCTAssertFalse(material.id.isEmpty)
            XCTAssertEqual(material.part, .part4)
            XCTAssertGreaterThanOrEqual(material.sentences.count, 3, "Part 4 獨白應具備多個朗讀句子")
            XCTAssertFalse(material.fullTranslation.isEmpty, "Part 4 必須具備完整繁中翻譯講稿")
        }
    }
    
    // MARK: - B. 語音播放與控制矩陣端到端驗收
    
    func testB1_fullAudioLifecycleAndSpeedMatrix() {
        guard let material = bank.getMaterials(for: .part1).first else { return }
        
        sutPlayer.play(material: material)
        XCTAssertTrue(sutPlayer.isPlaying)
        XCTAssertEqual(sutPlayer.status, .playing)
        
        // 變換 5 種語速，驗證不中斷當前教材且保留進度
        for speed: Float in [0.5, 0.75, 1.0, 1.25, 1.5] {
            sutPlayer.setSpeed(speed)
            XCTAssertEqual(sutPlayer.playbackSpeed, speed)
            XCTAssertTrue(sutPlayer.isPlaying, "語速切換後應繼續保持播放中")
            XCTAssertEqual(sutPlayer.status, .playing)
        }
        
        // 暫停與繼續
        sutPlayer.pause()
        XCTAssertTrue(sutPlayer.isPaused)
        XCTAssertFalse(sutPlayer.isPlaying)
        
        sutPlayer.resume()
        XCTAssertTrue(sutPlayer.isPlaying)
        
        // 從頭重播
        sutPlayer.simulateSentenceFinished()
        XCTAssertEqual(sutPlayer.activeSentenceIndex, 1)
        sutPlayer.replay()
        XCTAssertEqual(sutPlayer.activeSentenceIndex, 0, "重播必須重回第 0 句")
        XCTAssertTrue(sutPlayer.isPlaying)
    }
    
    func testB2_jumpToSentenceAndSequentialCompletion() {
        guard let material = bank.getMaterials(for: .part4).first, material.sentences.count >= 4 else { return }
        
        sutPlayer.play(material: material)
        
        // 點選跳至第 2 句
        sutPlayer.playSentence(at: 2)
        XCTAssertEqual(sutPlayer.activeSentenceIndex, 2)
        XCTAssertTrue(sutPlayer.isPlaying)
        
        // 模擬第 2 句完畢，應接續第 3 句
        sutPlayer.simulateSentenceFinished()
        XCTAssertEqual(sutPlayer.activeSentenceIndex, 3)
        XCTAssertTrue(sutPlayer.isPlaying)
    }
    
    // MARK: - C. 每日免費額度端到端持久化與跨日驗收
    
    func testC1_dailyQuotaEndToEndPersistenceAndRollover() {
        let calendar = Calendar.current
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 10
        comps.day = 29
        comps.timeZone = DailyRewardQuotaManager.taipeiTimeZone
        let day1 = calendar.date(from: comps)!
        
        sutUsage.dateProvider = { day1 }
        sutUsage.checkAndResetDailyIfNeeded(on: day1)
        
        // Day 1: 解鎖 p1_01
        XCTAssertTrue(sutUsage.canAccess(materialId: "p1_01"))
        XCTAssertTrue(sutUsage.unlockMaterial(materialId: "p1_01"))
        XCTAssertEqual(sutUsage.remainingFreeCount, 0)
        XCTAssertEqual(sutUsage.todayUsedCount, 1)
        
        // 模擬 App 重啟：新建 UsageManager 載入相同 UserDefaults
        let restartedUsage = TOEICListeningUsageManager(
            userDefaults: mockDefaults,
            dateProvider: { day1 },
            isPremiumProvider: { false }
        )
        XCTAssertEqual(restartedUsage.remainingFreeCount, 0, "重啟後當日剩餘額度必須維持 0")
        XCTAssertTrue(restartedUsage.isMaterialUnlocked("p1_01"), "重啟後已解鎖教材必須保持解鎖")
        
        // 嘗試進入未解鎖的 p1_02 應被阻擋
        XCTAssertFalse(restartedUsage.canAccess(materialId: "p1_02"))
        XCTAssertFalse(restartedUsage.unlockMaterial(materialId: "p1_02"))
        
        // 模擬跨日至 Day 2
        comps.day = 30
        let day2 = calendar.date(from: comps)!
        restartedUsage.dateProvider = { day2 }
        restartedUsage.checkAndResetDailyIfNeeded(on: day2)
        
        // 驗證 Day 2 免費額度自動恢復為 1
        XCTAssertEqual(restartedUsage.remainingFreeCount, 1, "跨日後 Asia/Taipei 免費額度必須恢復為 1")
        XCTAssertTrue(restartedUsage.isMaterialUnlocked("p1_01"), "昨日已解鎖教材永久保留資格")
        
        // Day 2 解鎖 p1_02
        XCTAssertTrue(restartedUsage.unlockMaterial(materialId: "p1_02"))
        XCTAssertTrue(restartedUsage.isMaterialUnlocked("p1_02"))
        XCTAssertEqual(restartedUsage.remainingFreeCount, 0)
    }
    
    // MARK: - D. 共用獎勵廣告跨功能互斥與防重複驗收
    
    func testD1_crossFeatureDailyAdMutualExclusionE2E() {
        // 場景 1: 先領取單字 Combo 獎勵
        let comboClaimed = quotaManager.claimDailyReward(
            type: .combo,
            sessionID: "sess-combo-1",
            isPremium: false
        ) { true }
        XCTAssertTrue(comboClaimed)
        
        // Phase 9: 聽力模組開放自願多次觀看廣告
        XCTAssertTrue(sutUsage.canClaimRewardedAd(), "Phase 9 聽力模組開放自願觀看廣告")
        let listeningClaimed1 = sutUsage.grantBonusListeningMaterial(sessionID: "sess-listening-1")
        XCTAssertTrue(listeningClaimed1)
        XCTAssertEqual(sutUsage.bonusQuota, 1)
        
        // 場景 2: 聽力重複 Session 嚴格防重放
        let duplicateListening = sutUsage.grantBonusListeningMaterial(sessionID: "sess-listening-1")
        XCTAssertFalse(duplicateListening, "聽力同一 Session ID 不可重複領取")
        XCTAssertEqual(sutUsage.bonusQuota, 1)
        
        // 場景 3: 第二次不同 Session 聽力廣告可自願累加
        let listeningClaimed2 = sutUsage.grantBonusListeningMaterial(sessionID: "sess-listening-2")
        XCTAssertTrue(listeningClaimed2)
        XCTAssertEqual(sutUsage.bonusQuota, 2)
        
        // 重複 Session ID 攔截
        let duplicateListening2 = sutUsage.grantBonusListeningMaterial(sessionID: "sess-listening-2")
        XCTAssertFalse(duplicateListening2, "重複 Session ID 必須拒絕")
    }
    
    // MARK: - E. Premium 權益升級與降級狀態切換驗收
    
    func testE1_premiumEntitlementTransitionE2E() {
        var isPremiumState = false
        let dynamicUsage = TOEICListeningUsageManager(
            userDefaults: mockDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { isPremiumState }
        )
        
        // 免費用戶解鎖 1 段後額度用完
        dynamicUsage.unlockMaterial(materialId: "p1_01")
        XCTAssertFalse(dynamicUsage.canAccess(materialId: "p1_02"))
        
        // 使用者於 StoreKit 2 成功購買訂閱 (isPremium 變更為 true)
        isPremiumState = true
        NotificationCenter.default.post(name: .dailyRewardQuotaDidChange, object: nil)
        
        // 立即解鎖所有教材無限暢聽
        XCTAssertTrue(dynamicUsage.canAccess(materialId: "p1_02"))
        XCTAssertTrue(dynamicUsage.canAccess(materialId: "p3_g01"))
        XCTAssertTrue(dynamicUsage.canAccess(materialId: "p4_g09"))
        XCTAssertEqual(dynamicUsage.remainingFreeCount, Int.max)
        XCTAssertFalse(dynamicUsage.canClaimRewardedAd(), "Premium 無需觀看獎勵廣告")
    }
    
    // MARK: - F. 音訊中斷（電話、背景、頁面關閉）驗收
    
    func testF1_audioInterruptionAndDetailDismissal() {
        guard let material = bank.getMaterials(for: .part1).first else { return }
        
        sutPlayer.play(material: material)
        XCTAssertTrue(sutPlayer.isPlaying)
        
        // 模擬電話打入中斷 (.began)
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue]
        )
        XCTAssertTrue(sutPlayer.isPaused, "音訊中斷開始時播放器必須自動暫停")
        
        // 模擬電話掛斷中斷結束並指示恢復 (.ended + shouldResume)
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [
                AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue,
                AVAudioSessionInterruptionOptionKey: AVAudioSession.InterruptionOptions.shouldResume.rawValue
            ]
        )
        XCTAssertTrue(sutPlayer.isPlaying, "中斷結束且包含 shouldResume 時必須自動恢復播放")
        
        // 離開詳情頁 (Stop)
        sutPlayer.stop()
        XCTAssertEqual(sutPlayer.status, .idle)
        XCTAssertFalse(sutPlayer.isPlaying)
        XCTAssertFalse(sutPlayer.isPaused)
    }
}
