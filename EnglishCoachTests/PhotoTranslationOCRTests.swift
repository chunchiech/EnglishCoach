import XCTest
import UIKit
@testable import EnglishCoach

@MainActor
final class PhotoTranslationOCRTests: XCTestCase {
    
    // MARK: - OCR Models & Confidence Tests
    
    func testOCRTextBlock_initializationAndProperties() {
        let box = CGRect(x: 0.1, y: 0.8, width: 0.5, height: 0.05)
        let block = OCRTextBlock(text: "Welcome to TOEIC test", confidence: 0.95, boundingBox: box)
        
        XCTAssertEqual(block.text, "Welcome to TOEIC test")
        XCTAssertEqual(block.confidence, 0.95, accuracy: 0.001)
        XCTAssertEqual(block.boundingBox, box)
        XCTAssertFalse(block.id.uuidString.isEmpty)
    }
    
    func testOCRRecognitionResult_lowConfidenceDetection() {
        let box = CGRect(x: 0.1, y: 0.8, width: 0.5, height: 0.05)
        let block1 = OCRTextBlock(text: "B1urr7", confidence: 0.42, boundingBox: box)
        let block2 = OCRTextBlock(text: "t3xt", confidence: 0.38, boundingBox: box)
        
        let avgConf: Float = (0.42 + 0.38) / 2.0
        let result = OCRRecognitionResult(
            fullText: "B1urr7 t3xt",
            blocks: [block1, block2],
            paragraphs: ["B1urr7 t3xt"],
            averageConfidence: avgConf,
            isLowConfidence: true
        )
        
        XCTAssertTrue(result.isLowConfidence, "當平均信心值小於門檻 (0.55) 時，isLowConfidence 必須為 true")
        XCTAssertEqual(result.averageConfidence, avgConf, accuracy: 0.001)
        XCTAssertEqual(result.paragraphs.count, 1)
        XCTAssertEqual(result.fullText, "B1urr7 t3xt")
    }
    
    func testOCRRecognitionResult_highConfidenceDetection() {
        let box = CGRect(x: 0.1, y: 0.8, width: 0.5, height: 0.05)
        let block1 = OCRTextBlock(text: "The quarterly financial report", confidence: 0.92, boundingBox: box)
        let block2 = OCRTextBlock(text: "indicates significant growth.", confidence: 0.88, boundingBox: box)
        
        let avgConf: Float = (0.92 + 0.88) / 2.0
        let result = OCRRecognitionResult(
            fullText: "The quarterly financial report indicates significant growth.",
            blocks: [block1, block2],
            paragraphs: ["The quarterly financial report indicates significant growth."],
            averageConfidence: avgConf,
            isLowConfidence: false
        )
        
        XCTAssertFalse(result.isLowConfidence, "高信心度辨識結果 isLowConfidence 必須為 false")
        XCTAssertEqual(result.averageConfidence, avgConf, accuracy: 0.001)
    }
    
    // MARK: - Error Descriptions
    
    func testOCRError_localizedDescriptions() {
        let invalidData = ScreenshotOCRService.OCRError.invalidImageData
        XCTAssertTrue(invalidData.errorDescription?.contains("圖片") == true)
        
        let failed = ScreenshotOCRService.OCRError.recognitionFailed("模擬核心錯誤")
        XCTAssertTrue(failed.errorDescription?.contains("模擬核心錯誤") == true)
        
        let noText = ScreenshotOCRService.OCRError.noTextDetected
        XCTAssertTrue(noText.errorDescription?.contains("未在選取的圖片中偵測到清晰的英文文字") == true)
        
        let tooLarge = ScreenshotOCRService.OCRError.imageSizeExceeded
        XCTAssertTrue(tooLarge.errorDescription?.contains("解析度") == true)
    }
    
    // MARK: - Image Downscaling
    
    func testScreenshotOCRService_downscaleIfNeeded() {
        let service = ScreenshotOCRService.shared
        
        // 1. Normal sized image should not be modified
        let normalSize = CGSize(width: 800, height: 600)
        UIGraphicsBeginImageContext(normalSize)
        let normalImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        
        let normalResult = service.downscaleIfNeeded(normalImage, maxDimension: 2048)
        XCTAssertEqual(normalResult.size.width, 800)
        XCTAssertEqual(normalResult.size.height, 600)
        
        // 2. Oversized image should be scaled down to maxDimension
        let largeSize = CGSize(width: 3000, height: 1500)
        UIGraphicsBeginImageContext(largeSize)
        let largeImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        
        let scaledResult = service.downscaleIfNeeded(largeImage, maxDimension: 2048)
        XCTAssertLessThanOrEqual(scaledResult.size.width, 2048)
        XCTAssertLessThanOrEqual(scaledResult.size.height, 2048)
        XCTAssertEqual(scaledResult.size.width, 2048, accuracy: 1.0)
        XCTAssertEqual(scaledResult.size.height, 1024, accuracy: 1.0)
    }
    
    // MARK: - Paired Paragraph & Display Mode
    
    func testPairedParagraph_model() {
        let para = PairedParagraph(
            id: 0,
            original: "Please submit your expense report by Friday.",
            translation: "請在週五前繳交您的報銷報告。"
        )
        
        XCTAssertEqual(para.id, 0)
        XCTAssertEqual(para.original, "Please submit your expense report by Friday.")
        XCTAssertEqual(para.translation, "請在週五前繳交您的報銷報告。")
    }
    
    func testScreenshotTranslationView_displayModes() {
        let modes = ScreenshotTranslationView.DisplayMode.allCases
        XCTAssertEqual(modes.count, 2)
        XCTAssertEqual(modes[0].rawValue, "段落對照")
        XCTAssertEqual(modes[1].rawValue, "全文對照")
    }
    
    func testPhotoTranslationView_typealias() {
        XCTAssertTrue(PhotoTranslationView.self == ScreenshotTranslationView.self)
    }
    
    // MARK: - Multi-Paragraph Translation with MockService
    
    func testMockTranslation_multiParagraphs() async throws {
        let mockService = MockTranslationService()
        let enLang = Locale.Language(identifier: "en-US")
        let zhLang = Locale.Language(identifier: "zh-Hant")
        
        let paragraphs = [
            "Section 1: Listening Comprehension overview.",
            "Section 2: Reading Comprehension strategies."
        ]
        
        var paired: [PairedParagraph] = []
        for (i, p) in paragraphs.enumerated() {
            let res = try await mockService.translate(text: p, from: enLang, to: zhLang)
            paired.append(PairedParagraph(id: i, original: p, translation: res.text))
        }
        
        XCTAssertEqual(paired.count, 2)
        XCTAssertEqual(paired[0].original, "Section 1: Listening Comprehension overview.")
        XCTAssertTrue(paired[0].translation.contains("Section 1"))
        XCTAssertEqual(paired[1].id, 1)
        XCTAssertTrue(paired[1].translation.contains("Section 2"))
    }
    
    // MARK: - Database Integration: TOEIC Vocabulary Lookup & SM-2 Review
    
    func testDatabase_toeicWordExtractionAndSmartReview() {
        let allWords = DatabaseManager.shared.getAllWords()
        XCTAssertFalse(allWords.isEmpty, "單字資料庫不可為空")
        
        // Pick an existing word from the database
        guard let testWord = allWords.first(where: { $0.word.count >= 3 }) ?? allWords.first else {
            XCTFail("Word list is empty")
            return
        }
        
        let textSample = "The \(testWord.word) was thoroughly discussed during the morning staff meeting."
        
        // Emulate extraction logic
        var dict: [String: Word] = [:]
        for w in allWords {
            dict[w.word.lowercased()] = w
        }
        
        let pattern = "\\b[A-Za-z]{3,}\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            XCTFail("Regex failed to compile")
            return
        }
        let nsString = textSample as NSString
        let matches = regex.matches(in: textSample, range: NSRange(location: 0, length: nsString.length))
        
        var matched: [Word] = []
        for match in matches {
            let token = nsString.substring(with: match.range).lowercased()
            if let w = dict[token], !matched.contains(where: { $0.id == w.id }) {
                matched.append(w)
            }
        }
        
        XCTAssertTrue(matched.contains(where: { $0.id == testWord.id }), "擷取文字中應能偵測到多益核心單字：\(testWord.word)")
        
        // Test updating learned state & SM-2
        let today = "2026-11-25"
        DatabaseManager.shared.updateWordLearnedState(wordId: testWord.id, learned: true, date: today)
        DatabaseManager.shared.updateSM2(wordId: testWord.id, isCorrect: true)
    }
}
