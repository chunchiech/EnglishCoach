import SwiftUI

public struct TOEICTestView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var usageManager = TOEICUsageManager.shared
    @StateObject private var audioPlayer = TOEICAudioPlayer.shared
    @StateObject private var premiumManager = PremiumManager.shared
    
    public let part: TOEICPart
    @State private var questions: [TOEICQuestion] = []
    @State private var currentIndex: Int = 0
    @State private var userAnswers: [String: Int] = [:] // questionId -> selectedOption
    @State private var isTestFinished: Bool = false
    @State private var showPaywall: Bool = false
    @State private var showRewardedAdOffer: Bool = false
    @State private var showConfirmSubmitAlert: Bool = false
    @State private var alertMessage: String? = nil
    @State private var showAlert: Bool = false
    
    public init(part: TOEICPart) {
        self.part = part
    }
    
    private var currentQuestion: TOEICQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }
    
    private var correctCount: Int {
        var count = 0
        for q in questions {
            if let selected = userAnswers[q.id], selected == q.correctAnswer {
                count += 1
            }
        }
        return count
    }
    
    private var accuracyPercentage: Int {
        guard !questions.isEmpty else { return 0 }
        return Int((Double(correctCount) / Double(questions.count) * 100).rounded())
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if questions.isEmpty {
                    emptyView
                } else if isTestFinished {
                    scorecardView
                } else if let question = currentQuestion {
                    testFlowView(question: question)
                }
            }
            .navigationTitle(isTestFinished ? "測驗成績報告" : "\(part.title)・模擬考場")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(isTestFinished ? "完成" : "離開") {
                        audioPlayer.stop()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !isTestFinished {
                        Button("交卷") {
                            showConfirmSubmitAlert = true
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.purple)
                    }
                }
            }
            .onAppear {
                loadQuestions()
            }
            .onDisappear {
                audioPlayer.stop()
            }
            .alert("確認交卷？", isPresented: $showConfirmSubmitAlert) {
                Button("繼續作答", role: .cancel) {}
                Button("確認交卷", role: .destructive) {
                    finishTest()
                }
            } message: {
                let answered = userAnswers.count
                Text("您目前已完成 \(answered) / \(questions.count) 題，確定要結束作答並計算成績嗎？")
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .general)
            }
            .confirmationDialog("解鎖測驗題數", isPresented: $showRewardedAdOffer, titleVisibility: .visible) {
                Button("觀看廣告，解鎖 1 題 \(part.title)") {
                    watchRewardedAd()
                }
                Button("升級 PRO（無限制練習）") {
                    showPaywall = true
                }
                Button("取消", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("您今日 \(part.title) 免費練習額度已用完。觀看 30 秒短片即可立即解鎖 1 題額外測驗！")
            }
            .alert("提示", isPresented: $showAlert) {
                Button("確定", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }
    
    // MARK: - Test Flow View (No Answers or Explanations Leaked)
    
    private func testFlowView(question: TOEICQuestion) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                // Progress Indicator
                HStack {
                    Text("題號：\(currentIndex + 1) / \(questions.count)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.purple)
                    Spacer()
                    Text("已作答：\(userAnswers.count) 題")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                // Question Card
                VStack(alignment: .leading, spacing: 14) {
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
                                    
                                    Text("請點擊下方播放聽力，並在考卷上選出最佳描述選項")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    
                    Text(question.prompt)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(20)
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
                
                // Audio Bar
                HStack {
                    Button(action: {
                        if audioPlayer.isPlaying {
                            audioPlayer.stop()
                        } else {
                            audioPlayer.playAudio(for: question)
                        }
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 15, weight: .bold))
                            Text(audioPlayer.isPlaying ? "暫停聽力" : "播放聽力")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(audioPlayer.isPlaying ? Color.orange : Color.purple)
                        .cornerRadius(12)
                    }
                    
                    Spacer()
                    
                    Text("正式考試流程・不顯示答案")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                
                // Options (Only Selection, No Reveal)
                VStack(spacing: 12) {
                    ForEach(0..<question.options.count, id: \.self) { idx in
                        let isSelected = userAnswers[question.id] == idx
                        Button(action: {
                            selectOption(idx, for: question)
                        }) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(isSelected ? Color.purple : Color.secondary.opacity(0.2))
                                        .frame(width: 32, height: 32)
                                    Text(optionLetter(for: idx))
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(isSelected ? .white : .primary)
                                }
                                
                                Text(question.options[idx])
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundColor(.primary)
                                    .multilineTextAlignment(.leading)
                                
                                Spacer()
                            }
                            .padding(14)
                            .background(isSelected ? Color.purple.opacity(0.12) : Color(.secondarySystemGroupedBackground))
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(isSelected ? Color.purple : Color.clear, lineWidth: 2)
                            )
                        }
                    }
                }
                
                // Navigation Prev / Next
                HStack(spacing: 16) {
                    Button(action: {
                        if currentIndex > 0 {
                            audioPlayer.stop()
                            currentIndex -= 1
                        }
                    }) {
                        HStack {
                            Image(systemName: "chevron.left")
                            Text("上一題")
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(currentIndex > 0 ? .purple : .gray.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(14)
                    }
                    .disabled(currentIndex == 0)
                    
                    if currentIndex < questions.count - 1 {
                        Button(action: {
                            audioPlayer.stop()
                            currentIndex += 1
                            checkCurrentQuestionEligibility()
                        }) {
                            HStack {
                                Text("下一題")
                                Image(systemName: "chevron.right")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.purple)
                            .cornerRadius(14)
                        }
                    } else {
                        Button(action: {
                            finishTest()
                        }) {
                            HStack {
                                Text("交卷計算成績")
                                Image(systemName: "checkmark.circle.fill")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green)
                            .cornerRadius(14)
                        }
                    }
                }
                .padding(.top, 10)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }
    
    // MARK: - Scorecard View (Complete Review & Explanations After Submission)
    
    private var scorecardView: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header Score Badge
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(Color.purple.opacity(0.15), lineWidth: 10)
                            .frame(width: 120, height: 120)
                        
                        Circle()
                            .trim(from: 0, to: CGFloat(accuracyPercentage) / 100.0)
                            .stroke(
                                LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 10, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 120, height: 120)
                        
                        VStack(spacing: 2) {
                            Text("\(accuracyPercentage)%")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            Text("正確率")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top, 10)
                    
                    Text("測驗完成！答對 \(correctCount) 題／共 \(questions.count) 題")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(24)
                
                // Complete Review Breakdown for each question
                VStack(alignment: .leading, spacing: 18) {
                    Text("全題逐項檢視與詳解")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    ForEach(Array(questions.enumerated()), id: \.element.id) { index, q in
                        reviewCard(index: index, question: q)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }
    
    @ViewBuilder
    private func reviewCard(index: Int, question: TOEICQuestion) -> some View {
        let userChoice = userAnswers[question.id]
        let isCorrect = userChoice == question.correctAnswer
        
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("第 \(index + 1) 題")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.purple)
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    Text(isCorrect ? "答對" : "答錯")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(isCorrect ? .green : .red)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((isCorrect ? Color.green : Color.red).opacity(0.12))
                .cornerRadius(8)
            }
            
            Text(question.prompt)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.primary)
            
            // User choice vs Correct answer
            HStack(spacing: 12) {
                Text("您的選擇：\(userChoice != nil ? optionLetter(for: userChoice!) : "未作答")")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(isCorrect ? .green : .red)
                
                Text("正確答案：\(optionLetter(for: question.correctAnswer))")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.green)
            }
            
            // Translations
            VStack(alignment: .leading, spacing: 4) {
                Text("【題目翻譯】\(question.promptTranslation)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                
                if !question.scriptTranslation.isEmpty && part != .part1 {
                    Text("【聽力原文】\n\(question.scriptTranslation)")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .padding(.top, 2)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.tertiarySystemGroupedBackground))
            .cornerRadius(10)
            
            // Key clue & Explanation
            VStack(alignment: .leading, spacing: 4) {
                Text("💡 解題策略：\(question.keyClue)")
                    .font(.system(size: 12))
                    .foregroundColor(.purple)
                
                ForEach(0..<question.optionExplanations.count, id: \.self) { i in
                    Text(question.optionExplanations[i])
                        .font(.system(size: 12))
                        .foregroundColor(i == question.correctAnswer ? .green : .secondary)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.06))
            .cornerRadius(10)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
    }
    
    private var emptyView: some View {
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
    
    private func selectOption(_ index: Int, for question: TOEICQuestion) {
        // Deduct quota when selecting / attempting a new question
        let allowed = usageManager.recordQuestionAttempt(part: part, questionId: question.id)
        if !allowed {
            showRewardedAdOffer = true
            return
        }
        userAnswers[question.id] = index
    }
    
    private func finishTest() {
        audioPlayer.stop()
        let result = TOEICTestResult(
            part: part,
            mode: .test,
            totalCount: questions.count,
            correctCount: correctCount,
            answers: userAnswers
        )
        TOEICTestHistoryManager.shared.saveResult(result)
        isTestFinished = true
    }
    
    private func watchRewardedAd() {
        AdManager.shared.showRewardedAd { sessionID in
            let granted = usageManager.grantBonusQuestion(for: part, count: 1, sessionID: sessionID)
            if granted {
                alertMessage = "🎉 已成功解鎖 1 題 \(part.title) 測驗！"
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
