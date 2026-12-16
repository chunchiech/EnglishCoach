import SwiftUI
import PhotosUI
import AVFoundation
#if canImport(Translation)
import Translation
#endif

// MARK: - Paired Paragraph Model

public struct PairedParagraph: Identifiable, Equatable {
    public let id: Int
    public let original: String
    public var translation: String
    
    public init(id: Int, original: String, translation: String) {
        self.id = id
        self.original = original
        self.translation = translation
    }
}

// MARK: - Detected Word Item (Both TOEIC & General English Words)

public struct DetectedWordItem: Identifiable, Equatable {
    public var id: String { word.lowercased() }
    public let word: String
    public let phonetic: String
    public let translation: String
    public let isToeic: Bool
    public let toeicWordId: Int?
    public let sourceSentence: String
    public let sourceTranslation: String
    
    public init(
        word: String,
        phonetic: String = "",
        translation: String = "",
        isToeic: Bool = false,
        toeicWordId: Int? = nil,
        sourceSentence: String = "",
        sourceTranslation: String = ""
    ) {
        self.word = word
        self.phonetic = phonetic
        self.translation = translation
        self.isToeic = isToeic
        self.toeicWordId = toeicWordId
        self.sourceSentence = sourceSentence
        self.sourceTranslation = sourceTranslation
    }
}

// MARK: - Photo Translation State Machine

public enum PhotoTranslationState: Equatable, CustomStringConvertible {
    case idle
    case loadingPhoto
    case recognizingText
    case waitingForTranslationSession
    case translating
    case completed
    case failed(String)
    
    public var description: String {
        switch self {
        case .idle: return "idle"
        case .loadingPhoto: return "loadingPhoto"
        case .recognizingText: return "recognizingText"
        case .waitingForTranslationSession: return "waitingForTranslationSession"
        case .translating: return "translating"
        case .completed: return "completed"
        case .failed(let msg): return "failed(\(msg))"
        }
    }
    
    public var isLoading: Bool {
        switch self {
        case .loadingPhoto, .recognizingText, .waitingForTranslationSession, .translating:
            return true
        default:
            return false
        }
    }
}

// MARK: - Camera Picker View Representation

public struct CameraPickerView: UIViewControllerRepresentable {
    @Binding public var image: UIImage?
    @Environment(\.presentationMode) private var presentationMode
    public var onImageCaptured: ((UIImage) -> Void)?
    
    public init(image: Binding<UIImage?>, onImageCaptured: ((UIImage) -> Void)? = nil) {
        self._image = image
        self.onImageCaptured = onImageCaptured
    }
    
    public func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    public func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            picker.sourceType = .camera
            picker.cameraCaptureMode = .photo
        }
        return picker
    }
    
    public func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    public class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPickerView
        
        init(_ parent: CameraPickerView) {
            self.parent = parent
        }
        
        public func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.image = uiImage
                parent.onImageCaptured?(uiImage)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        public func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Photo Translation View Model (Robust State Machine & Pipeline)

@MainActor
public final class PhotoTranslationViewModel: ObservableObject {
    @Published public var state: PhotoTranslationState = .idle
    @Published public var pendingPhoto: UIImage? = nil
    @Published public var selectedImage: UIImage? = nil
    @Published public var originalText: String = ""
    @Published public var translatedText: String = ""
    @Published public var editableOriginalText: String = ""
    @Published public var recognitionResult: OCRRecognitionResult? = nil
    @Published public var pairedParagraphs: [PairedParagraph] = []
    
    @Published public var selectedSourceLanguage: AppLanguage = .traditionalChinese
    @Published public var detectedSourceLanguage: AppLanguage = .traditionalChinese
    @Published public var selectedTargetLanguage: AppLanguage = .english
    @Published public var isAutoDetectLanguage: Bool = true
    
    public var sourceSpeechLanguageCode: String {
        selectedSourceLanguage.speechLanguageCode
    }
    
    public var targetSpeechLanguageCode: String {
        selectedTargetLanguage.speechLanguageCode
    }
    
    @Published public var canRetryTranslation: Bool = false
    @Published public var translationSessionTrigger: Int = 0
    
    // Internal job & session synchronization
    public private(set) var pendingJobId: UUID? = nil
    public func setPendingJobIdForTesting(_ id: UUID) {
        self.pendingJobId = id
    }
    private var activePipelineTask: Task<Void, Never>? = nil
    @Published public private(set) var isExecutingTranslation: Bool = false
    @Published public var isPendingTranslationExecution: Bool = false
    @Published public var pendingParagraphsToTranslate: [String] = []
    @Published public var pendingFullTextToTranslate: String = ""
    
    public let ocrService: ScreenshotOCRServiceProtocol
    public let translationService: TranslationServiceProtocol
    
    public init(
        ocrService: ScreenshotOCRServiceProtocol? = nil,
        translationService: TranslationServiceProtocol? = nil
    ) {
        self.ocrService = ocrService ?? ScreenshotOCRService.shared
        self.translationService = translationService ?? AppleTranslationService.shared
    }
    
    public func onViewAppeared() {
        print("[PhotoTranslation] View appeared")
        translationSessionTrigger &+= 1
    }
    
    public func onViewDisappeared() {
        print("[PhotoTranslation] View disappeared, cleaning up active tasks")
        activePipelineTask?.cancel()
        activePipelineTask = nil
        pendingJobId = nil
        isPendingTranslationExecution = false
    }
    
    public func setFailed(_ message: String) {
        self.state = .failed(message)
    }
    
    // MARK: - Photo Loading & Ingestion
    
    public func handlePhotoSelectionItem(_ item: PhotosPickerItem) async {
        print("[PhotoTranslation] Photo picker selection changed")
        let jobId = UUID()
        self.pendingJobId = jobId
        activePipelineTask?.cancel()
        
        print("[PhotoTranslation] Photo loading started")
        self.state = .loadingPhoto
        self.canRetryTranslation = false
        
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                guard jobId == self.pendingJobId && !Task.isCancelled else {
                    print("[PhotoTranslation] Task cancelled during photo load")
                    return
                }
                print("[PhotoTranslation] Photo loading failed: data nil")
                self.state = .failed("無法讀取選取的圖片資料，請重新選擇圖片。")
                return
            }
            
            guard let image = UIImage(data: data) else {
                guard jobId == self.pendingJobId && !Task.isCancelled else {
                    print("[PhotoTranslation] Task cancelled during UIImage decoding")
                    return
                }
                print("[PhotoTranslation] Photo loading failed: invalid UIImage")
                self.state = .failed("圖片格式無法解析，請更換其他照片。")
                return
            }
            
            guard jobId == self.pendingJobId && !Task.isCancelled else {
                print("[PhotoTranslation] Task cancelled after image loaded")
                return
            }
            
            print("[PhotoTranslation] Photo loading completed: size = \(image.size)")
            self.pendingPhoto = image
            self.selectedImage = image
            
            await processImage(image, jobId: jobId)
        } catch {
            guard jobId == self.pendingJobId && !Task.isCancelled else {
                print("[PhotoTranslation] Task cancelled in photo load catch")
                return
            }
            print("[PhotoTranslation] Photo loading failed: \(error.localizedDescription)")
            self.state = .failed("讀取圖片失敗：\(error.localizedDescription)")
        }
    }
    
    public func handlePhotoCaptured(_ image: UIImage) async {
        print("[PhotoTranslation] Photo captured from camera: size = \(image.size)")
        let jobId = UUID()
        self.pendingJobId = jobId
        activePipelineTask?.cancel()
        self.pendingPhoto = image
        self.selectedImage = image
        await processImage(image, jobId: jobId)
    }
    
    public func handlePhotoSelectedDirectly(_ image: UIImage) async {
        print("[PhotoTranslation] Photo selected directly: size = \(image.size)")
        let jobId = UUID()
        self.pendingJobId = jobId
        activePipelineTask?.cancel()
        self.pendingPhoto = image
        self.selectedImage = image
        await processImage(image, jobId: jobId)
    }
    
    // MARK: - OCR Processing
    
    public func processImage(_ image: UIImage, jobId: UUID? = nil) async {
        let effectiveJobId = jobId ?? {
            let newId = UUID()
            self.pendingJobId = newId
            return newId
        }()
        
        print("[PhotoTranslation] OCR started")
        self.state = .recognizingText
        self.originalText = ""
        self.translatedText = ""
        self.recognitionResult = nil
        self.pairedParagraphs = []
        self.canRetryTranslation = false
        self.isAutoDetectLanguage = true
        
        do {
            let result = try await ocrService.recognizeDetailedText(from: image)
            
            guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
                print("[PhotoTranslation] Task cancelled during OCR")
                return
            }
            
            print("[PhotoTranslation] OCR completed: blocks = \(result.blocks.count), fullText length = \(result.fullText.count), detectedLanguage = \(result.detectedLanguage.rawValue)")
            self.recognitionResult = result
            self.originalText = result.fullText
            self.editableOriginalText = result.rawFullText.isEmpty ? result.fullText : result.rawFullText
            self.detectedSourceLanguage = result.detectedLanguage
            
            if result.isInsufficientContent {
                print("[PhotoTranslation] Insufficient content detected")
                self.state = .completed
                return
            }
            
            let supportedLang = determineSupportedLanguage(from: result)
            switch supportedLang {
            case .traditionalChinese:
                self.detectedSourceLanguage = .traditionalChinese
                self.selectedSourceLanguage = .traditionalChinese
                self.selectedTargetLanguage = .english
            case .english:
                self.detectedSourceLanguage = .english
                self.selectedSourceLanguage = .english
                self.selectedTargetLanguage = .traditionalChinese
            case .unsupported:
                print("[PhotoTranslation] Unsupported language detected")
                self.state = .failed("目前僅支援繁體中文與英文，請選擇繁體中文或英文圖片。")
                return
            }
            
            self.pairedParagraphs = result.paragraphs.enumerated().map {
                PairedParagraph(id: $0.offset, original: $0.element, translation: "")
            }
            
            await runTranslation(paragraphs: result.paragraphs, fullText: result.fullText, jobId: effectiveJobId)
        } catch {
            guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
                print("[PhotoTranslation] Task cancelled in OCR catch")
                return
            }
            print("[PhotoTranslation] OCR failed: \(error.localizedDescription)")
            self.state = .failed("文字辨識失敗：\(error.localizedDescription)")
        }
    }
    
    // MARK: - Translation Execution
    
    public func runTranslation(paragraphs: [String], fullText: String, jobId: UUID? = nil) async {
        let effectiveJobId = jobId ?? {
            let newId = UUID()
            self.pendingJobId = newId
            return newId
        }()
        
        guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
            print("[PhotoTranslation] Task cancelled before runTranslation")
            return
        }
        
        guard !paragraphs.isEmpty, !fullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            self.translatedText = ""
            self.pairedParagraphs = []
            self.state = .completed
            return
        }
        
        if selectedSourceLanguage == selectedTargetLanguage {
            self.translatedText = ""
            self.pairedParagraphs = []
            self.state = .completed
            return
        }
        
        guard let srcLocale = selectedSourceLanguage.localeLanguage,
              let tgtLocale = selectedTargetLanguage.localeLanguage else {
            self.state = .failed("所選語言配對無法轉換為系統 Locale")
            return
        }
        
        self.pendingParagraphsToTranslate = paragraphs
        self.pendingFullTextToTranslate = fullText
        self.isPendingTranslationExecution = true
        self.isExecutingTranslation = true
        defer {
            self.isExecutingTranslation = false
        }
        
        let hasSession = translationService.hasSession(from: srcLocale, to: tgtLocale)
        if hasSession {
            print("[PhotoTranslation] Translation session ready")
            self.state = .translating
        } else {
            print("[PhotoTranslation] Translation session waiting")
            self.state = .waitingForTranslationSession
        }
        
        let sessionReady = await translationService.waitForSession(from: srcLocale, to: tgtLocale, timeoutSeconds: 12.0)
        
        guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
            print("[PhotoTranslation] Task cancelled while waiting for session")
            return
        }
        
        guard sessionReady else {
            print("[PhotoTranslation] Translation session waiting timeout")
            self.isPendingTranslationExecution = false
            self.canRetryTranslation = true
            self.state = .failed("翻譯工作階段準備逾時，離線語言模型尚未就緒或連線異常。請確認網路連線或至系統「設定 > 翻譯」確認語言套件後，點擊下方「重試處理」。")
            return
        }
        
        print("[PhotoTranslation] Translation session ready, executing translation")
        self.state = .translating
        self.isPendingTranslationExecution = false
        
        var tempPaired: [PairedParagraph] = []
        var fullTranslatedParts: [String] = []
        var translationError: Error? = nil
        
        for (index, para) in paragraphs.enumerated() {
            guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
                print("[PhotoTranslation] Task cancelled during paragraph translation at index \(index)")
                return
            }
            
            do {
                let transRes = try await translationService.translate(text: para, from: srcLocale, to: tgtLocale)
                guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
                    print("[PhotoTranslation] Task cancelled after translating paragraph \(index)")
                    return
                }
                let translatedPara = transRes.text
                tempPaired.append(PairedParagraph(id: index, original: para, translation: translatedPara))
                fullTranslatedParts.append(translatedPara)
            } catch {
                translationError = error
                break
            }
        }
        
        guard effectiveJobId == self.pendingJobId && !Task.isCancelled else {
            print("[PhotoTranslation] Task cancelled before saving results")
            return
        }
        
        if let error = translationError {
            print("[PhotoTranslation] Translation failed: \(error.localizedDescription)")
            self.pairedParagraphs = []
            self.translatedText = ""
            self.canRetryTranslation = true
            self.state = .failed("翻譯失敗：\(error.localizedDescription)")
        } else {
            print("[PhotoTranslation] Translation completed: \(fullTranslatedParts.count) paragraphs")
            self.pairedParagraphs = tempPaired
            let fullTranslated = fullTranslatedParts.joined(separator: "\n\n")
            self.translatedText = fullTranslated
            self.canRetryTranslation = false
            self.state = .completed
            
            PhotoTranslationUsageManager.shared.recordSuccessfulTranslation(jobId: effectiveJobId)
            
            if !fullTranslated.isEmpty {
                DatabaseManager.shared.addPhotoTranslationHistory(originalText: fullText, translatedText: fullTranslated)
            }
        }
    }
    
    // MARK: - Reactive Session Callback
    
    public func handleSessionReady() async {
        print("[PhotoTranslation] Translation session ready callback from SwiftUI translationTask")
        guard !isExecutingTranslation else {
            print("[PhotoTranslation] runTranslation is already active, session will be used directly")
            return
        }
        guard isPendingTranslationExecution else { return }
        guard !pendingParagraphsToTranslate.isEmpty, !pendingFullTextToTranslate.isEmpty else { return }
        guard let jobId = self.pendingJobId else { return }
        
        print("[PhotoTranslation] Pending translation resumed")
        let paras = pendingParagraphsToTranslate
        let full = pendingFullTextToTranslate
        self.isPendingTranslationExecution = false
        
        activePipelineTask?.cancel()
        let task = Task { [weak self] in
            guard let self = self else { return }
            await self.runTranslation(paragraphs: paras, fullText: full, jobId: jobId)
        }
        self.activePipelineTask = task
        await task.value
    }
    
    // MARK: - Retry & Manual Actions
    
    public func retry() async {
        print("[PhotoTranslation] User triggered retry")
        canRetryTranslation = false
        let jobId = UUID()
        self.pendingJobId = jobId
        activePipelineTask?.cancel()
        
        if !originalText.isEmpty {
            translationSessionTrigger &+= 1
            let paras: [String]
            if let rec = recognitionResult, !rec.paragraphs.isEmpty {
                paras = rec.paragraphs
            } else if !pairedParagraphs.isEmpty {
                paras = pairedParagraphs.map { $0.original }
            } else {
                paras = [originalText]
            }
            await runTranslation(paragraphs: paras, fullText: originalText, jobId: jobId)
        } else if let photo = pendingPhoto {
            await processImage(photo, jobId: jobId)
        }
    }
    
    public func swapLanguagesAndRetranslate() {
        print("[PhotoTranslation] User manually swapped language direction")
        SoundPlayer.shared.stopSpeaking(reason: "Language swapped")
        activePipelineTask?.cancel()
        activePipelineTask = nil
        
        let jobId = UUID()
        self.pendingJobId = jobId
        
        let newSource: AppLanguage = (selectedSourceLanguage == .traditionalChinese) ? .english : .traditionalChinese
        let newTarget: AppLanguage = (newSource == .traditionalChinese) ? .english : .traditionalChinese
        
        self.selectedSourceLanguage = newSource
        self.selectedTargetLanguage = newTarget
        self.isAutoDetectLanguage = false
        self.canRetryTranslation = false
        
        self.translatedText = ""
        
        let paras: [String]
        if let rec = recognitionResult, !rec.paragraphs.isEmpty {
            paras = rec.paragraphs
        } else if !pairedParagraphs.isEmpty {
            paras = pairedParagraphs.map { $0.original }
        } else if !originalText.isEmpty {
            paras = [originalText]
        } else {
            paras = []
        }
        
        self.pairedParagraphs = paras.enumerated().map {
            PairedParagraph(id: $0.offset, original: $0.element, translation: "")
        }
        
        if !originalText.isEmpty && !paras.isEmpty {
            self.state = .translating
            let task = Task { [weak self] in
                guard let self = self else { return }
                await self.runTranslation(paragraphs: paras, fullText: self.originalText, jobId: jobId)
            }
            self.activePipelineTask = task
        }
    }
    
    public func applyEditedTextAndRetranslate(_ newText: String) async {
        let trimmed = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        activePipelineTask?.cancel()
        let jobId = UUID()
        self.pendingJobId = jobId
        
        self.originalText = trimmed
        self.editableOriginalText = trimmed
        self.canRetryTranslation = false
        
        let rawLines = trimmed.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let paras = rawLines.isEmpty ? [trimmed] : rawLines
        
        if isAutoDetectLanguage {
            let supportedLang = determineSupportedLanguage(text: trimmed)
            switch supportedLang {
            case .traditionalChinese:
                self.detectedSourceLanguage = .traditionalChinese
                self.selectedSourceLanguage = .traditionalChinese
                self.selectedTargetLanguage = .english
            case .english:
                self.detectedSourceLanguage = .english
                self.selectedSourceLanguage = .english
                self.selectedTargetLanguage = .traditionalChinese
            case .unsupported:
                self.state = .failed("目前僅支援繁體中文與英文，請選擇繁體中文或英文圖片。")
                self.translatedText = ""
                self.pairedParagraphs = []
                return
            }
        }
        
        self.translationSessionTrigger &+= 1
        await runTranslation(paragraphs: paras, fullText: trimmed, jobId: jobId)
    }
    
    // MARK: - Language Support Determination
    
    public enum SupportedLanguageResult {
        case traditionalChinese
        case english
        case unsupported
    }
    
    public func determineSupportedLanguage(from result: OCRRecognitionResult) -> SupportedLanguageResult {
        return determineSupportedLanguage(text: result.fullText, detected: result.detectedLanguage)
    }
    
    public func determineSupportedLanguage(text: String, detected: AppLanguage? = nil) -> SupportedLanguageResult {
        let lang = detected ?? LanguageDetector.shared.detectLanguage(text: text)
        
        if lang == .simplifiedChinese || lang == .japanese || lang == .korean || lang == .undetermined {
            return .unsupported
        }
        if lang == .traditionalChinese {
            return .traditionalChinese
        }
        if lang == .english {
            return .english
        }
        if lang == .mixed {
            let hanziScalars = text.unicodeScalars.filter { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
            let latinScalars = text.unicodeScalars.filter { ($0.value >= 0x0041 && $0.value <= 0x005A) || ($0.value >= 0x0061 && $0.value <= 0x007A) }
            if hanziScalars.count >= 2 {
                return .traditionalChinese
            } else if latinScalars.count >= 4 {
                return .english
            }
        }
        
        let hanziScalars = text.unicodeScalars.filter { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
        let latinScalars = text.unicodeScalars.filter { ($0.value >= 0x0041 && $0.value <= 0x005A) || ($0.value >= 0x0061 && $0.value <= 0x007A) }
        
        if hanziScalars.count >= 2 {
            let tradChars: Set<Character> = ["這", "個", "說", "點", "國", "實", "麼", "會", "們", "來", "發", "關", "於", "貼", "氣", "歡", "迎", "著", "聽", "訊", "讓", "經", "與", "時", "電", "動", "現", "學", "為", "機", "開", "後", "還", "體", "過", "兩", "對", "當", "樣", "題", "幾", "進", "義", "長", "車", "無", "應", "辦", "法"]
            let simpChars: Set<Character> = ["这", "个", "说", "点", "国", "实", "么", "会", "们", "来", "发", "关", "于", "贴", "气", "欢", "迎", "着", "听", "讯", "让", "经", "与", "时", "电", "动", "现", "学", "为", "机", "开", "后", "还", "体", "过", "两", "对", "当", "样", "题", "几", "进", "义", "长", "车", "无", "应", "办", "法"]
            var tradMatches = 0
            var simpMatches = 0
            for ch in text {
                if tradChars.contains(ch) { tradMatches += 1 }
                if simpChars.contains(ch) { simpMatches += 1 }
            }
            if simpMatches > tradMatches {
                return .unsupported
            }
            return .traditionalChinese
        }
        
        if latinScalars.count >= 5 {
            return .english
        }
        
        return .unsupported
    }
}

// MARK: - Photo Translation View

public struct ScreenshotTranslationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var soundPlayer = SoundPlayer.shared
    @StateObject private var photoUsageManager = PhotoTranslationUsageManager.shared
    @StateObject public var viewModel: PhotoTranslationViewModel
    
    // Media Selection States
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showCameraPicker: Bool = false
    @State private var showCameraPermissionAlert: Bool = false
    
    // Quality & Editing States
    @State private var showEditOriginalSheet: Bool = false
    @State private var copyToastMessage: String? = nil
    @State private var showPaywall: Bool = false
    @State private var showPrivacyConsentSheet: Bool = false
    @State private var showHistorySheet: Bool = false
    @State private var showQuotaExhaustedAlert: Bool = false
    @State private var selectedWordItem: DetectedWordItem? = nil
    
    // UI Display Modes
    public enum DisplayMode: String, CaseIterable {
        case paired = "段落對照"
        case fullText = "全文對照"
    }
    @State private var selectedDisplayMode: DisplayMode = .paired
    
    public init(
        ocrService: ScreenshotOCRServiceProtocol? = nil,
        translationService: TranslationServiceProtocol? = nil,
        viewModel: PhotoTranslationViewModel? = nil
    ) {
        let vm = viewModel ?? PhotoTranslationViewModel(
            ocrService: ocrService,
            translationService: translationService
        )
        self._viewModel = StateObject(wrappedValue: vm)
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 18) {
                        // Header Guidance Card
                        headerCard
                        
                        // Image Picker & Preview Section
                        imagePreviewSection
                        
                        // Status / Progress View
                        if viewModel.state.isLoading {
                            loadingProgressCard
                        }
                        
                        // Multilingual Direction & Control Bar
                        if viewModel.selectedImage != nil || !viewModel.originalText.isEmpty {
                            languageControlBar
                        }
                        
                        // Same Language Warning Card
                        if viewModel.selectedSourceLanguage == viewModel.selectedTargetLanguage && !viewModel.originalText.isEmpty {
                            sameLanguageWarningCard
                        }
                        
                        // Insufficient Content Warning Card
                        if let result = viewModel.recognitionResult, result.isInsufficientContent {
                            insufficientContentWarningCard
                        }
                        
                        // Low Confidence Warning Card
                        if let result = viewModel.recognitionResult, result.isLowConfidence && !result.isInsufficientContent {
                            lowConfidenceWarningCard(result: result)
                        }
                        
                        // Error Card
                        if case .failed(let error) = viewModel.state {
                            errorCard(error: error)
                        }
                        
                        // Results Section
                        if !viewModel.originalText.isEmpty {
                            translationResultSection
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                
                // Toast overlay
                if let toast = copyToastMessage {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.85))
                            .cornerRadius(20)
                            .shadow(radius: 6)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                            .padding(.bottom, 24)
                    }
                    .animation(.easeInOut(duration: 0.3), value: copyToastMessage)
                }
            }
            .navigationTitle("照片與截圖翻譯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        soundPlayer.stopSpeaking(reason: "ScreenshotTranslationView dismissed")
                        dismiss()
                    }
                }
                
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button(action: { showHistorySheet = true }) {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundColor(.purple)
                    }
                    
                    if !premiumManager.isPremium {
                        Button(action: { showPaywall = true }) {
                            HStack(spacing: 2) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 11))
                                Text("PRO")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundColor(.purple)
                        }
                    }
                }
            }
            .sheet(isPresented: $showCameraPicker) {
                CameraPickerView(image: $viewModel.selectedImage) { captured in
                    Task {
                        await viewModel.handlePhotoCaptured(captured)
                    }
                }
            }
            .sheet(isPresented: $showEditOriginalSheet) {
                editOriginalSheet
            }
            .sheet(isPresented: $showHistorySheet) {
                PhotoTranslationHistoryView()
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .photo)
            }
            .sheet(isPresented: $showPrivacyConsentSheet) {
                TranslationPrivacyConsentSheet(
                    onConsentGranted: {
                        Task {
                            await viewModel.retry()
                        }
                    },
                    onConsentDeclined: {
                        viewModel.setFailed("尚未同意語音與即時翻譯隱私說明，功能已暫停。")
                    }
                )
            }
            .alert("需要相機存取權限", isPresented: $showCameraPermissionAlert) {
                Button("前往設定", role: .none) {
                    if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(settingsURL)
                    }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("請至「設定」中允許 EnglishCoach 存取您的相機，以便拍攝英文考卷或書籍進行即時翻譯。")
            }
            .alert("今日免費翻譯次數已用完", isPresented: $showQuotaExhaustedAlert) {
                Button("觀看廣告・增加 10 次") {
                    AdManager.shared.showRewardedAd { sessionID in
                        let _ = photoUsageManager.grantBonusTranslations(count: 10, sessionID: sessionID)
                    }
                }
                Button("升級 PRO", role: .none) {
                    showPaywall = true
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("觀看一支短廣告，即可再獲得 10 次翻譯機會。")
            }
            .sheet(item: $selectedWordItem) { item in
                DetectedWordDetailSheet(item: item)
            }
            .onChange(of: selectedPhotoItem) { newItem in
                print("[PhotoTranslation] Photo picker selection changed")
                guard let newItem = newItem else { return }
                guard photoUsageManager.canTranslate else {
                    self.selectedPhotoItem = nil
                    showQuotaExhaustedAlert = true
                    return
                }
                self.selectedPhotoItem = nil
                Task {
                    await viewModel.handlePhotoSelectionItem(newItem)
                }
            }
            .onAppear {
                viewModel.onViewAppeared()
            }
            .onDisappear {
                viewModel.onViewDisappeared()
                soundPlayer.stopSpeaking(reason: "ScreenshotTranslationView disappeared")
            }
            .attachPhotoTranslationSession(
                source: viewModel.selectedSourceLanguage.localeLanguage,
                target: viewModel.selectedTargetLanguage.localeLanguage,
                trigger: viewModel.translationSessionTrigger,
                onSessionReady: {
                    await viewModel.handleSessionReady()
                }
            )
        }
    }
    
    // MARK: - Subviews
    
    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [.purple.opacity(0.15), .blue.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 44, height: 44)
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 22))
                        .foregroundColor(.purple)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text("照片與截圖翻譯")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text("目前僅支援繁體中文與英文互相翻譯。其他語言暫不支援。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.purple)
                }
                Spacer()
            }
            
            HStack(spacing: 6) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 11, weight: .bold))
                Text("目前方向：")
                    .font(.system(size: 12, weight: .semibold))
                Text(currentDirectionDescription)
                    .font(.system(size: 12, weight: .bold))
                
                Spacer()
                
                if viewModel.isAutoDetectLanguage {
                    Text("自動偵測中")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.purple.opacity(0.15))
                        .foregroundColor(.purple)
                        .cornerRadius(6)
                }
            }
            .foregroundColor(.purple)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(8)
            
            // Daily Quota Metric
            HStack(spacing: 8) {
                Image(systemName: premiumManager.isPremium ? "crown.fill" : "sparkles")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(premiumManager.isPremium ? .purple : .secondary)
                
                if premiumManager.isPremium {
                    Text("PRO 無限翻譯")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.purple)
                } else {
                    Text("今日免費翻譯：\(photoUsageManager.freeRemainingCount) / \(photoUsageManager.maxDailyFreeCount)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(photoUsageManager.freeRemainingCount > 0 ? .primary : .red)
                    
                    if photoUsageManager.rewardedBonusCount > 0 {
                        Text("(廣告額度：+\(photoUsageManager.rewardedBonusCount))")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.purple)
                    }
                }
                
                Spacer()
                
                if !premiumManager.isPremium && photoUsageManager.canClaimRewardedAd() {
                    Button(action: {
                        AdManager.shared.showRewardedAd { sessionID in
                            let _ = photoUsageManager.grantBonusTranslations(count: 10, sessionID: sessionID)
                        }
                    }) {
                        HStack(spacing: 3) {
                            Image(systemName: "play.circle.fill")
                            Text("觀看廣告・增加 10 次")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.purple.opacity(0.12))
                        .cornerRadius(6)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(.tertiarySystemGroupedBackground))
            .cornerRadius(8)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
    }
    
    private var currentDirectionDescription: String {
        if viewModel.selectedSourceLanguage == .traditionalChinese {
            return "繁體中文 → 英文"
        } else {
            return "英文 → 繁體中文"
        }
    }
    
    private var imagePreviewSection: some View {
        VStack(spacing: 14) {
            if let image = viewModel.selectedImage {
                VStack(spacing: 10) {
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 240)
                            .cornerRadius(16)
                            .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 3)
                    }
                    
                    HStack(spacing: 12) {
                        Button(action: checkCameraPermissionAndOpen) {
                            HStack(spacing: 4) {
                                Image(systemName: "camera.fill")
                                Text("重新拍攝")
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.purple)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(10)
                        }
                        
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack(spacing: 4) {
                                Image(systemName: "photo.on.rectangle.angled")
                                Text("更換照片")
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.purple)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(10)
                        }
                    }
                }
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 40))
                        .foregroundColor(.purple)
                    
                    Text("選取或拍攝照片以開始翻譯")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text("支援相機直接拍攝或相簿匯入（貼文、考題、書籍、筆記、標誌）")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                    
                    HStack(spacing: 14) {
                        Button(action: checkCameraPermissionAndOpen) {
                            HStack(spacing: 6) {
                                Image(systemName: "camera.fill")
                                Text("相機拍攝")
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                            .cornerRadius(12)
                            .shadow(color: Color.purple.opacity(0.3), radius: 4, x: 0, y: 2)
                        }
                        
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack(spacing: 6) {
                                Image(systemName: "photo.fill")
                                Text("相簿選取")
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.purple)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Color.purple.opacity(0.12))
                            .cornerRadius(12)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(Color.purple.opacity(0.04))
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                        .foregroundColor(Color.purple.opacity(0.3))
                )
            }
        }
    }
    
    // MARK: - Language Control Bar
    
    private var languageControlBar: some View {
        HStack(spacing: 10) {
            Button(action: {
                viewModel.swapLanguagesAndRetranslate()
            }) {
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Text(viewModel.selectedSourceLanguage == .traditionalChinese ? "🇹🇼" : "🇺🇸")
                            .font(.system(size: 13))
                        Text(viewModel.selectedSourceLanguage == .traditionalChinese ? "繁體中文" : "英文")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(viewModel.selectedSourceLanguage == .traditionalChinese ? .purple : .indigo)
                    
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.purple)
                        .padding(6)
                        .background(Color.purple.opacity(0.15))
                        .clipShape(Circle())
                    
                    HStack(spacing: 4) {
                        Text(viewModel.selectedTargetLanguage == .traditionalChinese ? "🇹🇼" : "🇺🇸")
                            .font(.system(size: 13))
                        Text(viewModel.selectedTargetLanguage == .traditionalChinese ? "繁體中文" : "英文")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(viewModel.selectedTargetLanguage == .traditionalChinese ? .purple : .indigo)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .shadow(color: Color.black.opacity(0.03), radius: 3, x: 0, y: 1)
            }
            .buttonStyle(PlainButtonStyle())
            
            Spacer()
            
            Button(action: {
                viewModel.editableOriginalText = viewModel.originalText
                showEditOriginalSheet = true
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.pencil")
                    Text("編輯原文")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.purple)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.purple.opacity(0.1))
                .cornerRadius(10)
            }
        }
    }
    
    // MARK: - Loading Progress Card
    
    @ViewBuilder
    private var loadingProgressCard: some View {
        HStack(spacing: 14) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .purple))
                .scaleEffect(1.1)
            
            VStack(alignment: .leading, spacing: 3) {
                switch viewModel.state {
                case .loadingPhoto:
                    Text("正在讀取選取之圖片...")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    Text("解碼並載入圖片資料中")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        
                case .recognizingText:
                    Text("正在辨識圖片文字...")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    Text("使用高精準度神經網路自動分析語言與段落")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        
                case .waitingForTranslationSession:
                    Text("正在準備 Apple 翻譯服務 (\(viewModel.selectedSourceLanguage.displayName) → \(viewModel.selectedTargetLanguage.displayName))...")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.purple)
                    Text("離線神經網路模型初始化中，請稍候...")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        
                case .translating:
                    Text("正在進行雙語翻譯 (Apple Translation)...")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    Text("目標語言：\(viewModel.selectedTargetLanguage.displayName)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        
                default:
                    EmptyView()
                }
            }
            Spacer()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.purple.opacity(0.15), lineWidth: 1)
        )
    }
    
    private var sameLanguageWarningCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle.fill")
                .foregroundColor(.blue)
                .font(.system(size: 20))
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("來源與目標語言相同")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                Text("來源與目標語言皆為「\(viewModel.selectedSourceLanguage.displayName)」，無需翻譯。請更換目標語言。")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color.blue.opacity(0.1))
        .cornerRadius(16)
    }
    
    private var insufficientContentWarningCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.system(size: 20))
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("辨識文字過短或為零碎雜訊")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                Text("圖片中僅辨識出少數數字、帳號或按鈕標籤。建議重新拍攝清晰本文，或點擊右上角「編輯原文」手動輸入文字以執行翻譯。")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(16)
    }
    
    private func lowConfidenceWarningCard(result: OCRRecognitionResult) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(Color(red: 0.85, green: 0.65, blue: 0.13))
                .font(.system(size: 20))
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("辨識信心值較低提示")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                Text("目前平均辨識信心值為 \(Int(result.averageConfidence * 100))%，圖片中可能含有模糊字元。建議點擊「編輯原文」校對內容，確保翻譯品質。")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color.yellow.opacity(0.12))
        .cornerRadius(16)
    }
    
    private func errorCard(error: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.orange)
                .font(.system(size: 20))
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("處理提示")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                
                if viewModel.canRetryTranslation || viewModel.pendingPhoto != nil {
                    Button(action: {
                        Task {
                            await viewModel.retry()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise")
                            Text("重試處理")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.purple)
                        .cornerRadius(8)
                    }
                    .padding(.top, 4)
                }
            }
            Spacer()
        }
        .padding(14)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(16)
    }
    
    // MARK: - Translation Result Section
    
    private var translationResultSection: some View {
        VStack(spacing: 16) {
            HStack {
                Picker("對照模式", selection: $selectedDisplayMode) {
                    ForEach(DisplayMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                
                Spacer()
                
                if !viewModel.translatedText.isEmpty {
                    speechTopBarButton(
                        text: viewModel.translatedText,
                        languageCode: viewModel.targetSpeechLanguageCode,
                        label: "朗讀譯文"
                    )
                }
            }
            
            if selectedDisplayMode == .paired {
                pairedParagraphsView
            } else {
                fullTextCardsView
            }
            
            detectedWordsReviewSection
            
            copyActionButtons
        }
    }
    
    private var pairedParagraphsView: some View {
        VStack(spacing: 14) {
            ForEach(viewModel.pairedParagraphs) { item in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center) {
                        Text("\(flagForLanguage(viewModel.selectedSourceLanguage)) [段落 \(item.id + 1)] - \(viewModel.selectedSourceLanguage.displayName)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.purple)
                        Spacer()
                        if !item.original.isEmpty {
                            speechButton(
                                text: item.original,
                                languageCode: viewModel.sourceSpeechLanguageCode,
                                label: "朗讀原文"
                            )
                        }
                    }
                    
                    Text(item.original)
                        .font(.system(size: 15, design: .rounded))
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Divider()
                        .padding(.vertical, 2)
                    
                    HStack(alignment: .center) {
                        Text("\(flagForLanguage(viewModel.selectedTargetLanguage)) \(viewModel.selectedTargetLanguage.displayName) 譯文")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.secondary)
                        Spacer()
                        if !item.translation.isEmpty {
                            speechButton(
                                text: item.translation,
                                languageCode: viewModel.targetSpeechLanguageCode,
                                label: "朗讀譯文"
                            )
                        }
                    }
                    
                    Text(item.translation.isEmpty ? "翻譯中..." : item.translation)
                        .font(.system(size: 15, design: .rounded))
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(14)
            }
        }
    }
    
    private var fullTextCardsView: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    Text("\(flagForLanguage(viewModel.selectedSourceLanguage)) \(viewModel.selectedSourceLanguage.displayName) 原文")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.purple)
                    Spacer()
                    if !viewModel.originalText.isEmpty {
                        speechButton(
                            text: viewModel.originalText,
                            languageCode: viewModel.sourceSpeechLanguageCode,
                            label: "朗讀原文"
                        )
                    }
                }
                Text(viewModel.originalText)
                    .font(.system(size: 15, design: .rounded))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(14)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    Text("\(flagForLanguage(viewModel.selectedTargetLanguage)) \(viewModel.selectedTargetLanguage.displayName) 譯文")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                    Spacer()
                    if !viewModel.translatedText.isEmpty {
                        speechButton(
                            text: viewModel.translatedText,
                            languageCode: viewModel.targetSpeechLanguageCode,
                            label: "朗讀譯文"
                        )
                    }
                }
                Text(viewModel.translatedText.isEmpty ? "翻譯中..." : viewModel.translatedText)
                    .font(.system(size: 15, design: .rounded))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(14)
        }
    }
    
    private var copyActionButtons: some View {
        HStack(spacing: 12) {
            Button(action: {
                let combined = "【\(viewModel.selectedSourceLanguage.displayName)原文】\n\(viewModel.originalText)\n\n【\(viewModel.selectedTargetLanguage.displayName)翻譯】\n\(viewModel.translatedText)"
                copyToClipboard(text: combined, label: "已複製完整雙語對照內容")
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "doc.on.doc.fill")
                    Text("複製完整雙語對照")
                }
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.purple)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.purple.opacity(0.1))
                .cornerRadius(12)
            }
        }
    }
    
    // MARK: - Phase 14: Detected Words Review Section
    
    private var detectedWordsReviewSection: some View {
        let words = extractDetectedWords()
        return Group {
            if !words.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "character.book.closed.fill")
                            .foregroundColor(.purple)
                        Text("選取單字加入複習")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                        Spacer()
                        Text("點擊查看釋義與發音")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(words) { item in
                                Button(action: {
                                    selectedWordItem = item
                                }) {
                                    HStack(spacing: 4) {
                                        Text(item.word)
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        if item.isToeic {
                                            Text("TOEIC")
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundColor(.purple)
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 1)
                                                .background(Color.purple.opacity(0.15))
                                                .cornerRadius(4)
                                        }
                                        Image(systemName: "plus.circle")
                                            .font(.system(size: 11))
                                            .foregroundColor(.purple)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.secondarySystemGroupedBackground))
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(item.isToeic ? Color.purple.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                .padding(14)
                .background(Color.purple.opacity(0.06))
                .cornerRadius(14)
            }
        }
    }
    
    private func extractDetectedWords() -> [DetectedWordItem] {
        let textToScan = (viewModel.selectedSourceLanguage == .english) ? viewModel.originalText : viewModel.translatedText
        guard !textToScan.isEmpty else { return [] }
        
        let pattern = "[a-zA-Z]{3,}"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsString = textToScan as NSString
        let matches = regex.matches(in: textToScan, range: NSRange(location: 0, length: nsString.length))
        
        var seen = Set<String>()
        var result: [DetectedWordItem] = []
        
        for match in matches {
            let rawWord = nsString.substring(with: match.range).lowercased()
            guard !seen.contains(rawWord) else { continue }
            seen.insert(rawWord)
            
            let foundWord = DatabaseManager.shared.findWord(byText: rawWord)
            let isToeic = (foundWord != nil)
            let toeicId = foundWord?.id
            let translation = foundWord?.translation ?? ""
            let phonetic = foundWord?.phonetic ?? ""
            
            let contextSentence = viewModel.pairedParagraphs.first(where: {
                $0.original.lowercased().contains(rawWord) || $0.translation.lowercased().contains(rawWord)
            })?.original ?? viewModel.originalText
            
            let contextTrans = viewModel.pairedParagraphs.first(where: {
                $0.original.lowercased().contains(rawWord) || $0.translation.lowercased().contains(rawWord)
            })?.translation ?? viewModel.translatedText
            
            result.append(DetectedWordItem(
                word: rawWord,
                phonetic: phonetic,
                translation: translation,
                isToeic: isToeic,
                toeicWordId: toeicId,
                sourceSentence: contextSentence,
                sourceTranslation: contextTrans
            ))
            
            if result.count >= 20 { break }
        }
        return result
    }
    
    // MARK: - Edit Original Text Sheet
    
    @ViewBuilder
    private var editOriginalSheet: some View {
        NavigationView {
            VStack(spacing: 16) {
                HStack {
                    Text("您可以手動修正 OCR 辨識文字、刪除多餘介面雜訊，或調整段落後重新翻譯。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 8)
                
                TextEditor(text: $viewModel.editableOriginalText)
                    .font(.system(size: 15))
                    .padding(8)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                
                HStack(spacing: 12) {
                    if let raw = viewModel.recognitionResult?.rawFullText, !raw.isEmpty {
                        Button("還原為完整原始辨識文字") {
                            viewModel.editableOriginalText = raw
                        }
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("編輯辨識原文")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        showEditOriginalSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存並重新翻譯") {
                        showEditOriginalSheet = false
                        Task {
                            await viewModel.applyEditedTextAndRetranslate(viewModel.editableOriginalText)
                        }
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.purple)
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func checkCameraPermissionAndOpen() {
        guard photoUsageManager.canTranslate else {
            showQuotaExhaustedAlert = true
            return
        }
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            viewModel.setFailed("目前裝置或模擬器不支援相機拍照，請直接使用相簿選取照片。")
            return
        }
        
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            showCameraPicker = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        self.showCameraPicker = true
                    } else {
                        self.showCameraPermissionAlert = true
                    }
                }
            }
        case .denied, .restricted:
            showCameraPermissionAlert = true
        @unknown default:
            showCameraPicker = true
        }
    }
    
    // MARK: - Speech Playback
    
    private func isSpeaking(text: String) -> Bool {
        soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == text
    }
    
    private func toggleSpeech(for text: String, languageCode: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        if isSpeaking(text: trimmed) {
            soundPlayer.stopSpeaking(reason: "User tapped to stop speech")
        } else {
            soundPlayer.stopSpeaking(reason: "Stop previous speech before starting new speech")
            soundPlayer.speak(trimmed, language: languageCode)
        }
    }
    
    @ViewBuilder
    private func speechButton(text: String, languageCode: String, label: String) -> some View {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let active = isSpeaking(text: trimmed)
        Button(action: {
            toggleSpeech(for: trimmed, languageCode: languageCode)
        }) {
            HStack(spacing: 3) {
                Image(systemName: active ? "stop.circle.fill" : "speaker.wave.2.circle.fill")
                    .font(.system(size: 15))
                Text(active ? "停止" : label)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundColor(active ? .red : .purple)
        }
        .accessibilityLabel(active ? "停止朗讀" : label)
    }
    
    @ViewBuilder
    private func speechTopBarButton(text: String, languageCode: String, label: String) -> some View {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let active = isSpeaking(text: trimmed)
        Button(action: {
            toggleSpeech(for: trimmed, languageCode: languageCode)
        }) {
            HStack(spacing: 4) {
                Image(systemName: active ? "stop.fill" : "speaker.wave.2.fill")
                Text(active ? "停止" : label)
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(active ? Color.red : Color.purple)
            .cornerRadius(8)
        }
        .accessibilityLabel(active ? "停止朗讀" : label)
    }
    
    private func copyToClipboard(text: String, label: String) {
        UIPasteboard.general.string = text
        copyToastMessage = label
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if copyToastMessage == label {
                copyToastMessage = nil
            }
        }
    }
    
    private func flagForLanguage(_ lang: AppLanguage) -> String {
        switch lang {
        case .traditionalChinese: return "🇹🇼"
        case .simplifiedChinese: return "🇨🇳"
        case .english: return "🇺🇸"
        case .japanese: return "🇯🇵"
        case .korean: return "🇰🇷"
        case .mixed: return "🌐"
        case .undetermined: return "❓"
        }
    }
}

// MARK: - Unified Typealias
public typealias PhotoTranslationView = ScreenshotTranslationView

// MARK: - iOS 18+ Apple Translation Session Integration

#if canImport(Translation)
@available(iOS 18.0, *)
private struct PhotoTranslationDualSessionModifier: ViewModifier {
    let source: Locale.Language?
    let target: Locale.Language?
    let trigger: Int
    var onSessionReady: (() async -> Void)? = nil
    
    @State private var forwardConfig: TranslationSession.Configuration? = nil
    @State private var reverseConfig: TranslationSession.Configuration? = nil
    
    private let zhLocale = Locale.Language(identifier: "zh-Hant")
    private let enLocale = Locale.Language(identifier: "en-US")
    
    func body(content: Content) -> some View {
        content
            .translationTask(forwardConfig) { session in
                #if DEBUG
                print("[DEBUG Translation] Forward Session 建立完成: zh-Hant -> en-US, time = \(Date())")
                #endif
                AppleTranslationService.shared.registerSession(session, source: zhLocale, target: enLocale)
                if let onReady = onSessionReady {
                    await onReady()
                }
                do {
                    try await Task.sleep(nanoseconds: 86400 * 1_000_000_000)
                } catch {
                    #if DEBUG
                    print("[DEBUG Translation] Forward Session sleep cancelled")
                    #endif
                }
            }
            .translationTask(reverseConfig) { session in
                #if DEBUG
                print("[DEBUG Translation] Reverse Session 建立完成: en-US -> zh-Hant, time = \(Date())")
                #endif
                AppleTranslationService.shared.registerSession(session, source: enLocale, target: zhLocale)
                if let onReady = onSessionReady {
                    await onReady()
                }
                do {
                    try await Task.sleep(nanoseconds: 86400 * 1_000_000_000)
                } catch {
                    #if DEBUG
                    print("[DEBUG Translation] Reverse Session sleep cancelled")
                    #endif
                }
            }
            .onAppear {
                initConfigurations()
            }
            .onChange(of: trigger) { _ in
                ensureConfigurations()
            }
            .onChange(of: source) { _ in
                ensureConfigurations()
            }
            .onChange(of: target) { _ in
                ensureConfigurations()
            }
    }
    
    private func initConfigurations() {
        if forwardConfig == nil {
            forwardConfig = TranslationSession.Configuration(source: zhLocale, target: enLocale)
        }
        if reverseConfig == nil {
            reverseConfig = TranslationSession.Configuration(source: enLocale, target: zhLocale)
        }
    }
    
    private func ensureConfigurations() {
        if !AppleTranslationService.shared.hasSession(from: zhLocale, to: enLocale) {
            forwardConfig = TranslationSession.Configuration(source: zhLocale, target: enLocale)
        }
        if !AppleTranslationService.shared.hasSession(from: enLocale, to: zhLocale) {
            reverseConfig = TranslationSession.Configuration(source: enLocale, target: zhLocale)
        }
    }
}
#endif

public extension View {
    @ViewBuilder
    func attachPhotoTranslationSession(
        source: Locale.Language?,
        target: Locale.Language?,
        trigger: Int,
        onSessionReady: @escaping () async -> Void
    ) -> some View {
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            modifier(PhotoTranslationDualSessionModifier(source: source, target: target, trigger: trigger, onSessionReady: onSessionReady))
        } else {
            self
        }
        #else
        self
        #endif
    }
}

// MARK: - Phase 14: Detected Word Detail & Save Sheet

public struct DetectedWordDetailSheet: View {
    public let item: DetectedWordItem
    @Environment(\.dismiss) private var dismiss
    @State private var isSaved: Bool = false
    @State private var saveFeedback: String? = nil
    
    public init(item: DetectedWordItem) {
        self.item = item
    }
    
    public var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Word Card
                VStack(spacing: 8) {
                    HStack {
                        Text(item.word)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        if item.isToeic {
                            Text("TOEIC 官方單字 (ID: #\(item.toeicWordId ?? 0))")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.purple)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.purple.opacity(0.12))
                                .cornerRadius(6)
                        } else {
                            Text("個人自訂生字")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(.systemGray5))
                                .cornerRadius(6)
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            SoundPlayer.shared.speakWord(item.word)
                        }) {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.purple)
                                .padding(10)
                                .background(Color.purple.opacity(0.12))
                                .clipShape(Circle())
                        }
                    }
                    
                    if !item.phonetic.isEmpty {
                        HStack {
                            Text(item.phonetic)
                                .font(.system(size: 15, design: .serif))
                                .foregroundColor(.purple)
                            Spacer()
                        }
                    }
                    
                    if !item.translation.isEmpty {
                        HStack {
                            Text(item.translation)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.primary)
                            Spacer()
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // Context Sentence Card
                if !item.sourceSentence.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("📷 截圖辨識上下文：")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.secondary)
                        Text(item.sourceSentence)
                            .font(.system(size: 14))
                            .foregroundColor(.primary)
                        
                        if !item.sourceTranslation.isEmpty {
                            Divider()
                            Text(item.sourceTranslation)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                }
                
                // Add to Review Button
                Button(action: {
                    let saved = DatabaseManager.shared.saveUserWord(
                        word: item.word,
                        phonetic: item.phonetic,
                        translation: item.translation,
                        sourceSentence: item.sourceSentence,
                        sourceTranslation: item.sourceTranslation,
                        toeicWordId: item.toeicWordId,
                        isToeicWord: item.isToeic
                    )
                    if saved != nil {
                        isSaved = true
                        saveFeedback = "已成功加入個人單字複習清單！"
                    }
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: isSaved ? "checkmark.circle.fill" : "bookmark.fill")
                        Text(isSaved ? "已加入複習清單" : "加入個人單字複習清單")
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(isSaved ? Color.green : Color.purple)
                    .cornerRadius(14)
                }
                .disabled(isSaved)
                
                if let feedback = saveFeedback {
                    Text(feedback)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.green)
                }
                
                Spacer()
            }
            .padding(20)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("單字釋義與收藏")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") {
                        dismiss()
                    }
                    .foregroundColor(.purple)
                }
            }
        }
    }
}

