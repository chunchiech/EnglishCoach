import SwiftUI

public struct TOEICLearningView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var usageManager = TOEICUsageManager.shared
    @StateObject private var audioPlayer = TOEICAudioPlayer.shared
    @StateObject private var premiumManager = PremiumManager.shared
    
    public let part: TOEICPart
    @State private var questions: [TOEICQuestion] = []
    @State private var currentIndex: Int = 0
    @State private var selectedOption: Int? = nil
    @State private var isAnswerSubmitted: Bool = false
    @State private var showPaywall: Bool = false
    @State private var showRewardedAdOffer: Bool = false
    @State private var alertMessage: String? = nil
    @State private var showAlert: Bool = false
    
    public init(part: TOEICPart) {
        self.part = part
    }
    
    private var currentQuestion: TOEICQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if questions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "tray.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("目前尚無此題型題目")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                        Button("返回") { dismiss() }
                            .padding(.top, 8)
                    }
                } else if let question = currentQuestion {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Top Status Bar
                            statusBar
                            
                            // Question Presentation Card
                            questionPresentationCard(question: question)
                            
                            // Audio Player Bar (for Part 2, 3, 4, or listening to Part 1 options)
                            audioControlBar(question: question)
                            
                            // Options List
                            optionsSection(question: question)
                            
                            // Post-submission Explanation Card
                            if isAnswerSubmitted {
                                explanationSection(question: question)
                                
                                // Next Question Action
                                nextButton
                            } else {
                                submitButton
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                }
            }
            .navigationTitle("\(part.title)・學習模式")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        audioPlayer.stop()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !premiumManager.isPremium {
                        Button(action: { showPaywall = true }) {
                            HStack(spacing: 4) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 13))
                                Text("PRO")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundColor(.purple)
                        }
                    }
                }
            }
            .onAppear {
                loadQuestions()
            }
            .onDisappear {
                audioPlayer.stop()
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .general)
            }
            .confirmationDialog("解鎖額外練習題數", isPresented: $showRewardedAdOffer, titleVisibility: .visible) {
                Button("觀看廣告，解鎖 1 題 \(part.title)") {
                    watchRewardedAd()
                }
                Button("升級 PRO（無限制練習）") {
                    showPaywall = true
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("您今日 \(part.title) 免費練習額度已用完。觀看 30 秒短片即可立即解鎖 1 題額外練習！")
            }
            .alert("提示", isPresented: $showAlert) {
                Button("確定", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }
    
    // MARK: - Subviews
    
    private var statusBar: some View {
        HStack {
            Text("題目 \(currentIndex + 1) / \(questions.count)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.purple)
            
            Spacer()
            
            if premiumManager.isPremium {
                HStack(spacing: 4) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                    Text("PRO 無限制")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(.orange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.12))
                .cornerRadius(8)
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 11))
                    Text("今日剩餘：\(usageManager.totalRemainingQuestions(for: part)) 題")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(.tertiarySystemGroupedBackground))
                .cornerRadius(8)
            }
        }
    }
    
    @ViewBuilder
    private func questionPresentationCard(question: TOEICQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Part 1 Photograph
            if part == .part1 {
                if let imageName = question.imageName,
                   let uiImage = UIImage(named: imageName) ?? UIImage(named: imageName, in: Bundle.main, compatibleWith: nil) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.purple.opacity(0.2), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(colors: [.purple.opacity(0.15), .blue.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(height: 200)
                        
                        VStack(spacing: 12) {
                            Image(systemName: "photo.artframe")
                                .font(.system(size: 56))
                                .foregroundColor(.purple)
                            
                            Text(question.tags.joined(separator: " • "))
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.purple)
                            
                            Text("【模擬測驗照片場景】請仔細聆聽四個選項並選出最符合之描述")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 16)
                        }
                    }
                }
            }
            
            // Question Prompt
            Text(question.prompt)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
    }
    
    @ViewBuilder
    private func audioControlBar(question: TOEICQuestion) -> some View {
        HStack(spacing: 14) {
            Button(action: {
                if audioPlayer.isPlaying {
                    audioPlayer.stop()
                } else {
                    audioPlayer.playAudio(for: question)
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text(audioPlayer.isPlaying ? "暫停聽力" : "播放聽力")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(audioPlayer.isPlaying ? Color.orange : Color.purple)
                .cornerRadius(12)
            }
            
            Spacer()
            
            // Speed toggle
            Menu {
                Button("0.8x 慢速") { audioPlayer.setSpeed(0.8) }
                Button("1.0x 原速") { audioPlayer.setSpeed(1.0) }
                Button("1.2x 快速") { audioPlayer.setSpeed(1.2) }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "speedometer")
                    Text(String(format: "%.1fx", audioPlayer.playbackRate))
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(.purple)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.purple.opacity(0.1))
                .cornerRadius(10)
            }
        }
        .padding(.vertical, 4)
    }
    
    @ViewBuilder
    private func optionsSection(question: TOEICQuestion) -> some View {
        VStack(spacing: 12) {
            ForEach(0..<question.options.count, id: \.self) { idx in
                optionRow(index: idx, text: question.options[idx], question: question)
            }
        }
    }
    
    @ViewBuilder
    private func optionRow(index: Int, text: String, question: TOEICQuestion) -> some View {
        let isSelected = selectedOption == index
        let isCorrect = index == question.correctAnswer
        
        let backgroundColor: Color = {
            if isAnswerSubmitted {
                if isCorrect {
                    return Color.green.opacity(0.18)
                } else if isSelected {
                    return Color.red.opacity(0.18)
                }
                return Color(.secondarySystemGroupedBackground)
            } else {
                return isSelected ? Color.purple.opacity(0.12) : Color(.secondarySystemGroupedBackground)
            }
        }()
        
        let borderColor: Color = {
            if isAnswerSubmitted {
                if isCorrect { return .green }
                if isSelected { return .red }
                return .clear
            } else {
                return isSelected ? .purple : .clear
            }
        }()
        
        Button(action: {
            if !isAnswerSubmitted {
                selectedOption = index
            }
        }) {
            HStack(spacing: 12) {
                // Circle Badge
                ZStack {
                    Circle()
                        .fill(isAnswerSubmitted && isCorrect ? Color.green : (isSelected ? Color.purple : Color.secondary.opacity(0.2)))
                        .frame(width: 32, height: 32)
                    
                    if isAnswerSubmitted && isCorrect {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    } else if isAnswerSubmitted && isSelected && !isCorrect {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    } else {
                        Text(optionLetter(for: index))
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(isSelected ? .white : .primary)
                    }
                }
                
                Text(text)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer()
            }
            .padding(14)
            .background(backgroundColor)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(borderColor, lineWidth: 2)
            )
        }
        .disabled(isAnswerSubmitted)
    }
    
    @ViewBuilder
    private func explanationSection(question: TOEICQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "doc.text.magnifyingglass")
                    .foregroundColor(.purple)
                Text("題目完整解析與策略")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
            }
            
            // Key Clue & Strategy
            VStack(alignment: .leading, spacing: 6) {
                Text("💡 關鍵線索與解題策略")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.purple)
                Text(question.keyClue)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(12)
            
            // Translation
            VStack(alignment: .leading, spacing: 8) {
                Text("🀄️ 繁體中文翻譯")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                
                if !question.scriptTranslation.isEmpty && part != .part1 {
                    Text("【聽力原文】\n\(question.scriptTranslation)")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .padding(.bottom, 4)
                }
                
                Text("【題目】\(question.promptTranslation)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                
                ForEach(0..<question.optionsTranslation.count, id: \.self) { i in
                    Text("\(question.optionsTranslation[i])")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.tertiarySystemGroupedBackground))
            .cornerRadius(12)
            
            // Option Explanations
            VStack(alignment: .leading, spacing: 8) {
                Text("🔍 選項逐項解析")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.primary)
                
                ForEach(0..<question.optionExplanations.count, id: \.self) { i in
                    Text(question.optionExplanations[i])
                        .font(.system(size: 13))
                        .foregroundColor(i == question.correctAnswer ? .green : .secondary)
                        .padding(.vertical, 2)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.tertiarySystemGroupedBackground))
            .cornerRadius(12)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
    }
    
    private var submitButton: some View {
        Button(action: submitAnswer) {
            Text("確認送出答案")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(selectedOption == nil ? Color.gray.opacity(0.5) : Color.purple)
                .cornerRadius(16)
                .shadow(color: Color.purple.opacity(selectedOption == nil ? 0 : 0.3), radius: 8, x: 0, y: 4)
        }
        .disabled(selectedOption == nil)
        .padding(.top, 10)
    }
    
    private var nextButton: some View {
        Button(action: goToNextQuestion) {
            HStack(spacing: 8) {
                Text(currentIndex < questions.count - 1 ? "下一題" : "完成本單元學習")
                Image(systemName: "arrow.right")
            }
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient(colors: [.purple, .blue], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(16)
            .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .padding(.top, 10)
    }
    
    // MARK: - Actions
    
    private func loadQuestions() {
        questions = TOEICQuestionBank.shared.getQuestions(for: part)
        checkCurrentQuestionEligibility()
    }
    
    private func checkCurrentQuestionEligibility() {
        guard let q = currentQuestion else { return }
        if !usageManager.canPractice(part: part, questionId: q.id) {
            showRewardedAdOffer = true
        }
    }
    
    private func submitAnswer() {
        guard let q = currentQuestion, selectedOption != nil else { return }
        
        // Deduct quota if not yet unlocked
        let allowed = usageManager.recordQuestionAttempt(part: part, questionId: q.id)
        if !allowed {
            showRewardedAdOffer = true
            return
        }
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            isAnswerSubmitted = true
        }
    }
    
    private func goToNextQuestion() {
        audioPlayer.stop()
        if currentIndex < questions.count - 1 {
            currentIndex += 1
            selectedOption = nil
            isAnswerSubmitted = false
            checkCurrentQuestionEligibility()
        } else {
            dismiss()
        }
    }
    
    private func watchRewardedAd() {
        AdManager.shared.showRewardedAd { sessionID in
            let granted = usageManager.grantBonusQuestion(for: part, count: 1, sessionID: sessionID)
            if granted {
                alertMessage = "🎉 已成功解鎖 1 題 \(part.title) 練習！"
                showAlert = true
            }
        } onDismissed: {}
    }
    
    private func optionLetter(for index: Int) -> String {
        switch index {
        case 0: return "A"
        case 1: return "B"
        case 2: return "C"
        case 3: return "D"
        default: return ""
        }
    }
}
