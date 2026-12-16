import SwiftUI

public struct WordCardView: View {
    public let word: Word
    @Binding private var externalIsFlipped: Bool
    @State private var internalIsFlipped = false
    @State private var showContextPracticeSheet = false
    private let hasExternalBinding: Bool
    @ObservedObject private var soundPlayer = SoundPlayer.shared
    
    private var isExamplePlaying: Bool {
        soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == word.example
    }
    
    private var isWordPlaying: Bool {
        soundPlayer.isSpeaking && soundPlayer.currentlyPlayingText == word.word
    }
    
    private func handleExampleSpeech() {
        let trimmed = word.example.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if isExamplePlaying {
            SoundPlayer.shared.stopSpeaking(reason: "User toggled example speech off")
        } else {
            SoundPlayer.shared.speakSentence(trimmed, wordId: String(word.id))
        }
    }
    
    private func handleWordSpeech() {
        if isWordPlaying {
            SoundPlayer.shared.stopSpeaking(reason: "User toggled word speech off")
        } else {
            SoundPlayer.shared.speakWord(word.word, wordId: String(word.id))
        }
    }
    
    private var isFlipped: Bool {
        get { hasExternalBinding ? externalIsFlipped : internalIsFlipped }
        nonmutating set {
            if hasExternalBinding {
                externalIsFlipped = newValue
            } else {
                internalIsFlipped = newValue
            }
        }
    }
    
    public init(word: Word, isFlipped: Binding<Bool>? = nil) {
        self.word = word
        if let binding = isFlipped {
            self._externalIsFlipped = binding
            self.hasExternalBinding = true
        } else {
            self._externalIsFlipped = .constant(false)
            self.hasExternalBinding = false
        }
    }
    
    public var body: some View {
        ZStack {
            // Front Card
            cardFace(isBack: false)
                .opacity(isFlipped ? 0.0 : 1.0)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            
            // Back Card
            cardFace(isBack: true)
                .opacity(isFlipped ? 1.0 : 0.0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                isFlipped.toggle()
            }
        }
        .onAppear {
            if isFlipped {
                isFlipped = false
            }
        }
        .onChange(of: word) { _ in
            if isFlipped {
                isFlipped = false
            }
        }
    }
    
    @ViewBuilder
    private func cardFace(isBack: Bool) -> some View {
        VStack(spacing: 20) {
            if !isBack {
                // Front Design
                Spacer()
                
                Text(word.word)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                if !word.phonetic.isEmpty {
                    Text(word.phonetic)
                        .font(.system(size: 18, weight: .medium, design: .serif))
                        .foregroundColor(.purple)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 16)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(20)
                }
                
                if !word.partOfSpeech.isEmpty {
                    Text(word.partOfSpeech)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                }
                
                Image(systemName: isWordPlaying ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(14)
                    .background(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())
                    .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
                    .contentShape(Circle())
                    .highPriorityGesture(
                        TapGesture().onEnded {
                            handleWordSpeech()
                        }
                    )
                
                Spacer()
                
                HStack(spacing: 6) {
                    Text("👆 點一下查看中文意思")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.purple)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(Color.purple.opacity(0.12))
                .cornerRadius(20)
                .padding(.bottom, 20)
                
            } else {
                // Back Design
                Spacer()
                
                VStack(spacing: 8) {
                    Text(word.word)
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                    
                    Text(word.translation)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Divider()
                    .padding(.horizontal, 30)
                
                if !word.example.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 8) {
                            Text("例句：")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.purple)
                                .textCase(.uppercase)
                            
                            HStack(spacing: 5) {
                                Image(systemName: isExamplePlaying ? "speaker.wave.3.fill" : "speaker.wave.2")
                                    .font(.system(size: 12, weight: .semibold))
                                Text(isExamplePlaying ? "朗讀中..." : "朗讀例句")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(.purple)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.purple.opacity(isExamplePlaying ? 0.22 : 0.12))
                            .cornerRadius(8)
                            .contentShape(Rectangle())
                            .highPriorityGesture(
                                TapGesture().onEnded {
                                    handleExampleSpeech()
                                }
                            )
                        }
                        
                        Text(word.example)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        if !word.exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(word.exampleTranslation)
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        
                        Button(action: {
                            showContextPracticeSheet = true
                        }) {
                            HStack(spacing: 5) {
                                Image(systemName: "waveform.and.mic")
                                    .font(.system(size: 11, weight: .bold))
                                Text("情境翻譯・口說練習")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(.purple)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.purple.opacity(0.12))
                            .cornerRadius(12)
                        }
                        .padding(.top, 4)
                        .highPriorityGesture(
                            TapGesture().onEnded {
                                showContextPracticeSheet = true
                            }
                        )
                    }
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                Spacer()
                
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.caption)
                    Text("點擊查看單字")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.secondary)
                .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 380)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.08), radius: 15, x: 0, y: 8)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [.purple.opacity(0.2), .blue.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
        .padding(.horizontal, 24)
        .sheet(isPresented: $showContextPracticeSheet) {
            WordContextPracticeSheet(word: word)
        }
    }
}

// MARK: - Word Context Translation & Speaking Practice Sheet (Phase 14)

public enum SpeakingPracticeStatus: Equatable {
    case idle
    case preparing              // 正在準備語音辨識
    case requestingPermissions  // 正在請求權限
    case startingRecording      // 正在啟動錄音
    case recording              // 錄音中
    case recognized(String)     // 辨識結果
    case failed(String)         // 錯誤及重試
}

public struct WordContextPracticeSheet: View {
    public let word: Word
    @Environment(\.dismiss) private var dismiss
    
    @State private var direction: TranslationDirection = .englishToChinese
    @State private var spokenText: String = ""
    @State private var translatedResult: String = ""
    @State private var isTranslating: Bool = false
    @State private var showReviewDetails: Bool = false
    @State private var copyToast: String? = nil
    
    // First-time permission, feedback & error states
    @State private var practiceStatus: SpeakingPracticeStatus = .idle
    @State private var practiceErrorMessage: String? = nil
    @State private var isPermissionDenied: Bool = false
    @State private var showPrivacyConsentSheet: Bool = false
    
    @ObservedObject private var soundPlayer = SoundPlayer.shared
    @ObservedObject private var speechManager = SpeechRecognizerManager.shared
    @ObservedObject private var privacyManager = TranslationPrivacyManager.shared
    
    public init(word: Word) {
        self.word = word
    }
    
    private var activeEnglishSentence: String {
        let trimmed = word.example.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "All team members work collaboratively to achieve their goals." : trimmed
    }
    
    private var activeChineseTranslation: String {
        let trimmed = word.exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "所有團隊成員通力合作以達成目標。" : trimmed
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // Word Header Card
                        wordHeaderCard
                        
                        // Example Sentence & Translation Card
                        sentenceCard
                        
                        // Action Buttons Bar (聆聽例句, 開始口說練習, 翻譯這句, 複習這個單字)
                        actionButtonsGrid
                        
                        // Requesting Permissions Hint Banner
                        if practiceStatus == .requestingPermissions {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("正在請求麥克風與語音辨識權限，請於系統彈窗中點選「好」…")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.purple)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(12)
                        }
                        
                        // Live Recording Feedback Card (即時波形與文字辨識回饋)
                        if speechManager.isRecording || practiceStatus == .recording {
                            recordingLiveCard
                        }
                        
                        // Error & Permission Guidance Card (錯誤訊息與設定導引)
                        if let error = practiceErrorMessage {
                            errorFeedbackCard(error: error)
                        }
                        
                        // SM-2 Review Details Sheet/Card
                        if showReviewDetails {
                            reviewDetailsCard
                        }
                        
                        // Side-by-Side Comparison (原文例句 vs 使用者口說 / 翻譯成果)
                        if !spokenText.isEmpty || !translatedResult.isEmpty {
                            sideBySideComparisonCard
                        }
                    }
                    .padding(20)
                }
                
                // Toast overlay
                if let toast = copyToast {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.85))
                            .cornerRadius(20)
                            .padding(.bottom, 24)
                    }
                    .animation(.easeInOut, value: copyToast)
                }
            }
            .navigationTitle("單字例句・情境翻譯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        soundPlayer.stopSpeaking(reason: "WordContextPracticeSheet completion tapped")
                        speechManager.cancelRecording()
                        practiceStatus = .idle
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.purple)
                }
            }
            .sheet(isPresented: $showPrivacyConsentSheet) {
                TranslationPrivacyConsentSheet(
                    onConsentGranted: {
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 350_000_000)
                            startRecordingFlow()
                        }
                    },
                    onConsentDeclined: {
                        practiceStatus = .failed("您已取消或未同意語音隱私說明，無法啟動口說練習。")
                        practiceErrorMessage = "您已取消或未同意語音隱私說明，無法啟動口說練習。"
                    }
                )
            }
            .onDisappear {
                soundPlayer.stopSpeaking(reason: "WordContextPracticeSheet onDisappear")
                speechManager.cancelRecording()
                practiceStatus = .idle
            }
        }
    }
    
    private var wordHeaderCard: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(word.word)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if !word.phonetic.isEmpty {
                    Text(word.phonetic)
                        .font(.system(size: 14, weight: .medium, design: .serif))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(8)
                }
                
                if !word.partOfSpeech.isEmpty {
                    Text(word.partOfSpeech)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.systemGray5))
                        .cornerRadius(6)
                }
                
                Spacer()
                
                Button(action: {
                    soundPlayer.speakWord(word.word, wordId: String(word.id))
                }) {
                    Image(systemName: "speaker.wave.2.fill")
                        .foregroundColor(.purple)
                        .padding(8)
                        .background(Color.purple.opacity(0.12))
                        .clipShape(Circle())
                }
            }
            
            HStack {
                Text(word.translation)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
    
    private var sentenceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 4) {
                    Text(direction == .englishToChinese ? "🇺🇸 英文例句" : "🇹🇼 中文句意")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.purple)
                }
                
                Spacer()
                
                Button(action: {
                    withAnimation {
                        direction.toggle()
                        spokenText = ""
                        translatedResult = ""
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.left.arrow.right")
                        Text(direction == .englishToChinese ? "英 ➔ 中" : "中 ➔ 英")
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.12))
                    .cornerRadius(8)
                }
            }
            
            Text(direction == .englishToChinese ? activeEnglishSentence : activeChineseTranslation)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            
            Divider()
            
            HStack {
                Text(direction == .englishToChinese ? "🇹🇼 繁中翻譯" : "🇺🇸 英文譯文")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                Spacer()
            }
            
            Text(direction == .englishToChinese ? activeChineseTranslation : activeEnglishSentence)
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
    
    private var actionButtonsGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                // Button 1: 聆聽例句
                Button(action: {
                    if soundPlayer.isSpeaking {
                        soundPlayer.stopSpeaking(reason: "WordContextPracticeSheet toggle sentence")
                    } else {
                        let text = direction == .englishToChinese ? activeEnglishSentence : activeChineseTranslation
                        soundPlayer.speakSentence(text, wordId: String(word.id))
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: soundPlayer.isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                        Text(soundPlayer.isSpeaking ? "朗讀中..." : "聆聽例句")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.purple)
                    .cornerRadius(12)
                }
                
                // Button 2: 開始口說練習
                Button(action: {
                    handleSpeakingPracticeTap()
                }) {
                    HStack(spacing: 6) {
                        switch practiceStatus {
                        case .idle:
                            Image(systemName: "mic.fill")
                            Text("開始口說練習")
                        case .preparing:
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.85)
                            Text("正在準備語音辨識…")
                        case .requestingPermissions:
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.85)
                            Text("正在請求權限…")
                        case .startingRecording:
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.85)
                            Text("正在啟動錄音…")
                        case .recording:
                            Image(systemName: "stop.circle.fill")
                            Text("停止錄音")
                        case .recognized:
                            Image(systemName: "mic.fill")
                            Text("重新口說練習")
                        case .failed:
                            Image(systemName: "arrow.clockwise")
                            Text("重試口說練習")
                        }
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(practiceButtonColor)
                    .cornerRadius(12)
                }
                .disabled(isPracticeButtonDisabled)
            }
            
            HStack(spacing: 10) {
                // Button 3: 翻譯這句
                Button(action: {
                    isTranslating = true
                    if direction == .englishToChinese {
                        translatedResult = activeChineseTranslation
                    } else {
                        translatedResult = activeEnglishSentence
                    }
                    isTranslating = false
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.swap")
                        Text("翻譯這句")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.purple)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.purple.opacity(0.12))
                    .cornerRadius(12)
                }
                
                // Button 4: 複習這個單字
                Button(action: {
                    withAnimation {
                        showReviewDetails.toggle()
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "book.closed.fill")
                        Text("複習這個單字")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.orange)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.orange.opacity(0.12))
                    .cornerRadius(12)
                }
            }
        }
    }
    
    // MARK: - Speaking Practice Execution & Permissions
    
    private var isPracticeButtonDisabled: Bool {
        return practiceStatus == .preparing ||
               practiceStatus == .requestingPermissions ||
               practiceStatus == .startingRecording
    }
    
    private var practiceButtonColor: Color {
        switch practiceStatus {
        case .recording:
            return .red
        case .failed:
            return .orange
        case .preparing, .requestingPermissions, .startingRecording:
            return .indigo.opacity(0.7)
        case .idle, .recognized:
            return .indigo
        }
    }
    
    private func handleSpeakingPracticeTap() {
        if speechManager.isRecording || practiceStatus == .recording {
            let result = speechManager.stopRecording()
            let finalText = result.isEmpty ? speechManager.transcript : result
            let display = finalText.isEmpty ? "（未偵測到清晰語音，請重試）" : finalText
            spokenText = display
            practiceStatus = .recognized(display)
            return
        }
        
        // 1. Check affirmative privacy consent (App Store Review Guidelines 5.1.1 & 5.1.2)
        guard privacyManager.isConsentGranted else {
            showPrivacyConsentSheet = true
            return
        }
        
        startRecordingFlow()
    }
    
    private func startRecordingFlow() {
        guard !isPracticeButtonDisabled && !speechManager.isRecording else { return }
        
        practiceErrorMessage = nil
        isPermissionDenied = false
        practiceStatus = .preparing
        spokenText = ""
        
        // Stop any active TTS audio cleanly before recording
        soundPlayer.stopSpeaking(reason: "Starting speaking practice in sheet")
        
        Task {
            // Check if permissions need to be requested
            let currentStatus = speechManager.checkPermissionStatus()
            if currentStatus == .notDetermined {
                await MainActor.run {
                    self.practiceStatus = .requestingPermissions
                }
            }
            
            let targetLocale = direction == .englishToChinese ? Locale(identifier: "en-US") : Locale(identifier: "zh-TW")
            do {
                await MainActor.run {
                    self.practiceStatus = .startingRecording
                }
                try await speechManager.startRecording(locale: targetLocale)
                await MainActor.run {
                    self.practiceStatus = .recording
                }
            } catch let error as SpeechRecognitionError {
                await MainActor.run {
                    self.practiceErrorMessage = error.localizedDescription
                    self.practiceStatus = .failed(error.localizedDescription)
                    switch error {
                    case .microphonePermissionDenied, .speechPermissionDenied:
                        self.isPermissionDenied = true
                    case .consentNotGranted:
                        self.showPrivacyConsentSheet = true
                    default:
                        break
                    }
                }
            } catch {
                await MainActor.run {
                    self.practiceErrorMessage = error.localizedDescription
                    self.practiceStatus = .failed(error.localizedDescription)
                }
            }
        }
    }
    
    // MARK: - Live Recording & Error Feedback Cards
    
    private var recordingLiveCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .opacity(0.8)
                    Text("正在聆聽您的發音...")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.red)
                }
                
                Spacer()
                
                // Sound level visualizer
                HStack(spacing: 2) {
                    ForEach(0..<5) { idx in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.red.opacity(0.7))
                            .frame(width: 3, height: max(6, CGFloat(speechManager.soundLevel * Float(24 + idx * 4))))
                            .animation(.easeInOut(duration: 0.1), value: speechManager.soundLevel)
                    }
                }
            }
            
            Text(speechManager.transcript.isEmpty ? "請朗讀上方例句，系統正在即時辨識..." : speechManager.transcript)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(speechManager.transcript.isEmpty ? .secondary : .primary)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(10)
        }
        .padding(14)
        .background(Color.red.opacity(0.08))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.red.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func errorFeedbackCard(error: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.system(size: 16))
                
                Text(error)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer()
                
                Button(action: {
                    practiceErrorMessage = nil
                    if case .failed = practiceStatus {
                        practiceStatus = .idle
                    }
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                }
            }
            
            if isPermissionDenied {
                Button(action: {
                    if let url = URL(string: UIApplication.openSettingsURLString),
                       UIApplication.shared.canOpenURL(url) {
                        UIApplication.shared.open(url)
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "gear")
                        Text("前往 iOS「設定」開啟權限")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.orange)
                    .cornerRadius(8)
                }
                .padding(.top, 4)
            } else {
                Button(action: {
                    startRecordingFlow()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                        Text("重試口說練習")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.orange)
                    .cornerRadius(8)
                }
                .padding(.top, 4)
            }
        }
        .padding(14)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
    
    private var reviewDetailsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "brain.head.profile")
                    .foregroundColor(.orange)
                Text("SM-2 智慧記憶追蹤")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                Spacer()
                Text("安全保護中")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.green)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.15))
                    .cornerRadius(6)
            }
            
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("熟悉度 (EF)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Text(String(format: "%.2f", word.easinessFactor))
                        .font(.system(size: 15, weight: .bold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("複習間隔")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Text("\(word.intervalDays) 天")
                        .font(.system(size: 15, weight: .bold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("連續正確")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Text("\(word.repetitionCount) 次")
                        .font(.system(size: 15, weight: .bold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("下次複習日")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Text(word.nextReviewDate ?? "今日")
                        .font(.system(size: 15, weight: .bold))
                }
            }
            .padding(.top, 4)
            
            Text("💡 進入口說與情境翻譯練習不會重設或修改您的 SM-2 複習紀錄。")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .padding(.top, 2)
        }
        .padding(14)
        .background(Color.orange.opacity(0.08))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.orange.opacity(0.25), lineWidth: 1)
        )
    }
    
    private var sideBySideComparisonCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("對照與練習成果")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.primary)
                Spacer()
                
                Button(action: {
                    let text = "【原文例句】\(activeEnglishSentence)\n【翻譯】\(activeChineseTranslation)\n【口說練習辨識】\(spokenText)"
                    UIPasteboard.general.string = text
                    copyToast = "已複製對照內容"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        copyToast = nil
                    }
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: "doc.on.doc")
                        Text("複製")
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.purple)
                }
            }
            
            if !spokenText.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("🎙️ 您的口說辨識：")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.indigo)
                    Text(spokenText)
                        .font(.system(size: 14))
                        .foregroundColor(.primary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.indigo.opacity(0.08))
                .cornerRadius(10)
            }
            
            if !translatedResult.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("🔄 翻譯成果：")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.purple)
                    Text(translatedResult)
                        .font(.system(size: 14))
                        .foregroundColor(.primary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.purple.opacity(0.08))
                .cornerRadius(10)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}

