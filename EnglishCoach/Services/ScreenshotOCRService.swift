import Foundation
import UIKit
import Vision
import NaturalLanguage

// MARK: - App Language Model

public enum AppLanguage: String, CaseIterable, Identifiable, Equatable {
    case traditionalChinese = "zh-Hant"
    case simplifiedChinese = "zh-Hans"
    case english = "en"
    case japanese = "ja"
    case korean = "ko"
    case mixed = "mixed"
    case undetermined = "undetermined"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .traditionalChinese: return "繁體中文"
        case .simplifiedChinese: return "簡體中文"
        case .english: return "英文"
        case .japanese: return "日文"
        case .korean: return "韓文"
        case .mixed: return "混合語言"
        case .undetermined: return "無法判斷"
        }
    }
    
    /// Concrete selectable languages for translation targets and source overrides
    public static var concreteLanguages: [AppLanguage] {
        return [.traditionalChinese, .simplifiedChinese, .english, .japanese, .korean]
    }
    
    public var localeLanguage: Locale.Language? {
        switch self {
        case .traditionalChinese: return Locale.Language(identifier: "zh-Hant")
        case .simplifiedChinese: return Locale.Language(identifier: "zh-Hans")
        case .english: return Locale.Language(identifier: "en-US")
        case .japanese: return Locale.Language(identifier: "ja-JP")
        case .korean: return Locale.Language(identifier: "ko-KR")
        case .mixed, .undetermined: return nil
        }
    }
    
    public var visionLanguageCodes: [String] {
        switch self {
        case .traditionalChinese: return ["zh-Hant", "en-US"]
        case .simplifiedChinese: return ["zh-Hans", "en-US"]
        case .english: return ["en-US"]
        case .japanese: return ["ja-JP", "en-US"]
        case .korean: return ["ko-KR", "en-US"]
        case .mixed, .undetermined: return ["zh-Hant", "zh-Hans", "en-US", "ja-JP", "ko-KR"]
        }
    }
    
    public var speechLanguageCode: String {
        switch self {
        case .traditionalChinese: return "zh-TW"
        case .simplifiedChinese: return "zh-CN"
        case .english: return "en-US"
        case .japanese: return "ja-JP"
        case .korean: return "ko-KR"
        case .mixed, .undetermined: return "en-US"
        }
    }
}

// MARK: - Language Detector

public final class LanguageDetector {
    public static let shared = LanguageDetector()
    
    public init() {}
    
    public func detectLanguage(text: String) -> AppLanguage {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return .undetermined }
        
        var latinCount = 0
        var hangulCount = 0
        var kanaCount = 0
        var hanziCount = 0
        var digitOrPunctCount = 0
        
        for scalar in trimmed.unicodeScalars {
            let val = scalar.value
            if (val >= 0x0041 && val <= 0x005A) || (val >= 0x0061 && val <= 0x007A) {
                latinCount += 1
            } else if (val >= 0xAC00 && val <= 0xD7AF) || (val >= 0x1100 && val <= 0x11FF) || (val >= 0x3130 && val <= 0x318F) {
                hangulCount += 1
            } else if (val >= 0x3040 && val <= 0x309F) || (val >= 0x30A0 && val <= 0x30FF) {
                kanaCount += 1
            } else if (val >= 0x4E00 && val <= 0x9FFF) {
                hanziCount += 1
            } else if CharacterSet.decimalDigits.contains(scalar) || CharacterSet.punctuationCharacters.contains(scalar) || CharacterSet.symbols.contains(scalar) {
                digitOrPunctCount += 1
            }
        }
        
        let totalLinguistic = latinCount + hangulCount + kanaCount + hanziCount
        if totalLinguistic < 2 || (Double(digitOrPunctCount) / Double(trimmed.count) > 0.85 && totalLinguistic < 4) {
            return .undetermined
        }
        
        // 1. Korean (Hangul presence)
        if hangulCount > 0 && Double(hangulCount) / Double(totalLinguistic) >= 0.15 {
            return .korean
        }
        
        // 2. Japanese (Kana presence alongside Kanji)
        if kanaCount > 0 && Double(kanaCount) / Double(totalLinguistic) >= 0.05 {
            return .japanese
        }
        
        // 3. Mixed language check: Significant presence of both full Latin sentences and CJK sentences
        let cjkTotal = hanziCount + kanaCount + hangulCount
        let latinWords = trimmed.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { w in
            w.count >= 2 && w.unicodeScalars.allSatisfy { ($0.value >= 0x41 && $0.value <= 0x5A) || ($0.value >= 0x61 && $0.value <= 0x7A) }
        }
        
        if latinWords.count >= 8 && cjkTotal >= 12 {
            let latinRatio = Double(latinCount) / Double(totalLinguistic)
            if latinRatio >= 0.35 && latinRatio <= 0.65 {
                return .mixed
            }
        }
        
        // 4. Hanzi / Chinese
        if hanziCount > 0 && Double(hanziCount) / Double(totalLinguistic) >= 0.20 {
            let tradChars: Set<Character> = ["這", "個", "說", "點", "國", "實", "麼", "會", "們", "來", "發", "關", "於", "貼", "氣", "歡", "迎", "著", "聽", "訊", "讓", "經", "與", "時", "電", "動", "現", "學", "為", "機", "開", "後", "還", "體", "過", "兩", "對", "當", "樣", "題", "幾", "進", "義", "長", "車", "無", "應", "辦", "法"]
            let simpChars: Set<Character> = ["这", "个", "说", "点", "国", "实", "么", "会", "们", "来", "发", "关", "于", "贴", "气", "欢", "迎", "着", "听", "讯", "让", "经", "与", "时", "电", "动", "现", "学", "为", "机", "开", "后", "还", "体", "过", "两", "对", "当", "样", "题", "几", "进", "义", "长", "车", "无", "应", "办", "法"]
            
            var tradMatches = 0
            var simpMatches = 0
            for ch in trimmed {
                if tradChars.contains(ch) { tradMatches += 1 }
                if simpChars.contains(ch) { simpMatches += 1 }
            }
            
            let recognizer = NLLanguageRecognizer()
            recognizer.processString(trimmed)
            let dom = recognizer.dominantLanguage
            
            if tradMatches > simpMatches {
                return .traditionalChinese
            } else if simpMatches > tradMatches {
                return .simplifiedChinese
            } else if dom == .traditionalChinese {
                return .traditionalChinese
            } else if dom == .simplifiedChinese {
                return .simplifiedChinese
            } else {
                return .traditionalChinese // Default CJK in EnglishCoach
            }
        }
        
        // 5. English / Latin
        if latinCount > 0 && Double(latinCount) / Double(totalLinguistic) >= 0.60 {
            return .english
        }
        
        return .undetermined
    }
}

// MARK: - OCR Models

public struct OCRTextBlock: Identifiable, Equatable {
    public let id: UUID
    public let text: String
    public let confidence: Float
    public let boundingBox: CGRect
    public let isProbableUIOrNoise: Bool
    
    public init(
        id: UUID = UUID(),
        text: String,
        confidence: Float,
        boundingBox: CGRect,
        isProbableUIOrNoise: Bool = false
    ) {
        self.id = id
        self.text = text
        self.confidence = confidence
        self.boundingBox = boundingBox
        self.isProbableUIOrNoise = isProbableUIOrNoise
    }
}

public struct OCRRecognitionResult: Equatable {
    public let fullText: String
    public let rawFullText: String
    public let blocks: [OCRTextBlock]
    public let paragraphs: [String]
    public let averageConfidence: Float
    public let isLowConfidence: Bool
    public let detectedLanguage: AppLanguage
    public let invalidTokenRatio: Float
    public let isInsufficientContent: Bool
    
    public init(
        fullText: String,
        rawFullText: String? = nil,
        blocks: [OCRTextBlock],
        paragraphs: [String],
        averageConfidence: Float,
        isLowConfidence: Bool = false,
        detectedLanguage: AppLanguage = .undetermined,
        invalidTokenRatio: Float = 0.0,
        isInsufficientContent: Bool = false
    ) {
        self.fullText = fullText
        self.rawFullText = rawFullText ?? fullText
        self.blocks = blocks
        self.paragraphs = paragraphs
        self.averageConfidence = averageConfidence
        self.isLowConfidence = isLowConfidence
        self.detectedLanguage = detectedLanguage
        self.invalidTokenRatio = invalidTokenRatio
        self.isInsufficientContent = isInsufficientContent
    }
}

// MARK: - Service Protocol

public protocol ScreenshotOCRServiceProtocol: AnyObject {
    func recognizeText(from image: UIImage) async throws -> String
    func recognizeDetailedText(from image: UIImage) async throws -> OCRRecognitionResult
    func recognizeDetailedText(from image: UIImage, preferredLanguages: [String]?) async throws -> OCRRecognitionResult
}

extension ScreenshotOCRServiceProtocol {
    public func recognizeText(from image: UIImage) async throws -> String {
        return try await recognizeDetailedText(from: image).fullText
    }
    
    public func recognizeDetailedText(from image: UIImage) async throws -> OCRRecognitionResult {
        return try await recognizeDetailedText(from: image, preferredLanguages: nil)
    }
}

// MARK: - Screenshot OCR Service Implementation

public final class ScreenshotOCRService: ScreenshotOCRServiceProtocol {
    public static let shared = ScreenshotOCRService()
    
    public static let candidateLanguages: [String] = [
        "zh-Hant", // Traditional Chinese
        "zh-Hans", // Simplified Chinese
        "en-US",   // English
        "ja-JP",   // Japanese
        "ko-KR"    // Korean
    ]
    
    public init() {}
    
    public enum OCRError: LocalizedError, Equatable {
        case invalidImageData
        case recognitionFailed(String)
        case noTextDetected
        case imageSizeExceeded
        
        public var errorDescription: String? {
            switch self {
            case .invalidImageData:
                return "無法讀取選取的圖片資料，請重新選擇圖片。"
            case .recognitionFailed(let detail):
                return "文字辨識處理失敗：\(detail)"
            case .noTextDetected:
                return "未在選取的圖片中偵測到清晰的英文文字，請換一張截圖重試。"
            case .imageSizeExceeded:
                return "圖片解析度過高，系統處理逾時，請縮小圖片尺寸後重試。"
            }
        }
    }
    
    /// Dynamically inspects Apple Vision supported recognition languages
    public func getSupportedRecognitionLanguages() -> [String] {
        let dummyRequest = VNRecognizeTextRequest()
        dummyRequest.recognitionLevel = .accurate
        if let supported = try? dummyRequest.supportedRecognitionLanguages() {
            return supported
        }
        if let supported = try? VNRecognizeTextRequest.supportedRecognitionLanguages(for: .accurate, revision: VNRecognizeTextRequest.currentRevision) {
            return supported
        }
        return ["en-US"]
    }
    
    /// Downscales image if width or height exceeds maxDimension to conserve memory and ensure high-speed Vision processing.
    public func downscaleIfNeeded(_ image: UIImage, maxDimension: CGFloat = 2048) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        
        let scale = maxDimension / maxSide
        let targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
    
    /// Backward-compatible single-string API
    public func recognizeText(from image: UIImage) async throws -> String {
        let result = try await recognizeDetailedText(from: image)
        return result.fullText
    }
    
    /// Detailed OCR recognition returning bounding boxes, confidence scores, structured paragraphs and language detection.
    public func recognizeDetailedText(from image: UIImage, preferredLanguages: [String]? = nil) async throws -> OCRRecognitionResult {
        let processedImage = downscaleIfNeeded(image)
        guard let cgImage = processedImage.cgImage else {
            throw OCRError.invalidImageData
        }
        
        let orientation = CGImagePropertyOrientation(processedImage.imageOrientation)
        let supportedLanguages = getSupportedRecognitionLanguages()
        
        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { [weak self] request, error in
                guard let self = self else { return }
                
                if let error = error {
                    continuation.resume(throwing: OCRError.recognitionFailed(error.localizedDescription))
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation], !observations.isEmpty else {
                    continuation.resume(throwing: OCRError.noTextDetected)
                    return
                }
                
                // Sort observations to restore natural reading order:
                // Vision coordinate system has (0,0) at bottom-left. Higher Y = higher on page.
                // Sort by vertical position (descending Y). If two items are horizontally adjacent
                // on the same line (vertical gap is small), sort by horizontal X (ascending).
                let sortedObservations = observations.sorted { obs1, obs2 in
                    let y1 = obs1.boundingBox.origin.y
                    let y2 = obs2.boundingBox.origin.y
                    let h1 = obs1.boundingBox.size.height
                    let h2 = obs2.boundingBox.size.height
                    let threshold = max(0.015, min(h1, h2) * 0.5)
                    
                    if abs(y1 - y2) < threshold {
                        return obs1.boundingBox.origin.x < obs2.boundingBox.origin.x
                    }
                    return y1 > y2
                }
                
                var blocks: [OCRTextBlock] = []
                var totalConfidence: Float = 0.0
                var lowConfidenceCount: Int = 0
                
                for obs in sortedObservations {
                    guard let candidate = obs.topCandidates(1).first else { continue }
                    let cleanedText = candidate.string.trimmingCharacters(in: .whitespaces)
                    guard !cleanedText.isEmpty else { continue }
                    
                    let confidence = candidate.confidence
                    totalConfidence += confidence
                    if confidence < 0.40 {
                        lowConfidenceCount += 1
                    }
                    
                    let isNoise = self.isBlockProbableUIOrNoise(cleanedText)
                    let block = OCRTextBlock(
                        text: cleanedText,
                        confidence: confidence,
                        boundingBox: obs.boundingBox,
                        isProbableUIOrNoise: isNoise
                    )
                    blocks.append(block)
                }
                
                guard !blocks.isEmpty else {
                    continuation.resume(throwing: OCRError.noTextDetected)
                    return
                }
                
                // Separate body blocks vs UI noise blocks:
                let bodyBlocks = blocks.filter { !$0.isProbableUIOrNoise }
                let effectiveBlocks = bodyBlocks.isEmpty ? blocks : bodyBlocks
                let invalidTokenCount = blocks.filter { $0.isProbableUIOrNoise }.count
                let invalidTokenRatio = Float(invalidTokenCount) / Float(blocks.count)
                
                // Structure paragraphs from effectiveBlocks
                var rawParagraphs: [[String]] = []
                var currentParagraph: [String] = []
                var lastObsY: CGFloat? = nil
                var lastObsHeight: CGFloat? = nil
                
                for block in effectiveBlocks {
                    let currentY = block.boundingBox.origin.y
                    let currentH = block.boundingBox.size.height
                    
                    if let prevY = lastObsY, let prevH = lastObsHeight {
                        let verticalGap = (prevY - (currentY + currentH))
                        let paragraphThreshold = max(0.025, prevH * 1.5)
                        if verticalGap > paragraphThreshold && !currentParagraph.isEmpty {
                            rawParagraphs.append(currentParagraph)
                            currentParagraph = []
                        }
                    }
                    
                    currentParagraph.append(block.text)
                    lastObsY = currentY
                    lastObsHeight = currentH
                }
                
                if !currentParagraph.isEmpty {
                    rawParagraphs.append(currentParagraph)
                }
                
                let structuredParagraphs: [String] = rawParagraphs.map { lines in
                    lines.joined(separator: " ")
                }.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                
                let fullText = structuredParagraphs.joined(separator: "\n\n")
                let rawFullText = blocks.map { $0.text }.joined(separator: "\n")
                
                // Language Detection
                let textForDetection = fullText.isEmpty ? rawFullText : fullText
                let detectedLanguage = LanguageDetector.shared.detectLanguage(text: textForDetection)
                
                let averageConfidence = totalConfidence / Float(blocks.count)
                
                // Count linguistic characters to determine if content is insufficient
                let totalLinguisticChars = fullText.filter {
                    let s = $0.unicodeScalars.first?.value ?? 0
                    return (s >= 0x41 && s <= 0x5A) || (s >= 0x61 && s <= 0x7A) ||
                           (s >= 0x4E00 && s <= 0x9FFF) || (s >= 0x3040 && s <= 0x30FF) ||
                           (s >= 0xAC00 && s <= 0xD7AF)
                }.count
                
                let isInsufficientContent = (totalLinguisticChars < 3 && blocks.count <= 3) || (blocks.count <= 2 && invalidTokenRatio > 0.5)
                let lowConfidenceRatio = Float(lowConfidenceCount) / Float(blocks.count)
                let isLowConfidence = averageConfidence < 0.55 || (blocks.count >= 3 && lowConfidenceRatio > 0.35) || isInsufficientContent
                
                if fullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && rawFullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    continuation.resume(throwing: OCRError.noTextDetected)
                } else {
                    let result = OCRRecognitionResult(
                        fullText: fullText.isEmpty ? rawFullText : fullText,
                        rawFullText: rawFullText,
                        blocks: blocks,
                        paragraphs: structuredParagraphs.isEmpty ? [rawFullText] : structuredParagraphs,
                        averageConfidence: averageConfidence,
                        isLowConfidence: isLowConfidence,
                        detectedLanguage: detectedLanguage,
                        invalidTokenRatio: invalidTokenRatio,
                        isInsufficientContent: isInsufficientContent
                    )
                    continuation.resume(returning: result)
                }
            }
            
            // Multi-language recognition strategy:
            let targetLangs: [String]
            if let preferred = preferredLanguages, !preferred.isEmpty {
                let filtered = preferred.filter { supportedLanguages.contains($0) }
                targetLangs = filtered.isEmpty ? ["en-US"] : filtered
                if #available(iOS 16.0, *) {
                    request.automaticallyDetectsLanguage = false
                }
            } else {
                let candidateLangs = Self.candidateLanguages
                let filtered = candidateLangs.filter { supportedLanguages.contains($0) }
                targetLangs = filtered.isEmpty ? ["en-US"] : filtered
                if #available(iOS 16.0, *) {
                    request.automaticallyDetectsLanguage = true
                }
            }
            
            request.recognitionLanguages = targetLangs
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.recognitionFailed(error.localizedDescription))
            }
        }
    }
    
    // MARK: - Social UI & Noise Filter Helper
    
    private func isBlockProbableUIOrNoise(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        
        // Pure integer counter (e.g. "49", "4", "75")
        if Int(trimmed) != nil {
            return true
        }
        
        // Number with short social suffix (e.g. "75 fe", "75m", "4 G1")
        let numberSuffixPattern = "^\\d+\\s*[A-Za-z0-9_]{1,3}$"
        if trimmed.range(of: numberSuffixPattern, options: .regularExpression) != nil {
            return true
        }
        
        let hasCJK = trimmed.contains {
            let v = $0.unicodeScalars.first?.value ?? 0
            return (v >= 0x4E00 && v <= 0x9FFF) || (v >= 0x3040 && v <= 0x30FF) || (v >= 0xAC00 && v <= 0xD7AF)
        }
        
        let containsDigit = trimmed.contains { $0.isNumber }
        let numbersAndShortCodesPattern = "^[\\d\\sA-Za-z_]{1,10}$"
        if !hasCJK && containsDigit && trimmed.range(of: numbersAndShortCodesPattern, options: .regularExpression) != nil {
            return true
        }
        
        // Social media username or handle (e.g. "ian_groovykind", "@username", "Ian_groovykind 75 fe")
        if !hasCJK && (trimmed.hasPrefix("@") || trimmed.contains("_")) && trimmed.count <= 35 {
            return true
        }
        
        // Very short ASCII token <= 2 chars (e.g. "fe", "G1", "·")
        if trimmed.count <= 2 && !hasCJK {
            return true
        }
        
        return false
    }
}

// MARK: - CGImagePropertyOrientation Mapping Extension

extension CGImagePropertyOrientation {
    init(_ uiOrientation: UIImage.Orientation) {
        switch uiOrientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
