import SwiftUI

// MARK: - TOEIC Reading Part 6 View (短文填空實作介面)
// 支援學習模式（即時解析反饋）與測驗模式（統一交卷計分）
// 整合紫色鸚鵡助教反饋與溫和 PRO 推薦

public struct TOEICReadingPart6View: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordManager = TOEICReadingRecordManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    
    // Units Data
    private let units: [TOEICReadingUnit]
    
    // Mode State (學習模式 vs. 測驗模式)
    @State private var selectedMode: TOEICReadingMode = .learn
    
    // Navigation & Interaction State
    @State private var currentUnitIndex: Int = 0
    @State private var currentQuestionIndexInUnit: Int = 0
    @State private var showChineseTranslation: Bool = false
    @State private var selectedOptionIndices: [String: Int] = [:] // questionId -> selectedOption (Learn Mode)
    @State private var testAnswers: [String: Int] = [:]          // questionId -> selectedOption (Test Mode)
    @State private var showUnitCompletionSheet: Bool = false
    @State private var showTestResultSheet: Bool = false
    @State private var showCompletionChoiceSheet: Bool = false
    @State private var isQuotaExhaustedTrigger: Bool = false
    @State private var isPassageExpanded: Bool = true
    @State private var showPaywall: Bool = false
    @State private var showShareUnlockSheet: Bool = false
    @State private var expandedReviewQuestionIds: Set<String> = []
    
    public init() {
        self.units = TOEICReadingBank.shared.getUnits(for: .part6)
    }
    
    private var currentUnit: TOEICReadingUnit? {
        guard currentUnitIndex >= 0 && currentUnitIndex < units.count else { return nil }
        return units[currentUnitIndex]
    }
    
    private var currentPassage: ReadingPassageItem? {
        currentUnit?.passages.first
    }
    
    private var currentQuestions: [TOEICReadingQuestion] {
        currentUnit?.questions ?? []
    }
    
    private var currentQuestion: TOEICReadingQuestion? {
        guard currentQuestionIndexInUnit >= 0 && currentQuestionIndexInUnit < currentQuestions.count else { return nil }
        return currentQuestions[currentQuestionIndexInUnit]
    }
    
    public var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Mode Selector Bar (學習模式 vs. 測驗模式)
                modeSelectorBar
                
                // Top Progress & Question Switcher Bar
                topNavigatorBar
                
                // Main Content Area
                ScrollView {
                    VStack(spacing: 16) {
                        // Passage Container Card
                        if let passage = currentPassage {
                            passageCard(passage: passage)
                        }
                        
                        // Active Question & Options Area
                        if let question = currentQuestion {
                            questionCard(question: question)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                
                // Bottom Action Bar
                bottomActionBar
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark")
                            Text("關閉")
                        }
                        .font(.system(size: 14, weight: .medium))
                    }
                }
                
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Part 6 短文填空")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        Text("篇章 \(currentUnitIndex + 1) / \(max(units.count, 1))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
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
                        
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showChineseTranslation.toggle()
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: showChineseTranslation ? "globe.asia.australia.fill" : "globe")
                                Text(showChineseTranslation ? "隱藏中文" : "全文翻譯")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(showChineseTranslation ? Color.purple.opacity(0.15) : Color(.tertiarySystemFill))
                            .foregroundColor(showChineseTranslation ? .purple : .primary)
                            .cornerRadius(8)
                        }
                    }
                }
            }
            .sheet(isPresented: $showUnitCompletionSheet) {
                unitSummarySheet
            }
            .sheet(isPresented: $showTestResultSheet) {
                testResultSummarySheet
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .reading)
            }
            .sheet(isPresented: $showCompletionChoiceSheet) {
                TOEICReadingCompletionChoiceView(
                    isQuotaExhausted: isQuotaExhaustedTrigger,
                    completedCount: recordManager.completedCount(for: .part6),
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
            .background(
                Color.clear
                    .sheet(isPresented: $showShareUnlockSheet) {
                        TOEICReadingShareUnlockView()
                    }
            )
            .onAppear {
                selectedMode = TOEICReadingModePreferences.getSavedMode(for: .part6)
                restoreSavedState()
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
                TOEICReadingModePreferences.saveMode(newMode, for: .part6)
                restoreSavedState()
            }
            
            Text(selectedMode.subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Top Navigator Bar
    
    private var topNavigatorBar: some View {
        VStack(spacing: 8) {
            // Unit Switcher Pills
            HStack(spacing: 8) {
                ForEach(0..<units.count, id: \.self) { uIndex in
                    Button(action: {
                        switchUnit(to: uIndex)
                    }) {
                        HStack(spacing: 4) {
                            Text("篇章 \(uIndex + 1)")
                                .font(.system(size: 12, weight: currentUnitIndex == uIndex ? .bold : .medium))
                            
                            let unitAnswered = units[uIndex].questions.filter { recordManager.isQuestionAnswered(questionId: $0.id, in: .part6) }.count
                            if unitAnswered == 4 {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(.green)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(currentUnitIndex == uIndex ? Color.purple : Color(.secondarySystemFill))
                        .foregroundColor(currentUnitIndex == uIndex ? .white : .primary)
                        .cornerRadius(12)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            
            // Question Switcher Pills for Active Unit
            HStack(spacing: 8) {
                ForEach(0..<currentQuestions.count, id: \.self) { qIndex in
                    let q = currentQuestions[qIndex]
                    let isAnsweredInLearn = recordManager.isQuestionAnswered(questionId: q.id, in: .part6)
                    let attempt = recordManager.getAttempt(questionId: q.id, in: .part6)
                    let isCorrect = attempt?.isCorrect ?? false
                    let isSelectedInTest = testAnswers[q.id] != nil
                    
                    Button(action: {
                        withAnimation {
                            currentQuestionIndexInUnit = qIndex
                        }
                    }) {
                        HStack(spacing: 4) {
                            Text("[\(131 + currentUnitIndex * 4 + qIndex)]")
                                .font(.system(size: 13, weight: currentQuestionIndexInUnit == qIndex ? .bold : .medium, design: .monospaced))
                            
                            if selectedMode == .learn {
                                if isAnsweredInLearn {
                                    Image(systemName: isCorrect ? "checkmark" : "xmark")
                                        .font(.system(size: 10, weight: .heavy))
                                }
                            } else {
                                if isSelectedInTest {
                                    Circle()
                                        .fill(Color.purple)
                                        .frame(width: 6, height: 6)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            currentQuestionIndexInUnit == qIndex
                                ? Color.indigo
                                : (selectedMode == .learn && isAnsweredInLearn
                                    ? (isCorrect ? Color.green.opacity(0.15) : Color.red.opacity(0.15))
                                    : (selectedMode == .test && isSelectedInTest ? Color.purple.opacity(0.15) : Color(.secondarySystemGroupedBackground)))
                        )
                        .foregroundColor(
                            currentQuestionIndexInUnit == qIndex
                                ? .white
                                : (selectedMode == .learn && isAnsweredInLearn
                                    ? (isCorrect ? .green : .red)
                                    : (selectedMode == .test && isSelectedInTest ? .purple : .secondary))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(currentQuestionIndexInUnit == qIndex ? Color.indigo : Color.clear, lineWidth: 1.5)
                        )
                        .cornerRadius(10)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Passage Card
    
    private func passageCard(passage: ReadingPassageItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header: Type badge & collapse toggle
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: passage.type.systemIcon)
                        .font(.system(size: 12))
                    Text(passage.type.badge)
                        .font(.system(size: 12, weight: .bold))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.purple.opacity(0.12))
                .foregroundColor(.purple)
                .cornerRadius(6)
                
                Text(passage.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Spacer()
                
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isPassageExpanded.toggle()
                    }
                }) {
                    Image(systemName: isPassageExpanded ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.secondary)
                }
            }
            
            if isPassageExpanded {
                Divider()
                
                // English Passage Text with Blank Highlighting
                Text(formatPassageText(passage.body))
                    .font(.system(size: 15, design: .serif))
                    .lineSpacing(6)
                    .foregroundColor(.primary)
                
                // Traditional Chinese Full Translation (Smooth Expand)
                if showChineseTranslation, let zh = passage.translationZh {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "character.book.closed.fill")
                                .font(.system(size: 12))
                            Text("繁體中文全文翻譯")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.indigo)
                        
                        Text(zh)
                            .font(.system(size: 14))
                            .lineSpacing(5)
                            .foregroundColor(.secondary)
                    }
                    .padding(12)
                    .background(Color.indigo.opacity(0.06))
                    .cornerRadius(10)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }
    
    // MARK: - Question Card
    
    private func questionCard(question: TOEICReadingQuestion) -> some View {
        let questionNumber = 131 + currentUnitIndex * 4 + currentQuestionIndexInUnit
        let selectedOption = selectedMode == .learn ? selectedOptionIndices[question.id] : testAnswers[question.id]
        let isAnswered = selectedOption != nil
        let isCorrect = selectedOption == question.correctAnswer
        
        return VStack(alignment: .leading, spacing: 14) {
            // Question Meta Header
            HStack {
                Text("題號 [\(questionNumber)]")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.indigo.opacity(0.12))
                    .cornerRadius(6)
                
                HStack(spacing: 4) {
                    Image(systemName: question.category.systemIcon)
                        .font(.system(size: 11))
                    Text(question.category.displayName)
                        .font(.system(size: 11, weight: .bold))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.purple.opacity(0.12))
                .foregroundColor(.purple)
                .cornerRadius(6)
                
                if question.isSentenceInsertion {
                    Text("句子插入題")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.15))
                        .foregroundColor(.orange)
                        .cornerRadius(4)
                }
                
                Spacer()
            }
            
            // Sentence Prompt
            Text(question.prompt)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.primary)
                .lineSpacing(4)
            
            // 4 Options
            VStack(spacing: 10) {
                ForEach(0..<question.options.count, id: \.self) { idx in
                    optionButton(
                        question: question,
                        optionIndex: idx,
                        optionText: question.options[idx],
                        selectedOption: selectedOption
                    )
                }
            }
            
            // Explanation Section & Parrot Mascot (Unfolds in Learn Mode upon answering)
            if selectedMode == .learn && isAnswered {
                VStack(spacing: 12) {
                    // Purple Parrot Companion Mascot
                    PurpleParrotCompanionView(
                        context: isCorrect ? .correctAnswer : .incorrectAnswer
                    )
                    
                    explanationSection(question: question)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }
    
    // MARK: - Option Button
    
    private func optionButton(
        question: TOEICReadingQuestion,
        optionIndex: Int,
        optionText: String,
        selectedOption: Int?
    ) -> some View {
        let isAnswered = selectedOption != nil
        let isUserChoice = selectedOption == optionIndex
        let isCorrectChoice = optionIndex == question.correctAnswer
        let letter = ["A", "B", "C", "D"][optionIndex]
        
        let backgroundColor: Color = {
            if selectedMode == .learn {
                if !isAnswered {
                    return Color(.tertiarySystemFill)
                }
                if isCorrectChoice {
                    return Color.green.opacity(0.12)
                }
                if isUserChoice && !isCorrectChoice {
                    return Color.red.opacity(0.12)
                }
                return Color(.tertiarySystemFill).opacity(0.6)
            } else {
                // Test Mode: neutral selection
                if isUserChoice {
                    return Color.purple.opacity(0.15)
                }
                return Color(.tertiarySystemFill)
            }
        }()
        
        let borderColor: Color = {
            if selectedMode == .learn {
                if !isAnswered {
                    return Color.clear
                }
                if isCorrectChoice {
                    return Color.green
                }
                if isUserChoice && !isCorrectChoice {
                    return Color.red
                }
                return Color.clear
            } else {
                if isUserChoice {
                    return Color.purple
                }
                return Color.clear
            }
        }()
        
        return Button(action: {
            handleOptionSelect(question: question, optionIndex: optionIndex)
        }) {
            HStack(alignment: .top, spacing: 10) {
                // Option Letter Badge
                Text(letter)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(
                        selectedMode == .learn && isAnswered && isCorrectChoice
                            ? .green
                            : (selectedMode == .test && isUserChoice ? .purple : .secondary)
                    )
                    .frame(width: 22, height: 22)
                    .background(Color(.secondarySystemFill))
                    .cornerRadius(6)
                
                // Option Text
                Text(optionText)
                    .font(.system(size: 14, weight: isUserChoice ? .bold : .regular))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                // Status Icon
                if selectedMode == .learn && isAnswered {
                    if isCorrectChoice {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.green)
                    } else if isUserChoice {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.red)
                    }
                } else if selectedMode == .test && isUserChoice {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.purple)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(backgroundColor)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: 1.5)
            )
            .cornerRadius(12)
        }
        .disabled(selectedMode == .learn && isAnswered)
    }
    
    // MARK: - Explanation Section
    
    private func explanationSection(question: TOEICReadingQuestion) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
            
            // Traditional Chinese Translation
            VStack(alignment: .leading, spacing: 4) {
                Text("中文句意翻譯")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.purple)
                Text(question.promptTranslation)
                    .font(.system(size: 14))
                    .foregroundColor(.primary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.06))
            .cornerRadius(8)
            
            // Detailed Strategy Explanation
            VStack(alignment: .leading, spacing: 4) {
                Text("核心破題解析")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.indigo)
                Text(question.explanation)
                    .font(.system(size: 13))
                    .lineSpacing(3)
                    .foregroundColor(.primary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.indigo.opacity(0.06))
            .cornerRadius(8)
            
            // Itemized Option Explanations
            VStack(alignment: .leading, spacing: 6) {
                Text("選項逐項剖析")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                
                ForEach(0..<question.optionExplanations.count, id: \.self) { oIdx in
                    Text(question.optionExplanations[oIdx])
                        .font(.system(size: 12))
                        .foregroundColor(oIdx == question.correctAnswer ? .green : .secondary)
                        .padding(.vertical, 2)
                }
            }
        }
    }
    
    // MARK: - Bottom Action Bar
    
    private var bottomActionBar: some View {
        HStack(spacing: 12) {
            // Previous Question Button
            Button(action: {
                if currentQuestionIndexInUnit > 0 {
                    withAnimation {
                        currentQuestionIndexInUnit -= 1
                    }
                } else if currentUnitIndex > 0 {
                    switchUnit(to: currentUnitIndex - 1)
                    currentQuestionIndexInUnit = 3
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("上一題")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(currentUnitIndex == 0 && currentQuestionIndexInUnit == 0 ? .secondary.opacity(0.5) : .primary)
                .frame(minWidth: 80)
                .padding(.vertical, 12)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
            }
            .disabled(currentUnitIndex == 0 && currentQuestionIndexInUnit == 0)
            
            // Reset / Retry Current Question (Learn Mode only)
            if selectedMode == .learn, let q = currentQuestion, selectedOptionIndices[q.id] != nil {
                Button(action: {
                    retryCurrentQuestion(questionId: q.id)
                }) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.secondary)
                        .padding(12)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                }
            }
            
            Spacer()
            
            // Next Question or Complete Unit / Submit Test Button
            if currentQuestionIndexInUnit < currentQuestions.count - 1 {
                Button(action: {
                    withAnimation {
                        currentQuestionIndexInUnit += 1
                    }
                }) {
                    HStack(spacing: 4) {
                        Text("下一題")
                        Image(systemName: "chevron.right")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color.purple)
                    .cornerRadius(12)
                }
            } else {
                // Last question in current unit
                if selectedMode == .learn {
                    Button(action: {
                        showUnitCompletionSheet = true
                    }) {
                        HStack(spacing: 4) {
                            Text("結算本篇成績")
                            Image(systemName: "chart.bar.fill")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(12)
                    }
                } else {
                    // Test Mode Submission
                    Button(action: {
                        submitTest()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                            Text("交卷結算")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Unit Summary Sheet (Learn Mode)
    
    private var unitSummarySheet: some View {
        ScrollView {
            VStack(spacing: 20) {
                Capsule()
                    .fill(Color.secondary.opacity(0.3))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                
                // Mascot Header
                PurpleParrotCompanionView(
                    context: .unitCompleted,
                    customTitle: "恭喜完成 Part 6 篇章 \(currentUnitIndex + 1)！",
                    customMessage: "太棒了！短文填空能強化上下文語意連結與文法敏銳度，繼續保持！"
                )
                
                let answeredCount = currentQuestions.filter { recordManager.isQuestionAnswered(questionId: $0.id, in: .part6) }.count
                let correctCount = currentQuestions.filter {
                    recordManager.getAttempt(questionId: $0.id, in: .part6)?.isCorrect == true
                }.count
                let accuracy = answeredCount > 0 ? (Double(correctCount) / Double(answeredCount)) * 100.0 : 0.0
                
                VStack(spacing: 12) {
                    Text("\(correctCount) / \(currentQuestions.count)")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundColor(correctCount == 4 ? .green : .indigo)
                    
                    Text("本篇答對率 \(Int(accuracy))%")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(18)
                .padding(.horizontal, 20)
                
                // Gentle PRO Recommendation Card (Non-blocking, shown at most once per unit completion)
                GentleProRecommendationCard(
                    unit: .toeicPart6,
                    onExplorePro: {
                        showUnitCompletionSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            showPaywall = true
                        }
                    }
                )
                .padding(.horizontal, 20)
                
                VStack(spacing: 12) {
                    if currentUnitIndex < units.count - 1 {
                        Button(action: {
                            showUnitCompletionSheet = false
                            switchUnit(to: currentUnitIndex + 1)
                        }) {
                            HStack {
                                Text("挑戰下一篇章 (\(currentUnitIndex + 2)/\(units.count))")
                                Image(systemName: "arrow.right")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.purple)
                            .cornerRadius(14)
                        }
                    }
                    
                    Button(action: {
                        showUnitCompletionSheet = false
                    }) {
                        Text("檢視本篇詳解")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Test Result Summary Sheet (Test Mode)
    
    private var testResultSummarySheet: some View {
        ScrollView {
            VStack(spacing: 20) {
                Capsule()
                    .fill(Color.secondary.opacity(0.3))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                
                // Mascot Header
                PurpleParrotCompanionView(
                    context: .unitCompleted,
                    customTitle: "測驗結束！Part 6 成績單",
                    customMessage: "模擬測驗能客觀反映您的解題速度與專注度，來看看這篇的逐題解析吧！"
                )
                
                let testCount = currentQuestions.count
                let correctCount = currentQuestions.filter { q in
                    let userChoice = testAnswers[q.id]
                    return userChoice == q.correctAnswer
                }.count
                let accuracy = testCount > 0 ? (Double(correctCount) / Double(testCount)) * 100.0 : 0.0
                
                // Score card
                VStack(spacing: 10) {
                    Text("\(correctCount) / \(testCount)")
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundColor(correctCount == testCount ? .green : (correctCount >= 2 ? .indigo : .orange))
                    
                    Text("測驗得分率 \(Int(accuracy.rounded()))%")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(18)
                .padding(.horizontal, 20)
                
                // Gentle PRO Recommendation Card
                GentleProRecommendationCard(
                    unit: .toeicPart6,
                    onExplorePro: {
                        showTestResultSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            showPaywall = true
                        }
                    }
                )
                .padding(.horizontal, 20)
                
                // Question Review Breakdown
                VStack(alignment: .leading, spacing: 12) {
                    Text("逐題檢討與詳細解析")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 20)
                    
                    ForEach(0..<currentQuestions.count, id: \.self) { idx in
                        let q = currentQuestions[idx]
                        let userChoice = testAnswers[q.id]
                        let isCorrect = userChoice == q.correctAnswer
                        let isExpanded = expandedReviewQuestionIds.contains(q.id)
                        let questionNum = 131 + currentUnitIndex * 4 + idx
                        
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("[\(questionNum)] \(q.prompt)")
                                    .font(.system(size: 14, weight: .semibold))
                                    .lineLimit(isExpanded ? nil : 1)
                                
                                Spacer()
                                
                                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(isCorrect ? .green : .red)
                                
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        if isExpanded {
                                            expandedReviewQuestionIds.remove(q.id)
                                        } else {
                                            expandedReviewQuestionIds.insert(q.id)
                                        }
                                    }
                                }) {
                                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            HStack(spacing: 8) {
                                Text("您的回答: \(userChoice != nil ? ["(A)","(B)","(C)","(D)"][userChoice!] : "未作答")")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(isCorrect ? .green : .red)
                                
                                Text("•")
                                    .foregroundColor(.secondary)
                                
                                Text("正確答案: \((["(A)","(B)","(C)","(D)"][q.correctAnswer]))")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.green)
                            }
                            
                            if isExpanded {
                                Divider()
                                explanationSection(question: q)
                            }
                        }
                        .padding(14)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .padding(.horizontal, 20)
                    }
                }
                
                // Action Buttons
                VStack(spacing: 12) {
                    if currentUnitIndex < units.count - 1 {
                        Button(action: {
                            showTestResultSheet = false
                            testAnswers.removeAll()
                            expandedReviewQuestionIds.removeAll()
                            switchUnit(to: currentUnitIndex + 1)
                        }) {
                            HStack {
                                Text("前往下一篇章測驗 (\(currentUnitIndex + 2)/\(units.count))")
                                Image(systemName: "arrow.right")
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.purple)
                            .cornerRadius(14)
                        }
                    }
                    
                    Button(action: {
                        showTestResultSheet = false
                        testAnswers.removeAll()
                        expandedReviewQuestionIds.removeAll()
                        currentQuestionIndexInUnit = 0
                    }) {
                        Text("重新進行本篇測驗")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.purple)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(12)
                    }
                    
                    Button(action: {
                        showTestResultSheet = false
                    }) {
                        Text("關閉成績單")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Actions & State Helpers
    
    private func handleOptionSelect(question: TOEICReadingQuestion, optionIndex: Int) {
        if selectedMode == .learn {
            if !usageManager.canAnswer(questionId: question.id) {
                isQuotaExhaustedTrigger = true
                showCompletionChoiceSheet = true
                return
            }
            usageManager.consumeQuota(for: question.id)
            
            selectedOptionIndices[question.id] = optionIndex
            let isCorrect = optionIndex == question.correctAnswer
            
            recordManager.recordAttempt(
                questionId: question.id,
                selectedOption: optionIndex,
                isCorrect: isCorrect,
                for: .part6
            )
            
            let completed = recordManager.completedCount(for: .part6)
            let isChristmas = ChristmasThemeManager.shared.isChristmasThemeActive
            usageManager.evaluateAndRecordDiagnostic(completedCount: completed, isChristmasActive: isChristmas)
            
            if usageManager.shouldTriggerSharePromptAfterFirstQuestion(completedCount: completed) {
                usageManager.markFirstQuestionSharePromptSeen()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    #if DEBUG
                    print("🎄 [ChristmasPromptDiagnostic] 1.2s delay elapsed (Part 6) -> Setting showShareUnlockSheet = true")
                    #endif
                    showShareUnlockSheet = true
                }
            }
        } else {
            // Test Mode: record in-memory selection
            testAnswers[question.id] = optionIndex
        }
    }
    
    private func submitTest() {
        // Submit test in-memory answers to database
        var answered = 0
        var correct = 0
        for q in currentQuestions {
            if let userChoice = testAnswers[q.id] {
                if !usageManager.canAnswer(questionId: q.id) {
                    isQuotaExhaustedTrigger = true
                    showCompletionChoiceSheet = true
                    return
                }
                usageManager.consumeQuota(for: q.id)
                let isCorrect = userChoice == q.correctAnswer
                answered += 1
                if isCorrect { correct += 1 }
                recordManager.recordAttempt(
                    questionId: q.id,
                    selectedOption: userChoice,
                    isCorrect: isCorrect,
                    for: .part6
                )
            }
        }
        if answered > 0 {
            let unit = currentUnitIndex < units.count ? units[currentUnitIndex] : nil
            recordManager.recordCompletedSession(
                part: .part6,
                unitId: unit?.id,
                unitTitle: unit?.displayTitle ?? "Part 6 短文填空測驗",
                mode: "test",
                totalCount: answered,
                correctCount: correct
            )
        }
        showTestResultSheet = true
    }
    
    private func retryCurrentQuestion(questionId: String) {
        selectedOptionIndices.removeValue(forKey: questionId)
    }
    
    private func switchUnit(to index: Int) {
        guard index >= 0 && index < units.count else { return }
        withAnimation {
            currentUnitIndex = index
            currentQuestionIndexInUnit = 0
            isPassageExpanded = true
            restoreSavedState()
        }
    }
    
    private func restoreSavedState() {
        for q in currentQuestions {
            if let attempt = recordManager.getAttempt(questionId: q.id, in: .part6) {
                selectedOptionIndices[q.id] = attempt.selectedOption
            }
        }
    }
    
    private func formatPassageText(_ text: String) -> AttributedString {
        var attributed = AttributedString(text)
        // Highlight active question blank in passage
        let activeNumber = 131 + currentUnitIndex * 4 + currentQuestionIndexInUnit
        let activeTag = "[\(activeNumber)]"
        
        if let range = attributed.range(of: activeTag) {
            attributed[range].foregroundColor = .indigo
            attributed[range].font = .system(size: 15, weight: .heavy, design: .monospaced)
        }
        
        return attributed
    }
}
