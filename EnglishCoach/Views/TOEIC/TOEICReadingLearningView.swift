import SwiftUI

// MARK: - TOEIC Reading Learning View (Part 5 單句填空學習與測驗介面)

public struct TOEICReadingLearningView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordManager = TOEICReadingRecordManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    @StateObject private var gentleRecManager = GentleRecommendationManager.shared
    
    public let part: TOEICReadingPart
    
    @State private var questions: [TOEICReadingQuestion] = []
    @State private var currentIndex: Int = 0
    @State private var selectedOption: Int? = nil
    @State private var isAnswerSubmitted: Bool = false
    @State private var showResetConfirmation: Bool = false
    @State private var showPaywall: Bool = false
    @State private var showShareUnlockSheet: Bool = false
    
    // Mode Management (Learn vs. Test)
    @State private var selectedMode: TOEICReadingMode = .learn
    @State private var testAnswers: [String: Int] = [:] // questionId -> selectedOption
    @State private var showTestResultSheet: Bool = false
    @State private var showUnitCompletionSheet: Bool = false
    @State private var showCompletionChoiceSheet: Bool = false
    @State private var isQuotaExhaustedTrigger: Bool = false
    @State private var expandedQuestionDetailId: String? = nil
    
    public init(part: TOEICReadingPart = .part5) {
        self.part = part
    }
    
    private var currentQuestion: TOEICReadingQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }
    
    public var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Mode Selector Bar (學習模式 vs. 測驗模式)
                modeSelectorBar
                
                // Top Progress and Metrics Bar
                topMetricsBar
                
                // Question Content Area
                ScrollView {
                    VStack(spacing: 20) {
                        if let question = currentQuestion {
                            questionCard(for: question)
                            optionsSection(for: question)
                            
                            if selectedMode == .learn && isAnswerSubmitted {
                                explanationSection(for: question)
                            }
                        } else {
                            loadingOrEmptyView
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                
                // Bottom Navigation Toolbar
                bottomNavigationBar
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(part.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 8) {
                        if !premiumManager.isPremium {
                            Button(action: { showPaywall = true }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 11))
                                    Text("PRO")
                                        .font(.system(size: 12, weight: .bold))
                                }
                                .foregroundColor(.purple)
                            }
                        }
                        
                        Button(action: { showResetConfirmation = true }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.purple)
                        }
                        .accessibilityLabel("重新練習本單元")
                    }
                }
            }
            .confirmationDialog("重新練習 Part 5", isPresented: $showResetConfirmation, titleVisibility: .visible) {
                Button("清空紀錄並從頭開始", role: .destructive) {
                    resetPractice()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("這將會清除您目前在 Part 5 的答題紀錄與正確率統計，確定要重新開始嗎？")
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .reading)
            }
            .sheet(isPresented: $showCompletionChoiceSheet) {
                TOEICReadingCompletionChoiceView(
                    isQuotaExhausted: isQuotaExhaustedTrigger,
                    completedCount: recordManager.completedCount(for: part),
                    onTakeBreak: {
                        dismiss()
                    },
                    onContinueLearning: {
                        showCompletionChoiceSheet = false
                    },
                    onViewMistakes: {
                        showCompletionChoiceSheet = false
                    },
                    onExplorePro: {
                        showCompletionChoiceSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            showPaywall = true
                        }
                    },
                    onAdRewardSuccess: {
                        showCompletionChoiceSheet = false
                    }
                )
            }
            .sheet(isPresented: $showUnitCompletionSheet) {
                unitCompletionSummarySheet
            }
            .sheet(isPresented: $showTestResultSheet) {
                testResultSummarySheet
            }
            .background(
                Color.clear
                    .sheet(isPresented: $showShareUnlockSheet) {
                        TOEICReadingShareUnlockView()
                    }
            )
            .onAppear {
                selectedMode = TOEICReadingModePreferences.getSavedMode(for: part)
                loadQuestions()
            }
        }
    }
    
    // MARK: - Mode Selector Bar
    
    private var modeSelectorBar: some View {
        VStack(spacing: 6) {
            Picker("模式", selection: $selectedMode) {
                ForEach(TOEICReadingMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedMode) { newMode in
                TOEICReadingModePreferences.saveMode(newMode, for: part)
                loadCurrentQuestionState()
            }
            
            Text(selectedMode.subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Top Metrics Bar
    
    private var topMetricsBar: some View {
        HStack {
            // Question index counter
            HStack(spacing: 4) {
                Text("題號")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                Text("\(currentIndex + 1)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.purple)
                Text("/ \(questions.count)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if selectedMode == .learn {
                // Accuracy Badge in Learn Mode
                let currentAccuracy = recordManager.accuracy(for: part)
                let completed = recordManager.completedCount(for: part)
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.system(size: 13))
                    Text("正確率 \(Int(currentAccuracy.rounded()))% (\(recordManager.correctCount(for: part))/\(completed))")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
            } else {
                // Answered counter in Test Mode (does not reveal accuracy)
                let answeredCount = testAnswers.count
                HStack(spacing: 6) {
                    Image(systemName: "timer")
                        .foregroundColor(.orange)
                        .font(.system(size: 13))
                    Text("已作答 \(answeredCount)/\(questions.count)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Question Card
    
    private func questionCard(for question: TOEICReadingQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Tag & Category Header
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: question.category.systemIcon)
                        .font(.system(size: 11, weight: .bold))
                    Text(question.category.displayName)
                        .font(.system(size: 11, weight: .bold))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.purple.opacity(0.12))
                .foregroundColor(.purple)
                .cornerRadius(6)
                
                Spacer()
                
                // Difficulty Badge
                difficultyBadge(for: question.difficulty)
            }
            
            // English Prompt
            Text(question.prompt)
                .font(.system(size: 17, weight: .medium, design: .serif))
                .foregroundColor(.primary)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
            
            // Translation (shown in Learn Mode if answered)
            if selectedMode == .learn && isAnswerSubmitted {
                VStack(alignment: .leading, spacing: 4) {
                    Text("中文翻譯：")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                    Text(question.promptTranslation)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineSpacing(4)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.tertiarySystemGroupedBackground))
                .cornerRadius(8)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
        )
    }
    
    // MARK: - Options Section
    
    private func optionsSection(for question: TOEICReadingQuestion) -> some View {
        VStack(spacing: 12) {
            ForEach(0..<question.options.count, id: \.self) { index in
                optionRow(index: index, text: question.options[index], question: question)
            }
        }
    }
    
    private func optionRow(index: Int, text: String, question: TOEICReadingQuestion) -> some View {
        let isSelected: Bool = (selectedMode == .learn) ? (selectedOption == index) : (testAnswers[question.id] == index)
        let isCorrect: Bool = (question.correctAnswer == index)
        
        let backgroundColor: Color = {
            if selectedMode == .learn {
                if isAnswerSubmitted {
                    if isCorrect {
                        return Color.green.opacity(0.12)
                    } else if isSelected {
                        return Color.red.opacity(0.12)
                    } else {
                        return Color(.secondarySystemGroupedBackground)
                    }
                } else {
                    return isSelected ? Color.purple.opacity(0.12) : Color(.secondarySystemGroupedBackground)
                }
            } else {
                return isSelected ? Color.purple.opacity(0.12) : Color(.secondarySystemGroupedBackground)
            }
        }()
        
        let borderColor: Color = {
            if selectedMode == .learn {
                if isAnswerSubmitted {
                    if isCorrect {
                        return Color.green
                    } else if isSelected {
                        return Color.red
                    } else {
                        return Color.clear
                    }
                } else {
                    return isSelected ? Color.purple : Color.clear
                }
            } else {
                return isSelected ? Color.purple : Color.clear
            }
        }()
        
        let iconName: String = {
            if selectedMode == .learn {
                if isAnswerSubmitted {
                    if isCorrect {
                        return "checkmark.circle.fill"
                    } else if isSelected {
                        return "xmark.circle.fill"
                    } else {
                        return "circle"
                    }
                } else {
                    return isSelected ? "largecircle.fill.circle" : "circle"
                }
            } else {
                return isSelected ? "checkmark.circle.fill" : "circle"
            }
        }()
        
        let iconColor: Color = {
            if selectedMode == .learn {
                if isAnswerSubmitted {
                    if isCorrect {
                        return .green
                    } else if isSelected {
                        return .red
                    } else {
                        return .secondary.opacity(0.4)
                    }
                } else {
                    return isSelected ? .purple : .secondary.opacity(0.4)
                }
            } else {
                return isSelected ? .purple : .secondary.opacity(0.4)
            }
        }()
        
        return Button(action: {
            if selectedMode == .learn {
                guard !isAnswerSubmitted else { return }
                selectOption(index, for: question)
            } else {
                selectTestOption(index, for: question)
            }
        }) {
            HStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.system(size: 18))
                    .foregroundColor(iconColor)
                
                Text(text)
                    .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected && (selectedMode == .test || !isAnswerSubmitted) ? .purple : .primary)
                    .multilineTextAlignment(.leading)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 12).fill(backgroundColor))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(borderColor, lineWidth: 1.5))
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(selectedMode == .learn && isAnswerSubmitted)
    }
    
    // MARK: - Explanation Section (Learn Mode only)
    
    private func explanationSection(for question: TOEICReadingQuestion) -> some View {
        let isUserCorrect = selectedOption == question.correctAnswer
        return VStack(alignment: .leading, spacing: 14) {
            // Purple Parrot Companion feedback
            PurpleParrotCompanionView(
                context: isUserCorrect ? .correctAnswer : .incorrectAnswer,
                compact: true
            )
            
            // Header Result
            HStack(spacing: 8) {
                Image(systemName: isUserCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(isUserCorrect ? .green : .orange)
                    .font(.system(size: 18))
                Text(isUserCorrect ? "回答正確！" : "回答錯誤，正確答案是 \(optionLetter(for: question.correctAnswer))")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(isUserCorrect ? .green : .orange)
            }
            
            Divider()
            
            // Detailed Explanation
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.purple)
                        .font(.system(size: 13))
                    Text("解題關鍵策略：")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                }
                
                Text(question.explanation)
                    .font(.system(size: 13.5))
                    .foregroundColor(.secondary)
                    .lineSpacing(4)
            }
            
            // Itemized Option Explanations
            if !question.optionExplanations.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("選項逐項剖析：")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(question.optionExplanations, id: \.self) { item in
                            Text(item)
                                .font(.system(size: 12.5))
                                .foregroundColor(.secondary)
                                .lineSpacing(2)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.tertiarySystemGroupedBackground))
                .cornerRadius(8)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Bottom Navigation Bar
    
    private var bottomNavigationBar: some View {
        HStack {
            // Previous Button
            Button(action: goToPreviousQuestion) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("上一題")
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(currentIndex > 0 ? .purple : .secondary.opacity(0.5))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(10)
            }
            .disabled(currentIndex <= 0)
            
            Spacer()
            
            if selectedMode == .learn {
                // Next / Finish in Learn Mode
                if currentIndex < questions.count - 1 {
                    Button(action: goToNextQuestion) {
                        HStack(spacing: 4) {
                            Text("下一題")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(10)
                    }
                } else {
                    Button(action: { showUnitCompletionSheet = true }) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark")
                            Text("完成練習")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.green)
                        .cornerRadius(10)
                    }
                }
            } else {
                // Test Mode navigation
                if currentIndex < questions.count - 1 {
                    Button(action: goToNextQuestion) {
                        HStack(spacing: 4) {
                            Text("下一題")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(10)
                    }
                } else {
                    Button(action: submitTest) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.doc.fill")
                            Text("交卷結算")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.orange)
                        .cornerRadius(10)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Unit Completion Summary Sheet (Learn Mode)
    
    private var unitCompletionSummarySheet: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Mascot Companion Celebration
                    PurpleParrotCompanionView(
                        context: .unitCompleted,
                        customSpeech: "太棒了！又完成一個學習目標！Part 5 練習順利完成囉！"
                    )
                    
                    // Metrics Card
                    let completed = recordManager.completedCount(for: part)
                    let correct = recordManager.correctCount(for: part)
                    let accuracy = recordManager.accuracy(for: part)
                    
                    VStack(spacing: 12) {
                        Text("Part 5 學習成果結算")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.primary)
                        
                        HStack(spacing: 24) {
                            metricBox(label: "已完成題數", value: "\(completed) / \(questions.count)")
                            metricBox(label: "答對題數", value: "\(correct) 題")
                            metricBox(label: "平均正確率", value: "\(Int(accuracy.rounded()))%")
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                    
                    // Gentle PRO Recommendation Card (Shown at most once, non-blocking)
                    if gentleRecManager.shouldShowRecommendation(for: .toeicPart5) {
                        GentleProRecommendationCard(
                            unit: .toeicPart5,
                            onExplorePro: {
                                showUnitCompletionSheet = false
                                showPaywall = true
                            },
                            onDismiss: {
                                gentleRecManager.markRecommendationShown(for: .toeicPart5)
                                showUnitCompletionSheet = false
                            }
                        )
                    }
                    
                    // Close Action
                    Button(action: {
                        showUnitCompletionSheet = false
                        dismiss()
                    }) {
                        Text("完成並返回閱讀主頁")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                            .cornerRadius(12)
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("單元結算")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") {
                        showUnitCompletionSheet = false
                    }
                }
            }
        }
    }
    
    // MARK: - Test Result Summary Sheet (Test Mode)
    
    private var testResultSummarySheet: some View {
        let totalQuestions = questions.count
        let answeredQuestions = questions.filter { testAnswers[$0.id] != nil }
        let correctQuestions = questions.filter { testAnswers[$0.id] == $0.correctAnswer }
        let accuracy = totalQuestions > 0 ? (Double(correctQuestions.count) / Double(totalQuestions)) * 100.0 : 0.0
        
        return NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Mascot Companion Feedback
                    PurpleParrotCompanionView(
                        context: .unitCompleted,
                        customSpeech: accuracy >= 70 ? "答對了！你的英文越來越好了！模考成果相當亮眼！" : "沒關係，我們一起看看解題關鍵，檢討是進步的開始！"
                    )
                    
                    // Score Overview Card
                    VStack(spacing: 12) {
                        Text("模擬測驗成績單")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.primary)
                        
                        HStack(spacing: 24) {
                            metricBox(label: "得分 / 總題數", value: "\(correctQuestions.count) / \(totalQuestions)")
                            metricBox(label: "測驗作答率", value: "\(answeredQuestions.count)/\(totalQuestions)")
                            metricBox(label: "測驗正確率", value: "\(Int(accuracy.rounded()))%")
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                    
                    // Question By Question Review
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("逐題檢討與完整解析")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.primary)
                            Spacer()
                            Text("點選可展開詳細剖析")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        
                        ForEach(Array(questions.enumerated()), id: \.element.id) { idx, q in
                            testQuestionReviewRow(index: idx, question: q)
                        }
                    }
                    
                    // Gentle PRO Recommendation Card (Shown at most once, non-blocking)
                    if gentleRecManager.shouldShowRecommendation(for: .toeicPart5) {
                        GentleProRecommendationCard(
                            unit: .toeicPart5,
                            onExplorePro: {
                                showTestResultSheet = false
                                showPaywall = true
                            },
                            onDismiss: {
                                gentleRecManager.markRecommendationShown(for: .toeicPart5)
                            }
                        )
                    }
                    
                    // Action Buttons
                    VStack(spacing: 10) {
                        Button(action: {
                            showTestResultSheet = false
                            testAnswers.removeAll()
                            currentIndex = 0
                        }) {
                            Text("重新再測一次")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.purple)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.purple.opacity(0.12))
                                .cornerRadius(12)
                        }
                        
                        Button(action: {
                            showTestResultSheet = false
                            dismiss()
                        }) {
                            Text("完成測驗並返回主頁")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("測驗結果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        showTestResultSheet = false
                    }
                }
            }
        }
    }
    
    private func testQuestionReviewRow(index: Int, question: TOEICReadingQuestion) -> some View {
        let userAns = testAnswers[question.id]
        let isCorrect = userAns == question.correctAnswer
        let isExpanded = expandedQuestionDetailId == question.id
        
        return VStack(alignment: .leading, spacing: 8) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    expandedQuestionDetailId = isExpanded ? nil : question.id
                }
            }) {
                HStack(spacing: 10) {
                    // Result icon
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(isCorrect ? .green : .red)
                        .font(.system(size: 18))
                    
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("第 \(index + 1) 題")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.primary)
                            
                            if isCorrect {
                                Text("答對")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.green)
                            } else {
                                Text("答錯 (您的選擇: \(userAns != nil ? optionLetter(for: userAns!) : "未作答") / 正確: \(optionLetter(for: question.correctAnswer)))")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.red)
                            }
                        }
                        
                        Text(question.prompt)
                            .font(.system(size: 13, design: .serif))
                            .foregroundColor(.secondary)
                            .lineLimit(isExpanded ? nil : 1)
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
            }
            .buttonStyle(PlainButtonStyle())
            
            // Expanded Detailed Explanation & Translation
            if isExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("中文翻譯：")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.secondary)
                        Text(question.promptTranslation)
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("解題關鍵策略：")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.purple)
                        Text(question.explanation)
                            .font(.system(size: 12.5))
                            .foregroundColor(.secondary)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("選項逐項剖析：")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.secondary)
                        ForEach(question.optionExplanations, id: \.self) { item in
                            Text(item)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .cornerRadius(10)
                .padding(.horizontal, 4)
            }
        }
    }
    
    private func metricBox(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.purple)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Helpers & Actions
    
    private func loadQuestions() {
        questions = TOEICReadingBank.shared.getQuestions(for: part)
        loadCurrentQuestionState()
    }
    
    private func loadCurrentQuestionState() {
        guard let q = currentQuestion else { return }
        if selectedMode == .learn {
            if let previousAttempt = recordManager.getAttempt(questionId: q.id, for: part) {
                selectedOption = previousAttempt.selectedOption
                isAnswerSubmitted = true
            } else {
                selectedOption = nil
                isAnswerSubmitted = false
            }
        }
    }
    
    private func selectOption(_ index: Int, for question: TOEICReadingQuestion) {
        if !usageManager.canAnswer(questionId: question.id) {
            isQuotaExhaustedTrigger = true
            showCompletionChoiceSheet = true
            return
        }
        usageManager.consumeQuota(for: question.id)
        
        selectedOption = index
        let isCorrect = (index == question.correctAnswer)
        isAnswerSubmitted = true
        
        // Persist attempt in recordManager
        recordManager.recordAttempt(
            questionId: question.id,
            selectedOption: index,
            isCorrect: isCorrect,
            for: part
        )
        
        let completed = recordManager.completedCount(for: part)
        let isChristmas = ChristmasThemeManager.shared.isChristmasThemeActive
        usageManager.evaluateAndRecordDiagnostic(completedCount: completed, isChristmasActive: isChristmas)
        
        if usageManager.shouldTriggerSharePromptAfterFirstQuestion(completedCount: completed) {
            usageManager.markFirstQuestionSharePromptSeen()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                #if DEBUG
                print("🎄 [ChristmasPromptDiagnostic] 1.2s delay elapsed -> Setting showShareUnlockSheet = true")
                #endif
                showShareUnlockSheet = true
            }
        }
    }
    
    private func selectTestOption(_ index: Int, for question: TOEICReadingQuestion) {
        if !usageManager.canAnswer(questionId: question.id) {
            isQuotaExhaustedTrigger = true
            showCompletionChoiceSheet = true
            return
        }
        usageManager.consumeQuota(for: question.id)
        testAnswers[question.id] = index
    }
    
    private func submitTest() {
        // Record all submitted test attempts in recordManager
        var answered = 0
        var correct = 0
        for q in questions {
            if let userSelection = testAnswers[q.id] {
                let isCorrect = userSelection == q.correctAnswer
                answered += 1
                if isCorrect { correct += 1 }
                recordManager.recordAttempt(
                    questionId: q.id,
                    selectedOption: userSelection,
                    isCorrect: isCorrect,
                    for: part
                )
            }
        }
        if answered > 0 {
            recordManager.recordCompletedSession(
                part: part,
                unitId: nil,
                unitTitle: "\(part.title) 測驗",
                mode: "test",
                totalCount: answered,
                correctCount: correct
            )
        }
        showTestResultSheet = true
    }
    
    private func goToPreviousQuestion() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
        loadCurrentQuestionState()
    }
    
    private func goToNextQuestion() {
        guard currentIndex < questions.count - 1 else { return }
        currentIndex += 1
        loadCurrentQuestionState()
    }
    
    private func resetPractice() {
        recordManager.resetRecord(for: part)
        testAnswers.removeAll()
        currentIndex = 0
        loadCurrentQuestionState()
    }
    
    private func optionLetter(for index: Int) -> String {
        switch index {
        case 0: return "(A)"
        case 1: return "(B)"
        case 2: return "(C)"
        case 3: return "(D)"
        default: return ""
        }
    }
    
    private func difficultyBadge(for level: Int) -> some View {
        let (text, color): (String, Color) = {
            switch level {
            case 1: return ("550+ 基礎", .blue)
            case 2: return ("750+ 進階", .orange)
            default: return ("860+ 金證", .red)
            }
        }()
        
        return Text(text)
            .font(.system(size: 11, weight: .bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.12))
            .foregroundColor(color)
            .cornerRadius(4)
    }
    
    private var loadingOrEmptyView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("正在載入題目...")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 50)
    }
}
