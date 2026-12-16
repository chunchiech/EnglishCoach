import SwiftUI
import Speech
import AVFoundation
#if canImport(Translation)
import Translation
#endif

// MARK: - Translation Direction

public enum TranslationDirection: String, CaseIterable, Identifiable {
    case englishToChinese = "en_to_zh"
    case chineseToEnglish = "zh_to_en"
    
    public var id: String { rawValue }
    
    public var sourceTitle: String {
        switch self {
        case .englishToChinese: return "英文 (US)"
        case .chineseToEnglish: return "繁體中文"
        }
    }
    
    public var targetTitle: String {
        switch self {
        case .englishToChinese: return "繁體中文"
        case .chineseToEnglish: return "英文 (US)"
        }
    }
    
    public var sourceFlag: String {
        switch self {
        case .englishToChinese: return "🇺🇸"
        case .chineseToEnglish: return "🇹🇼"
        }
    }
    
    public var targetFlag: String {
        switch self {
        case .englishToChinese: return "🇹🇼"
        case .chineseToEnglish: return "🇺🇸"
        }
    }
    
    public var sourceLocale: Locale {
        switch self {
        case .englishToChinese: return Locale(identifier: "en-US")
        case .chineseToEnglish: return Locale(identifier: "zh-TW")
        }
    }
    
    public var targetLocale: Locale {
        switch self {
        case .englishToChinese: return Locale(identifier: "zh-TW")
        case .chineseToEnglish: return Locale(identifier: "en-US")
        }
    }
    
    public var sourceLanguage: Locale.Language {
        switch self {
        case .englishToChinese: return Locale.Language(identifier: "en-US")
        case .chineseToEnglish: return Locale.Language(identifier: "zh-Hant")
        }
    }
    
    public var targetLanguage: Locale.Language {
        switch self {
        case .englishToChinese: return Locale.Language(identifier: "zh-Hant")
        case .chineseToEnglish: return Locale.Language(identifier: "en-US")
        }
    }
    
    public var sourceSpeechLanguageCode: String {
        switch self {
        case .englishToChinese: return "en-US"
        case .chineseToEnglish: return "zh-TW"
        }
    }
    
    public var targetSpeechLanguageCode: String {
        switch self {
        case .englishToChinese: return "zh-TW"
        case .chineseToEnglish: return "en-US"
        }
    }
    
    public mutating func toggle() {
        self = (self == .englishToChinese) ? .chineseToEnglish : .englishToChinese
    }
}

// MARK: - Voice Translation ViewModel

@MainActor
public final class VoiceTranslationViewModel: ObservableObject {
    @Published public var direction: TranslationDirection = .englishToChinese
    @Published public var recognizedText: String = ""
    @Published public var translatedText: String = ""
    @Published public var isTranslating: Bool = false
    @Published public var isMockResult: Bool = false
    @Published public var statusMessage: String? = nil
    @Published public var errorMessage: String? = nil
    @Published public var permissionDenied: Bool = false
    @Published public var showSettingsAlert: Bool = false
    @Published public var isOfflineModelMissing: Bool = false
    @Published public var isCopied: Bool = false
    @Published public var pendingTextToTranslate: String? = nil
    @Published public var showPaywall: Bool = false
    @Published public var showQuotaExhaustedDialog: Bool = false
    @Published public var showQuotaFinishedDialog: Bool = false
    @Published public private(set) var isClaimingReward: Bool = false
    @Published public var showPrivacyConsentSheet: Bool = false
    
    // Request tracking & triggers for race condition prevention
    @Published public private(set) var currentRequestID: UUID = UUID()
    @Published public private(set) var translationTriggerCount: Int = 0
    
    public let speechManager: SpeechRecognitionServiceProtocol
    public let soundPlayer: SoundPlayer
    public let appleTranslationService: TranslationServiceProtocol
    public let mockTranslationService: TranslationServiceProtocol
    public let usageManager: VoiceTranslationUsageManager
    
    public var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    
    public var isIOS18Available: Bool {
        if #available(iOS 18.0, *) {
            return true
        } else {
            return false
        }
    }
    
    public init(
        speechManager: SpeechRecognitionServiceProtocol,
        soundPlayer: SoundPlayer,
        appleTranslationService: TranslationServiceProtocol,
        mockTranslationService: TranslationServiceProtocol,
        usageManager: VoiceTranslationUsageManager? = nil
    ) {
        self.speechManager = speechManager
        self.soundPlayer = soundPlayer
        self.appleTranslationService = appleTranslationService
        self.mockTranslationService = mockTranslationService
        self.usageManager = usageManager ?? VoiceTranslationUsageManager.shared
    }
    
    public convenience init(
        speechManager: SpeechRecognitionServiceProtocol? = nil,
        soundPlayer: SoundPlayer? = nil,
        appleTranslationService: TranslationServiceProtocol? = nil,
        mockTranslationService: TranslationServiceProtocol? = nil,
        usageManager: VoiceTranslationUsageManager? = nil
    ) {
        self.init(
            speechManager: speechManager ?? SpeechRecognizerManager.shared,
            soundPlayer: soundPlayer ?? SoundPlayer.shared,
            appleTranslationService: appleTranslationService ?? AppleTranslationService.shared,
            mockTranslationService: mockTranslationService ?? MockTranslationService(),
            usageManager: usageManager ?? VoiceTranslationUsageManager.shared
        )
    }
    
    public func checkInitialStatus() async {
        let status = speechManager.checkPermissionStatus()
        permissionDenied = (status == .denied || status == .restricted)
        
        if !isSimulator && isIOS18Available {
            let availability = await appleTranslationService.checkAvailability(
                from: direction.sourceLanguage,
                to: direction.targetLanguage
            )
            isOfflineModelMissing = (availability == .supported)
        }
    }
    
    public func toggleDirection() {
        direction.toggle()
        currentRequestID = UUID() // Invalidate any in-flight requests immediately
        pendingTextToTranslate = nil
        isTranslating = false
        statusMessage = nil
        soundPlayer.stopSpeaking()
        
        // Swap recognized and translated text smoothly if both exist
        if !recognizedText.isEmpty && !translatedText.isEmpty {
            let cleanTranslated = translatedText
                .replacingOccurrences(of: "[模擬翻譯] 繁體中文：", with: "")
                .replacingOccurrences(of: "[Mock Translation] English: ", with: "")
            let temp = recognizedText
            recognizedText = cleanTranslated
            translatedText = temp
            isMockResult = false
        }
        
        Task {
            await checkInitialStatus()
        }
    }
    
    public func toggleRecording() {
        if speechManager.isRecording {
            Task {
                await stopAndTranslate()
            }
        } else {
            // Check affirmative privacy consent before starting
            guard TranslationPrivacyManager.shared.isConsentGranted else {
                showPrivacyConsentSheet = true
                return
            }
            
            // Check free daily quota before initiating recording
            if !usageManager.canTranslate {
                showQuotaFinishedDialog = true
                return
            }
            Task {
                await startRecording()
            }
        }
    }
    
    public func claimRewardedTranslations(adService: AdServiceProtocol? = nil) {
        guard !isClaimingReward else { return }
        
        let service = adService ?? AdManager.shared
        
        guard usageManager.canClaimRewardedTranslations else {
            if usageManager.isPremiumUser {
                statusMessage = "您已是 PRO 尊榮會員，享有無限語音翻譯。"
            } else if !usageManager.isDailyLimitReached {
                statusMessage = "您尚有免費語音翻譯額度，可直接使用。"
            } else {
                errorMessage = "今日語音獎勵已達上限，請明日再試或升級 PRO。"
            }
            return
        }
        
        errorMessage = nil
        statusMessage = nil
        
        guard service.isRewardedAdReady else {
            service.loadRewardedAd()
            errorMessage = "廣告載入中，請稍候重試。"
            return
        }
        
        isClaimingReward = true
        var didEarnReward = false
        service.showRewardedAd(from: nil, onRewardEarned: { [weak self] sessionID in
            guard let self = self else { return }
            let success = self.usageManager.grantBonusVoiceTranslations(count: 10, sessionID: sessionID)
            if success {
                didEarnReward = true
                self.statusMessage = "🎉 已解鎖額外 10 句語音翻譯！"
                self.errorMessage = nil
            } else {
                self.errorMessage = "獎勵領取失敗或今日獎勵已達上限。"
            }
        }, onDismissed: { [weak self] in
            guard let self = self else { return }
            self.isClaimingReward = false
            if !didEarnReward && self.errorMessage == nil {
                self.errorMessage = "未能完成廣告觀看，無法獲得額外額度。"
            }
        })
    }
    
    public func startRecording() async {
        soundPlayer.stopSpeaking()
        errorMessage = nil
        
        guard TranslationPrivacyManager.shared.isConsentGranted else {
            showPrivacyConsentSheet = true
            return
        }
        
        let status = speechManager.checkPermissionStatus()
        if status == .denied || status == .restricted {
            permissionDenied = true
            showSettingsAlert = true
            return
        }
        
        let granted = await speechManager.requestPermissions()
        guard granted else {
            permissionDenied = true
            showSettingsAlert = true
            return
        }
        
        permissionDenied = false
        recognizedText = ""
        translatedText = ""
        statusMessage = "正在聆聽中... 請開始說話"
        
        do {
            try await speechManager.startRecording(locale: direction.sourceLocale)
        } catch {
            errorMessage = error.localizedDescription
            statusMessage = nil
        }
    }
    
    public func stopAndTranslate() async {
        let finalTranscript = speechManager.stopRecording()
        let textToTranslate = finalTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if textToTranslate.isEmpty {
            if recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errorMessage = "未偵測到清晰語音，請靠近麥克風再試一次。"
                statusMessage = nil
                return
            } else {
                await translate(text: recognizedText)
            }
        } else {
            recognizedText = textToTranslate
            await translate(text: textToTranslate)
        }
    }
    
    public func translate(text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        guard TranslationPrivacyManager.shared.isConsentGranted else {
            showPrivacyConsentSheet = true
            isTranslating = false
            return
        }
        
        if self.recognizedText.isEmpty {
            self.recognizedText = trimmed
        }
        
        // Check free quota before starting translation
        guard usageManager.canTranslate else {
            showQuotaFinishedDialog = true
            isTranslating = false
            return
        }
        
        let requestID = UUID()
        self.currentRequestID = requestID
        self.isTranslating = true
        self.statusMessage = "正在進行翻譯..."
        self.errorMessage = nil
        
        // In simulator or older iOS versions, use Mock translation with clear indication
        if isSimulator || !isIOS18Available {
            defer {
                if self.currentRequestID == requestID {
                    self.isTranslating = false
                    self.statusMessage = nil
                }
            }
            do {
                let result = try await mockTranslationService.translate(
                    text: trimmed,
                    from: direction.sourceLanguage,
                    to: direction.targetLanguage
                )
                guard self.currentRequestID == requestID else { return }
                translatedText = result.text
                isMockResult = result.isMock
            } catch {
                guard self.currentRequestID == requestID else { return }
                errorMessage = error.localizedDescription
            }
            return
        }
        
        // On iOS 18+ Real Device:
        // Set pendingTextToTranslate and increment trigger count to activate .translationTask
        self.pendingTextToTranslate = trimmed
        self.translationTriggerCount &+= 1
    }
    
    #if canImport(Translation)
    @available(iOS 18.0, *)
    public func translateWithAppleSession(_ session: TranslationSession) async {
        let text = (pendingTextToTranslate ?? recognizedText).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            isTranslating = false
            statusMessage = nil
            return
        }
        
        let requestID = self.currentRequestID
        isTranslating = true
        statusMessage = "正在進行 Apple 翻譯..."
        errorMessage = nil
        
        defer {
            // ALWAYS guarantee that isTranslating is reset and pending text is cleared,
            // even if the task is cancelled, timed out, or thrown!
            if self.currentRequestID == requestID {
                self.isTranslating = false
                self.pendingTextToTranslate = nil
                self.statusMessage = nil
            }
        }
        
        do {
            // Safety timeout: 12 seconds to prevent infinite hanging if model download stalls or network fails
            let response = try await withThrowingTaskGroup(of: TranslationSession.Response.self) { group in
                group.addTask {
                    return try await session.translate(text)
                }
                group.addTask {
                    try await Task.sleep(nanoseconds: 12_000_000_000)
                    throw TranslationError.translationFailed("翻譯請求逾時（12 秒），離線語言模型可能尚未下載完成或網路不穩。請點擊重試。")
                }
                let firstResult = try await group.next()!
                group.cancelAll()
                return firstResult
            }
            
            // Prevent stale results from overwriting newer user requests or toggled directions
            guard self.currentRequestID == requestID else { return }
            
            let trimmedResult = response.targetText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedResult.isEmpty else {
                errorMessage = "翻譯結果為空，請重試。"
                return
            }
            
            translatedText = response.targetText
            isMockResult = false
            errorMessage = nil
            
            // Deduct usage quota ONLY on real non-mock, non-empty successful translation
            usageManager.recordSuccessfulTranslation(requestID: requestID)
        } catch is CancellationError {
            // Task cancelled intentionally (e.g. user toggled direction or cleared)
            return
        } catch {
            guard self.currentRequestID == requestID else { return }
            errorMessage = "Apple 翻譯失敗: \(error.localizedDescription)"
        }
    }
    #endif
    
    public func retryTranslation() async {
        let text = (!recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? recognizedText : (pendingTextToTranslate ?? "")).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard usageManager.canTranslate else {
            showPaywall = true
            return
        }
        errorMessage = nil
        await translate(text: text)
    }
    
    public func speakOriginal() {
        let text = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == text {
            soundPlayer.stopSpeaking()
        } else {
            soundPlayer.speak(text, language: direction.sourceSpeechLanguageCode)
        }
    }
    
    public func speakTranslation() {
        let text = translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == text {
            soundPlayer.stopSpeaking()
        } else {
            soundPlayer.speak(text, language: direction.targetSpeechLanguageCode)
        }
    }
    
    public func copyTranslation() {
        let text = translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        UIPasteboard.general.string = text
        isCopied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.isCopied = false
        }
    }
    
    public func clearAll() {
        currentRequestID = UUID()
        pendingTextToTranslate = nil
        if speechManager.isRecording {
            speechManager.cancelRecording()
        }
        soundPlayer.stopSpeaking()
        recognizedText = ""
        translatedText = ""
        errorMessage = nil
        statusMessage = nil
        isTranslating = false
        isMockResult = false
    }
}

// MARK: - Translation Task Modifier (iOS 18.0+)

#if canImport(Translation)
@available(iOS 18.0, *)
private struct TranslationTaskHandlerModifier: ViewModifier {
    @ObservedObject var viewModel: VoiceTranslationViewModel
    @State private var translationConfig: TranslationSession.Configuration? = nil
    @State private var configuredDirection: TranslationDirection? = nil
    
    func body(content: Content) -> some View {
        content
            .translationTask(translationConfig) { session in
                AppleTranslationService.shared.registerSession(session)
                await viewModel.translateWithAppleSession(session)
            }
            .onChange(of: viewModel.direction) { newDirection in
                // Immediate configuration update upon direction toggle
                configuredDirection = newDirection
                translationConfig = TranslationSession.Configuration(
                    source: newDirection.sourceLanguage,
                    target: newDirection.targetLanguage
                )
            }
            .onChange(of: viewModel.translationTriggerCount) { _ in
                guard let text = viewModel.pendingTextToTranslate, !text.isEmpty else { return }
                
                if translationConfig == nil || configuredDirection != viewModel.direction {
                    configuredDirection = viewModel.direction
                    translationConfig = TranslationSession.Configuration(
                        source: viewModel.direction.sourceLanguage,
                        target: viewModel.direction.targetLanguage
                    )
                } else {
                    translationConfig?.invalidate()
                }
            }
    }
}
#endif

// MARK: - Voice Translation View

public struct VoiceTranslationView: View {
    @StateObject private var viewModel: VoiceTranslationViewModel
    @ObservedObject private var speechManager: SpeechRecognizerManager = .shared
    @ObservedObject private var soundPlayer: SoundPlayer = .shared
    
    @AppStorage("hasSeenVoiceTutorial") private var hasSeenVoiceTutorial: Bool = false
    @State private var showTutorialSheet: Bool = false
    @State private var showCelebrationSheet: Bool = false
    
    @MainActor
    public init(viewModel: VoiceTranslationViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? VoiceTranslationViewModel())
    }
    
    public var body: some View {
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            navigationContent
                .modifier(TranslationTaskHandlerModifier(viewModel: viewModel))
        } else {
            navigationContent
        }
        #else
        navigationContent
        #endif
    }
    
    private var navigationContent: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // Environment notices & permission alerts
                        environmentNoticeSection
                        
                        // Quota badge section (Free vs Premium)
                        quotaBadgeSection
                        
                        // Direction switch card
                        directionSelectorCard
                        
                        // Recognized source text card
                        sourceSpeechCard
                        
                        // Translation result card
                        translationResultCard
                        
                        // Live audio visualizer / status
                        liveStatusSection
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
                
                // Floating bottom microphone control
                VStack {
                    Spacer()
                    microphoneControlBar
                }
                .ignoresSafeArea(.keyboard)
            }
            .navigationTitle("雙向語音翻譯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        Button(action: {
                            showTutorialSheet = true
                        }) {
                            Image(systemName: "questionmark.circle")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.purple)
                        }
                        
                        if !viewModel.recognizedText.isEmpty || !viewModel.translatedText.isEmpty {
                            Button(action: {
                                viewModel.clearAll()
                            }) {
                                Text("清除")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(.purple)
                            }
                        }
                    }
                }
            }
            .task {
                await viewModel.checkInitialStatus()
                if !TranslationPrivacyManager.shared.isConsentGranted {
                    viewModel.showPrivacyConsentSheet = true
                } else if !hasSeenVoiceTutorial {
                    showTutorialSheet = true
                }
                AdManager.shared.loadRewardedAd()
            }
            .sheet(isPresented: $viewModel.showPrivacyConsentSheet) {
                TranslationPrivacyConsentSheet(
                    onConsentGranted: {
                        if !hasSeenVoiceTutorial {
                            showTutorialSheet = true
                        }
                    },
                    onConsentDeclined: {
                        viewModel.statusMessage = nil
                        viewModel.errorMessage = "您已取消或未同意語音與即時翻譯隱私說明，功能已暫停。"
                    }
                )
            }
            .sheet(isPresented: $showTutorialSheet) {
                VoiceTranslationTutorialSheet()
            }
            .sheet(isPresented: $showCelebrationSheet) {
                LessonCelebrationView(
                    onNavigateToTranslation: {
                        // Already in voice translation
                    },
                    onNavigateToReview: {
                        // Review navigation
                    },
                    onDismiss: {
                        // Dismiss celebration
                    }
                )
            }
            .sheet(isPresented: $viewModel.showPaywall) {
                PremiumView(context: .voice)
            }
            .confirmationDialog("今天的免費翻譯額度已使用完畢", isPresented: $viewModel.showQuotaFinishedDialog, titleVisibility: .visible) {
                Button("今天就完成") {
                    showCelebrationSheet = true
                }
                Button("了解 Premium") {
                    viewModel.showPaywall = true
                }
                Button("返回", role: .cancel) {}
            } message: {
                Text("你今天已經練習了不少英文！可以先結束今天的課程，也可以了解更多進階學習功能。")
            }
            .confirmationDialog("今日免費語音額度已用完", isPresented: $viewModel.showQuotaExhaustedDialog, titleVisibility: .visible) {
                Button("今天就完成") {
                    showCelebrationSheet = true
                }
                Button("觀看短廣告獲得 10 句語音額度") {
                    viewModel.claimRewardedTranslations()
                }
                Button("了解 Premium") {
                    viewModel.showPaywall = true
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("你今天已經練習了不少英文！可以先結束今天的課程，也可以了解更多進階學習功能。")
            }
            .alert("需開啟麥克風與語音辨識權限", isPresented: $viewModel.showSettingsAlert) {
                Button("取消", role: .cancel) {}
                Button("前往設定") {
                    if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(settingsURL)
                    }
                }
            } message: {
                Text("EnglishCoach 需要麥克風與語音辨識權限以進行雙向口說翻譯。請至「設定」開啟權限。")
            }
        }
        .navigationViewStyle(.stack)
    }
    
    // MARK: - Quota Badge Section
    
    private var quotaBadgeSection: some View {
        HStack(spacing: 8) {
            if viewModel.usageManager.isPremiumUser {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.purple, .orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text("PRO 尊榮會員・雙向語音不限次數")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                Spacer()
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 13))
                        .foregroundColor(.purple)
                    
                    if viewModel.usageManager.isDailyLimitReached {
                        if viewModel.usageManager.canClaimRewardedTranslations {
                            Button(action: {
                                viewModel.claimRewardedTranslations()
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "play.circle.fill")
                                    Text("看廣告得 +10 句語音")
                                }
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.orange)
                            }
                        } else {
                            Text("今日免費語音已使用完畢")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                    } else {
                        Text("今日免費語音剩餘 \(viewModel.usageManager.remainingFreeTranslations) 句")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Button(action: {
                    viewModel.showPaywall = true
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 10))
                        Text("升級 PRO")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        LinearGradient(
                            colors: [.purple, .indigo],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Environment & Status Notices
    
    @ViewBuilder
    private var environmentNoticeSection: some View {
        if !TranslationPrivacyManager.shared.isConsentGranted {
            HStack(spacing: 12) {
                Image(systemName: "hand.raised.shield.fill")
                    .foregroundColor(.purple)
                    .font(.system(size: 18))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("尚未同意語音與即時翻譯隱私說明")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    Text("依 Apple 隱私規範，需先取得授權以啟用翻譯。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button("查看說明") {
                    viewModel.showPrivacyConsentSheet = true
                }
                .font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.purple.opacity(0.15))
                .foregroundColor(.purple)
                .cornerRadius(8)
            }
            .padding(14)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(14)
            .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        } else if viewModel.permissionDenied {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.system(size: 18))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("麥克風或語音辨識權限未開啟")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    Text("點擊前往「設定」允許權限以啟用即時口說。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button("設定") {
                    viewModel.showSettingsAlert = true
                }
                .font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.15))
                .foregroundColor(.orange)
                .cornerRadius(8)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(14)
            .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        }
        
        #if DEBUG
        if viewModel.isSimulator {
            HStack(spacing: 10) {
                Image(systemName: "desktopcomputer")
                    .foregroundColor(.blue)
                    .font(.system(size: 16))
                
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("模擬器展示模式")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.blue)
                        
                        Text("Mock 翻譯")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                    Text("Apple Translation Framework 需實體裝置，模擬器環境自動提供完整功能展示。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .background(Color.blue.opacity(0.08))
            .cornerRadius(12)
        }
        #endif
        
        if !viewModel.isIOS18Available {
            HStack(spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.secondary)
                    .font(.system(size: 16))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("系統版本提示")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.primary)
                    Text("Apple Translation 本機即時翻譯需 iOS 18.0+，目前以展示模式運作。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
        } else if viewModel.isOfflineModelMissing {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundColor(.orange)
                    .font(.system(size: 16))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("離線語言模型尚未下載")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.primary)
                    Text("系統支援此語言，需連網翻譯或至 iOS 設定下載離線套件。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(12)
        }
    }
    
    // MARK: - Direction Selector Card
    
    private var directionSelectorCard: some View {
        HStack(spacing: 16) {
            // Source Language
            VStack(spacing: 4) {
                Text(viewModel.direction.sourceFlag)
                    .font(.system(size: 24))
                Text(viewModel.direction.sourceTitle)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text("輸入語音")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            
            // Swap Button
            Button(action: {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    viewModel.toggleDirection()
                }
            }) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.purple, Color.indigo],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                        .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
                    
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            // Target Language
            VStack(spacing: 4) {
                Text(viewModel.direction.targetFlag)
                    .font(.system(size: 24))
                Text(viewModel.direction.targetTitle)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text("輸出翻譯")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)
    }
    
    // MARK: - Source Speech Card
    
    private var sourceSpeechCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(speechManager.isRecording ? Color.red : Color.purple)
                        .frame(width: 8, height: 8)
                    Text("語音辨識原文 (\(viewModel.direction.sourceTitle))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if !effectiveRecognizedText.isEmpty {
                    Button(action: {
                        viewModel.speakOriginal()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == effectiveRecognizedText ? "speaker.wave.3.fill" : "speaker.wave.2")
                                .font(.system(size: 13))
                            Text("朗讀原文")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(.purple)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            
            if effectiveRecognizedText.isEmpty {
                Text(speechManager.isRecording ? "正在聆聽... 請靠近麥克風說話" : "點擊下方麥克風按鈕開始說話，或自動即時辨識...")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary.opacity(0.7))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                Text(effectiveRecognizedText)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundColor(.primary)
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)
    }
    
    // Real-time transcript when recording, otherwise persistent text
    private var effectiveRecognizedText: String {
        if speechManager.isRecording && !speechManager.transcript.isEmpty {
            return speechManager.transcript
        }
        return viewModel.recognizedText
    }
    
    // MARK: - Translation Result Card
    
    private var translationResultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "character.bubble.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.indigo)
                    
                    Text("翻譯結果 (\(viewModel.direction.targetTitle))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.secondary)
                    
                    #if DEBUG
                    if viewModel.isMockResult {
                        Text("Mock")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.15))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                    #endif
                }
                
                Spacer()
                
                if !viewModel.translatedText.isEmpty {
                    HStack(spacing: 12) {
                        // Copy Button
                        Button(action: {
                            viewModel.copyTranslation()
                        }) {
                            HStack(spacing: 3) {
                                Image(systemName: viewModel.isCopied ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 12))
                                Text(viewModel.isCopied ? "已複製" : "複製")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(viewModel.isCopied ? .green : .secondary)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        // Speak Button
                        Button(action: {
                            viewModel.speakTranslation()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == viewModel.translatedText ? "stop.fill" : "speaker.wave.3.fill")
                                    .font(.system(size: 13))
                                Text(soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == viewModel.translatedText ? "停止" : "發音")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                LinearGradient(
                                    colors: [Color.indigo, Color.purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(12)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            
            if viewModel.isTranslating {
                HStack(spacing: 10) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .purple))
                    Text("正在進行即時翻譯中...")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 12)
            } else if viewModel.translatedText.isEmpty {
                if let error = viewModel.errorMessage, !viewModel.recognizedText.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.red)
                                .font(.system(size: 14))
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundColor(.red)
                                .lineLimit(4)
                        }
                        
                        Button(action: {
                            Task {
                                await viewModel.retryTranslation()
                            }
                        }) {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 12, weight: .bold))
                                Text("重試翻譯")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.purple)
                            .cornerRadius(10)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.vertical, 6)
                } else {
                    Text("翻譯結果將在語音輸入結束後即時顯示...")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                }
            } else {
                Text(viewModel.translatedText)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)
    }
    
    // MARK: - Live Status Section
    
    @ViewBuilder
    private var liveStatusSection: some View {
        if speechManager.isRecording {
            VStack(spacing: 8) {
                // Sound wave bars
                HStack(spacing: 4) {
                    ForEach(0..<9, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.red.opacity(0.8))
                            .frame(
                                width: 4,
                                height: max(6, CGFloat(speechManager.soundLevel * 30.0) * (sin(Double(i) * 0.8) + 1.2))
                            )
                            .animation(.easeOut(duration: 0.1), value: speechManager.soundLevel)
                    }
                }
                .frame(height: 36)
                
                Text("正在聆聽中... 說完請點擊下方停止按鈕")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.red)
            }
            .padding(.vertical, 8)
        } else if let error = viewModel.errorMessage {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.red)
                Text(error)
                    .font(.system(size: 12))
                    .foregroundColor(.red)
                    .lineLimit(2)
            }
            .padding(10)
            .background(Color.red.opacity(0.08))
            .cornerRadius(10)
        } else if let status = viewModel.statusMessage {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Text(status)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.green)
                    .lineLimit(2)
            }
            .padding(10)
            .background(Color.green.opacity(0.08))
            .cornerRadius(10)
        } else if soundPlayer.isSpeaking {
            HStack(spacing: 8) {
                Image(systemName: "waveform")
                    .font(.system(size: 14))
                    .foregroundColor(.purple)
                Text("正在朗讀發音中...")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.purple)
            }
            .padding(8)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(10)
        }
    }
    
    // MARK: - Microphone Control Bar
    
    private var microphoneControlBar: some View {
        VStack(spacing: 8) {
            Button(action: {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                viewModel.toggleRecording()
            }) {
                ZStack {
                    // Pulsing outer halo during recording
                    if speechManager.isRecording {
                        Circle()
                            .fill(Color.red.opacity(0.25))
                            .frame(width: 86, height: 86)
                            .scaleEffect(1.15)
                            .animation(
                                .easeInOut(duration: 0.8).repeatForever(autoreverses: true),
                                value: speechManager.isRecording
                            )
                    }
                    
                    Circle()
                        .fill(
                            speechManager.isRecording
                            ? LinearGradient(colors: [Color.red, Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [Color.purple, Color.indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 72, height: 72)
                        .shadow(
                            color: speechManager.isRecording ? Color.red.opacity(0.4) : Color.purple.opacity(0.35),
                            radius: 10,
                            x: 0,
                            y: 5
                        )
                    
                    Image(systemName: speechManager.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            Text(speechManager.isRecording ? "點擊停止並開始翻譯" : "點擊開始說話")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.bottom, 20)
    }
}
