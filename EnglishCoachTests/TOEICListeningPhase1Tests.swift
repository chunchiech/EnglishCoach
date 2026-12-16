import XCTest
import UIKit
import SwiftUI
@testable import EnglishCoach

final class TOEICListeningPhase1Tests: XCTestCase {
    
    // MARK: - 1. Test Part Definition
    func test1_partsDefinition() {
        let parts = TOEICListeningPart.allCases
        XCTAssertEqual(parts.count, 4, "必須精準包含 Part 1 到 Part 4 四大題型")
        
        XCTAssertEqual(TOEICListeningPart.part1.number, 1)
        XCTAssertEqual(TOEICListeningPart.part2.number, 2)
        XCTAssertEqual(TOEICListeningPart.part3.number, 3)
        XCTAssertEqual(TOEICListeningPart.part4.number, 4)
        
        XCTAssertFalse(TOEICListeningPart.part1.title.isEmpty)
        XCTAssertFalse(TOEICListeningPart.part1.englishTitle.isEmpty)
        XCTAssertFalse(TOEICListeningPart.part1.iconName.isEmpty)
    }
    
    // MARK: - 2. Test Material Bank Scale (> 50 materials)
    func test2_materialBankTotalScale() {
        let bank = TOEICListeningBank.shared
        let total = bank.totalMaterialsCount
        XCTAssertGreaterThanOrEqual(total, 50, "初期教材規模必須至少包含 50 段以上經過品質檢查的教材，目前為 \(total) 段")
        XCTAssertEqual(total, 68, "第一階段共載入 68 段高質量原創教材 (25+25+9+9)")
    }
    
    // MARK: - 3. Test Part 1 Materials & Image Assets
    func test3_part1MaterialsAndImages() {
        let bank = TOEICListeningBank.shared
        let p1Materials = bank.getMaterials(for: .part1)
        
        XCTAssertEqual(p1Materials.count, 25, "Part 1 應有 25 段照片描述教材")
        
        for (idx, m) in p1Materials.enumerated() {
            XCTAssertEqual(m.part, .part1)
            XCTAssertNotNil(m.imageName, "Part 1 每段教材必須具備場景圖片名稱")
            XCTAssertFalse(m.imageName!.isEmpty)
            XCTAssertEqual(m.imageName, String(format: "part1_%02d", idx + 1))
            
            // Sentence count
            XCTAssertEqual(m.sentences.count, 4, "Part 1 應包含 (A), (B), (C), (D) 4 個描述句")
            for sent in m.sentences {
                XCTAssertFalse(sent.englishText.isEmpty, "英文描述不可為空")
                XCTAssertFalse(sent.chineseTranslation.isEmpty, "繁體中文翻譯不可為空")
            }
            
            XCTAssertFalse(m.fullTranscript.isEmpty)
            XCTAssertFalse(m.fullTranslation.isEmpty)
            XCTAssertEqual(m.audioGenerationStatus, .synthesized)
        }
    }
    
    // MARK: - 4. Test Part 2 Question-Response
    func test4_part2MaterialsAndSentences() {
        let bank = TOEICListeningBank.shared
        let p2Materials = bank.getMaterials(for: .part2)
        
        XCTAssertEqual(p2Materials.count, 25, "Part 2 應有 25 段應答問題教材")
        
        for m in p2Materials {
            XCTAssertEqual(m.part, .part2)
            XCTAssertNil(m.imageName, "Part 2 為純聽力無圖片題型")
            XCTAssertGreaterThanOrEqual(m.sentences.count, 4, "Part 2 應包含問句與 3 個應答選項")
            
            XCTAssertFalse(m.fullTranscript.isEmpty)
            XCTAssertFalse(m.fullTranslation.isEmpty)
        }
    }
    
    // MARK: - 5. Test Part 3 Conversations
    func test5_part3ConversationsMultiTurn() {
        let bank = TOEICListeningBank.shared
        let p3Materials = bank.getMaterials(for: .part3)
        
        XCTAssertEqual(p3Materials.count, 9, "Part 3 應有 9 組職場對話情境教材")
        
        for m in p3Materials {
            XCTAssertEqual(m.part, .part3)
            XCTAssertGreaterThanOrEqual(m.sentences.count, 3, "Part 3 對話應至少有 3 輪以上台詞")
            
            // Check speaker differentiation (Man / Woman)
            let speakers = Set(m.sentences.compactMap { $0.speaker })
            XCTAssertTrue(speakers.contains("男聲") || speakers.contains("女聲"), "Part 3 應標註男女角色對白")
            
            for sent in m.sentences {
                XCTAssertFalse(sent.englishText.isEmpty)
                XCTAssertFalse(sent.chineseTranslation.isEmpty)
            }
        }
    }
    
    // MARK: - 6. Test Part 4 Talks
    func test6_part4TalksSentences() {
        let bank = TOEICListeningBank.shared
        let p4Materials = bank.getMaterials(for: .part4)
        
        XCTAssertEqual(p4Materials.count, 9, "Part 4 應有 9 組廣播與公告獨白教材")
        
        for m in p4Materials {
            XCTAssertEqual(m.part, .part4)
            XCTAssertGreaterThanOrEqual(m.sentences.count, 2, "Part 4 應可切分為多個句子以支援逐句播放")
            
            XCTAssertFalse(m.fullTranscript.isEmpty)
            XCTAssertFalse(m.fullTranslation.isEmpty)
        }
    }
    
    // MARK: - 7. Test Material Query By ID
    func test7_getMaterialByID() {
        let bank = TOEICListeningBank.shared
        
        let p1 = bank.getMaterial(by: "p1_01")
        XCTAssertNotNil(p1)
        XCTAssertEqual(p1?.part, .part1)
        XCTAssertEqual(p1?.imageName, "part1_01")
        
        let nonExistent = bank.getMaterial(by: "invalid_id_999")
        XCTAssertNil(nonExistent)
    }
    
    // MARK: - 8. Test All 25 Part 1 Images Exist, Distinct, and Loadable
    func test8_all25Part1ImagesExistAndLoadable() {
        let bank = TOEICListeningBank.shared
        let p1Materials = bank.getMaterials(for: .part1)
        XCTAssertEqual(p1Materials.count, 25, "Part 1 必須有 25 筆教材")
        
        var loadedImageNames = Set<String>()
        var failureDetails: [String] = []
        
        for (index, material) in p1Materials.enumerated() {
            let expectedName = String(format: "part1_%02d", index + 1)
            guard let imgName = material.imageName else {
                failureDetails.append("\(material.id): imageName is nil")
                continue
            }
            
            XCTAssertEqual(imgName, expectedName, "\(material.id) 的圖片名稱應為 \(expectedName)")
            
            // 驗證圖片不可重複使用同一張佔位圖名稱
            XCTAssertFalse(loadedImageNames.contains(imgName), "圖片名稱重複: \(imgName)")
            loadedImageNames.insert(imgName)
            
            // 驗證 UIImage 可成功載入
            guard let uiImage = UIImage(named: imgName) ?? UIImage(named: imgName, in: Bundle.main, compatibleWith: nil) else {
                failureDetails.append("\(material.id): 無法自 Bundle 載入圖片資產 \(imgName)")
                continue
            }
            
            // 驗證圖片具有非零且合理的解析度與有效 CGImage
            XCTAssertGreaterThan(uiImage.size.width, 100, "\(imgName) 寬度過小: \(uiImage.size.width)")
            XCTAssertGreaterThan(uiImage.size.height, 100, "\(imgName) 高度過小: \(uiImage.size.height)")
            XCTAssertNotNil(uiImage.cgImage, "\(imgName) cgImage 為 nil")
        }
        
        XCTAssertTrue(failureDetails.isEmpty, "Part 1 圖片載入失敗清單: \(failureDetails)")
        XCTAssertEqual(loadedImageNames.count, 25, "必須存在 25 張獨立不重複的題目圖片資產")
        
        // 額外驗證 TOEICQuestionBank 模擬題庫的 Part 1 圖片
        let p1Questions = TOEICQuestionBank.shared.getQuestions(for: .part1)
        XCTAssertEqual(p1Questions.count, 25, "TOEICQuestionBank 必須有 25 道 Part 1 題目")
        for q in p1Questions {
            guard let qImg = q.imageName, let img = UIImage(named: qImg) else {
                XCTFail("模擬題庫 \(q.id) 圖片資產 \(q.imageName ?? "nil") 無法載入")
                continue
            }
            XCTAssertGreaterThan(img.size.width, 0)
        }
    }
    
    // MARK: - 9. Test Part 1 Detail & Home Views Render Images
    @MainActor
    func test9_part1DetailAndHomeViewsRenderImages() {
        let bank = TOEICListeningBank.shared
        guard let p1_01 = bank.getMaterial(by: "p1_01"),
              let p1_02 = bank.getMaterial(by: "p1_02") else {
            XCTFail("找不到 p1_01 或 p1_02 教材")
            return
        }
        
        // 1. 驗證 Detail View 渲染
        let detailView1 = TOEICListeningDetailView(material: p1_01)
        let hosting1 = UIHostingController(rootView: detailView1)
        hosting1.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        hosting1.view.setNeedsLayout()
        hosting1.view.layoutIfNeeded()
        
        let renderer1 = UIGraphicsImageRenderer(size: hosting1.view.bounds.size)
        let image1 = renderer1.image { _ in
            hosting1.view.drawHierarchy(in: hosting1.view.bounds, afterScreenUpdates: true)
        }
        guard let png1 = image1.pngData() else {
            XCTFail("無法取得 Detail View 渲染之 PNG 資料")
            return
        }
        XCTAssertGreaterThan(png1.count, 100_000, "Detail View 應包含完整圖文元素，體積應大於 100KB")
        
        // 2. 驗證 Home View 渲染（含 25 個教材縮圖卡片）
        let homeView = TOEICListeningHomeView()
        let homeHosting = UIHostingController(rootView: homeView)
        homeHosting.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        homeHosting.view.setNeedsLayout()
        homeHosting.view.layoutIfNeeded()
        
        let homeRenderer = UIGraphicsImageRenderer(size: homeHosting.view.bounds.size)
        let homeImage = homeRenderer.image { _ in
            homeHosting.view.drawHierarchy(in: homeHosting.view.bounds, afterScreenUpdates: true)
        }
        guard let homePng = homeImage.pngData() else {
            XCTFail("無法取得 Home View 渲染之 PNG 資料")
            return
        }
        XCTAssertGreaterThan(homePng.count, 100_000, "Home View 應包含縮圖卡片，體積應大於 100KB")
        
        // 寫入驗收截圖以供查驗
        try? png1.write(to: URL(fileURLWithPath: "/tmp/verified_part1_detail.png"))
        try? homePng.write(to: URL(fileURLWithPath: "/tmp/verified_part1_home.png"))
    }
    
    // MARK: - 10. Test All 25 Part 1 Detail Views Render Without Missing Images or Blank Cards
    @MainActor
    func test10_all25Part1DetailViewsRenderAndNavigate() {
        let bank = TOEICListeningBank.shared
        let p1Materials = bank.getMaterials(for: .part1)
        XCTAssertEqual(p1Materials.count, 25, "Part 1 必須有 25 筆教材")
        
        var renderSuccessCount = 0
        var verifiedImageAssets: [String] = []
        
        for (idx, material) in p1Materials.enumerated() {
            let expectedId = String(format: "p1_%02d", idx + 1)
            let expectedImageName = String(format: "part1_%02d", idx + 1)
            XCTAssertEqual(material.id, expectedId)
            XCTAssertEqual(material.imageName, expectedImageName)
            
            // 驗證圖片資產自 Bundle 載入
            guard let uiImage = UIImage(named: expectedImageName) ?? UIImage(named: expectedImageName, in: Bundle.main, compatibleWith: nil) else {
                XCTFail("第 \(idx + 1) 題 \(material.id) 無法載入圖片資產 \(expectedImageName)")
                continue
            }
            
            // 驗證 16:10 寬高比與 800x500 像素解析度
            guard let cg = uiImage.cgImage else {
                XCTFail("第 \(idx + 1) 題 \(material.id) cgImage 為 nil")
                continue
            }
            XCTAssertEqual(cg.width, 800, "圖片寬度應為 800 像素")
            XCTAssertEqual(cg.height, 500, "圖片高度應為 500 像素")
            let ratio = Double(cg.width) / Double(cg.height)
            XCTAssertEqual(ratio, 1.6, accuracy: 0.01, "圖片長寬比應為 16:10")
            verifiedImageAssets.append(expectedImageName)
            
            // 驗證 Detail View 渲染
            let detailView = TOEICListeningDetailView(material: material)
            let hosting = UIHostingController(rootView: detailView)
            hosting.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
            hosting.view.setNeedsLayout()
            hosting.view.layoutIfNeeded()
            
            let renderer = UIGraphicsImageRenderer(size: hosting.view.bounds.size)
            let snap = renderer.image { _ in
                hosting.view.drawHierarchy(in: hosting.view.bounds, afterScreenUpdates: true)
            }
            guard let pngData = snap.pngData() else {
                XCTFail("無法取得第 \(idx + 1) 題 Detail View 渲染之 PNG 資料")
                continue
            }
            
            // 驗證畫面包含高解析寫實圖片，PNG 體積均應大於 120KB
            XCTAssertGreaterThan(pngData.count, 120_000, "第 \(idx + 1) 題 Detail View 渲染資料過小，可能圖片未正常顯示: \(pngData.count) bytes")
            renderSuccessCount += 1
            
            // 導覽相鄰性驗證 (Previous / Next)
            if idx > 0 {
                let prevMat = p1Materials[idx - 1]
                XCTAssertEqual(prevMat.id, String(format: "p1_%02d", idx))
            }
            if idx < p1Materials.count - 1 {
                let nextMat = p1Materials[idx + 1]
                XCTAssertEqual(nextMat.id, String(format: "p1_%02d", idx + 2))
            }
        }
        
        XCTAssertEqual(renderSuccessCount, 25, "全部 25 道 Part 1 題目的 Detail View 均應成功渲染")
        XCTAssertEqual(verifiedImageAssets.count, 25, "全部 25 張題目圖片資產均通過載入與尺寸驗證")
    }
}
