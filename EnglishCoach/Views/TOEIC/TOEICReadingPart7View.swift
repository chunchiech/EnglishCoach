import SwiftUI

// MARK: - TOEIC Reading Part 7 View (長篇閱讀理解實作介面)
// 支援 Single Passages (29 題), Double Passages (10 題), Triple Passages (15 題)
// 題號標準對應 147 至 200 題
// 支援學習模式（即時解析反饋）與測驗模式（統一交卷計分）
// 整合紫色鸚鵡助教反饋與溫和 PRO 推薦

public struct TOEICReadingPart7View: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordManager = TOEICReadingRecordManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    
    // Units Data
    private let allUnits: [TOEICReadingUnit]
    
    // Mode State (學習模式 vs. 測驗模式)
    @State private var selectedMode: TOEICReadingMode = .learn
    
    // Filter State
    public enum SetFilter: String, CaseIterable, Identifiable {
        case all = "全部"
        case single = "單篇 (56題)"
        case double = "雙篇 (35題)"
        case triple = "三篇 (15題)"
        
        public var id: String { rawValue }
    }
    @State private var selectedFilter: SetFilter = .all
    
    // Navigation & Interaction State
    @State private var currentFilteredUnitIndex: Int = 0
    @State private var currentQuestionIndexInUnit: Int = 0
    @State private var activePassageTab: Int = 0
    @State private var showChineseTranslation: Bool = false
    @State private var selectedOptionIndices: [String: Int] = [:] // questionId -> selectedOption (Learn Mode)
    @State private var testAnswers: [String: Int] = [:]          // questionId -> selectedOption (Test Mode)
    @State private var showUnitCompletionSheet: Bool = false
    @State private var showTestResultSheet: Bool = false
    @State private var showCompletionChoiceSheet: Bool = false
    @State private var isQuotaExhaustedTrigger: Bool = false
    @State private var isPassageCardExpanded: Bool = true
    @State private var showPaywall: Bool = false
    @State private var showShareUnlockSheet: Bool = false
    @State private var expandedReviewQuestionIds: Set<String> = []
    
    public init() {
        self.allUnits = TOEICReadingBank.shared.getUnits(for: .part7)
    }
    
    // Filtered Units
    private var filteredUnits: [TOEICReadingUnit] {
        switch selectedFilter {
        case .all:
            return allUnits
        case .single:
            return allUnits.filter { $0.resolvedSetType == .single }
        case .double:
            return allUnits.filter { $0.resolvedSetType == .double }
        case .triple:
            return allUnits.filter { $0.resolvedSetType == .triple }
        }
    }
    
    private var currentUnit: TOEICReadingUnit? {
        guard currentFilteredUnitIndex >= 0 && currentFilteredUnitIndex < filteredUnits.count else { return nil }
        return filteredUnits[currentFilteredUnitIndex]
    }
    
    private var currentPassages: [ReadingPassageItem] {
        currentUnit?.passages ?? []
    }
    
    private var activePassage: ReadingPassageItem? {
        guard !currentPassages.isEmpty else { return nil }
        if activePassageTab >= 0 && activePassageTab < currentPassages.count {
            return currentPassages[activePassageTab]
        }
        return currentPassages.first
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
                
                // Top Segment Filter Bar
                filterSegmentBar
                
                // Unit & Question Switcher Pills
                unitAndQuestionSwitcherBar
                
                // Main Content Area
                ScrollView {
                    VStack(spacing: 16) {
                        // Passages Multi-Tab Card
                        if !currentPassages.isEmpty {
                            passagesCard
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
                        Text("Part 7 閱讀理解")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        if let unit = currentUnit {
                            Text("\(unit.resolvedSetType.title) ・ 題組 \(currentFilteredUnitIndex + 1)/\(filteredUnits.count)")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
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
                    completedCount: recordManager.completedCount(for: .part7),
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
                selectedMode = TOEICReadingModePreferences.getSavedMode(for: .part7)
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
                TOEICReadingModePreferences.saveMode(newMode, for: .part7)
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
    
    // MARK: - Top Filter Bar
    
    private var filterSegmentBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SetFilter.allCases) { filter in
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedFilter = filter
                            currentFilteredUnitIndex = 0
                            currentQuestionIndexInUnit = 0
                            activePassageTab = 0
                        }
                    }) {
                        Text(filter.rawValue)
                            .font(.system(size: 13, weight: selectedFilter == filter ? .bold : .medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(selectedFilter == filter ? Color.purple : Color(.secondarySystemFill))
                            .foregroundColor(selectedFilter == filter ? .white : .primary)
                            .cornerRadius(14)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Unit & Question Switcher Bar
    
    private var unitAndQuestionSwitcherBar: some View {
        VStack(spacing: 8) {
            // Unit Switcher Horizontal Scroll
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(0..<filteredUnits.count, id: \.self) { uIdx in
                        let u = filteredUnits[uIdx]
                        let answeredCount = u.questions.filter { recordManager.isQuestionAnswered(questionId: $0.id, in: .part7) }.count
                        let isFullyAnswered = answeredCount == u.questions.count
                        
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                currentFilteredUnitIndex = uIdx
                                currentQuestionIndexInUnit = 0
                                activePassageTab = 0
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: u.resolvedSetType.icon)
                                    .font(.system(size: 10))
                                Text("題組 \(uIdx + 1)")
                                    .font(.system(size: 12, weight: currentFilteredUnitIndex == uIdx ? .bold : .medium))
                                
                                if isFullyAnswered {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 10))
                                        .foregroundColor(.green)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(currentFilteredUnitIndex == uIdx ? Color.purple : Color(.tertiarySystemFill))
                            .foregroundColor(currentFilteredUnitIndex == uIdx ? .white : .primary)
                            .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            
            // Question Switcher for current unit
            HStack(spacing: 8) {
                ForEach(0..<currentQuestions.count, id: \.self) { qIdx in
                    let q = currentQuestions[qIdx]
                    let isAnsweredInLearn = recordManager.isQuestionAnswered(questionId: q.id, in: .part7)
                    let attempt = recordManager.getAttempt(questionId: q.id, in: .part7)
                    let isCorrect = attempt?.isCorrect ?? false
                    let isSelectedInTest = testAnswers[q.id] != nil
                    
                    Button(action: {
                        withAnimation {
                            currentQuestionIndexInUnit = qIdx
                        }
                    }) {
                        HStack(spacing: 3) {
                            Text("#\(q.displayQuestionNumber)")
                                .font(.system(size: 11, weight: currentQuestionIndexInUnit == qIdx ? .bold : .medium))
                            
                            if selectedMode == .learn {
                                if isAnsweredInLearn {
                                    Image(systemName: isCorrect ? "checkmark" : "xmark")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundColor(isCorrect ? .green : .red)
                                }
                            } else {
                                if isSelectedInTest {
                                    Circle()
                                        .fill(Color.purple)
                                        .frame(width: 5, height: 5)
                                }
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            currentQuestionIndexInUnit == qIdx
                                ? Color.indigo.opacity(0.18)
                                : (selectedMode == .learn && isAnsweredInLearn
                                    ? Color(.secondarySystemFill)
                                    : (selectedMode == .test && isSelectedInTest ? Color.purple.opacity(0.12) : Color(.tertiarySystemFill)))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(currentQuestionIndexInUnit == qIdx ? Color.indigo : Color.clear, lineWidth: 1.5)
                        )
                        .cornerRadius(8)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Passages Multi-Tab Card
    
    private var passagesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with Multi-Passage Selector if > 1 passage
            HStack {
                if currentPassages.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(0..<currentPassages.count, id: \.self) { pIdx in
                            let p = currentPassages[pIdx]
                            Button(action: {
                                withAnimation {
                                    activePassageTab = pIdx
                                }
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: p.type.systemIcon)
                                        .font(.system(size: 11))
                                    Text("篇章 \(pIdx + 1)")
                                        .font(.system(size: 12, weight: activePassageTab == pIdx ? .bold : .medium))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(activePassageTab == pIdx ? Color.indigo : Color(.tertiarySystemFill))
                                .foregroundColor(activePassageTab == pIdx ? .white : .primary)
                                .cornerRadius(8)
                            }
                        }
                    }
                } else if let p = activePassage {
                    HStack(spacing: 6) {
                        Image(systemName: p.type.systemIcon)
                            .foregroundColor(.purple)
                            .font(.system(size: 13))
                        Text(p.type.badge)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.purple)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.12))
                            .cornerRadius(6)
                    }
                }
                
                Spacer()
                
                // Expand / Collapse Toggle
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isPassageCardExpanded.toggle()
                    }
                }) {
                    HStack(spacing: 2) {
                        Text(isPassageCardExpanded ? "收合文章" : "展開文章")
                            .font(.system(size: 11))
                        Image(systemName: isPassageCardExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color(.tertiarySystemFill))
                    .cornerRadius(6)
                }
            }
            
            // Passage Body
            if let passage = activePassage {
                VStack(alignment: .leading, spacing: 8) {
                    // Title
                    Text(passage.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    if isPassageCardExpanded {
                        // English Passage Text
                        Text(passage.body)
                            .font(.system(size: 14, design: .serif))
                            .lineSpacing(5)
                            .foregroundColor(.primary)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(10)
                        
                        // Traditional Chinese Translation
                        if showChineseTranslation, let trans = passage.translationZh {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 4) {
                                    Image(systemName: "character.book.closed.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(.purple)
                                    Text("繁體中文翻譯")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.purple)
                                }
                                Text(trans)
                                    .font(.system(size: 13))
                                    .lineSpacing(4)
                                    .foregroundColor(.secondary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.purple.opacity(0.06))
                            .cornerRadius(10)
                        }
                    } else {
                        // Collapsed Preview
                        Text(passage.body.prefix(120) + "...")
                            .font(.system(size: 12, design: .serif))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Question Card
    
    private func questionCard(question: TOEICReadingQuestion) -> some View {
        let isAnsweredInLearn = recordManager.isQuestionAnswered(questionId: question.id, in: .part7)
        let attempt = recordManager.getAttempt(questionId: question.id, in: .part7)
        let selectedOption = selectedMode == .learn
            ? (selectedOptionIndices[question.id] ?? attempt?.selectedOption)
            : testAnswers[question.id]
        let isAnswered = selectedOption != nil
        
        return VStack(alignment: .leading, spacing: 14) {
            // Question Header
            HStack(alignment: .top) {
                // Question Number & Category
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("Question \(question.displayQuestionNumber)")
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundColor(.purple)
                        
                        // Category Badge
                        HStack(spacing: 3) {
                            Image(systemName: question.category.systemIcon)
                                .font(.system(size: 10))
                            Text(question.category.displayName)
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(.indigo)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.indigo.opacity(0.12))
                        .cornerRadius(6)
                    }
                    
                    // Question Prompt
                    Text(question.prompt)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineSpacing(3)
                }
                
                Spacer()
            }
            
            // Four Options
            VStack(spacing: 8) {
                ForEach(0..<question.options.count, id: \.self) { optIdx in
                    let label = ["(A)", "(B)", "(C)", "(D)"][optIdx]
                    let optText = question.options[optIdx]
                    let isThisSelected = selectedOption == optIdx
                    let isCorrectAnswer = optIdx == question.correctAnswer
                    
                    Button(action: {
                        if selectedMode == .learn {
                            guard !isAnsweredInLearn else { return }
                        }
                        selectOption(optIdx, for: question)
                    }) {
                        HStack(alignment: .top, spacing: 10) {
                            Text(label)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(optionTextColor(isThisSelected: isThisSelected, isCorrect: isCorrectAnswer, isAnswered: isAnswered))
                            
                            Text(optText)
                                .font(.system(size: 14))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .multilineTextAlignment(.leading)
                            
                            if selectedMode == .learn && isAnswered {
                                if isCorrectAnswer {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                } else if isThisSelected {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                }
                            } else if selectedMode == .test && isThisSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.purple)
                            }
                        }
                        .padding(12)
                        .background(optionBackgroundColor(isThisSelected: isThisSelected, isCorrect: isCorrectAnswer, isAnswered: isAnswered))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(optionBorderColor(isThisSelected: isThisSelected, isCorrect: isCorrectAnswer, isAnswered: isAnswered), lineWidth: 1.5)
                        )
                        .cornerRadius(10)
                    }
                    .disabled(selectedMode == .learn && isAnsweredInLearn)
                }
            }
            
            // Explanation Panel & Mascot (When Answered in Learn Mode)
            if selectedMode == .learn && isAnswered {
                let isCorrect = selectedOption == question.correctAnswer
                VStack(spacing: 12) {
                    PurpleParrotCompanionView(
                        context: isCorrect ? .correctAnswer : .incorrectAnswer
                    )
                    
                    explanationPanel(question: question)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Explanation Panel
    
    private func explanationPanel(question: TOEICReadingQuestion) -> some View {
        let attempt = recordManager.getAttempt(questionId: question.id, in: .part7)
        let isCorrect = attempt?.isCorrect ?? false
        
        return VStack(alignment: .leading, spacing: 12) {
            Divider()
            
            // Answer Status Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(isCorrect ? .green : .red)
                    Text(isCorrect ? "答對了！" : "答錯了！")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isCorrect ? .green : .red)
                }
                
                Spacer()
                
                Text("正確答案：\(["(A)", "(B)", "(C)", "(D)"][question.correctAnswer])")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.purple)
            }
            
            // Prompt Translation
            VStack(alignment: .leading, spacing: 4) {
                Text("【題目翻譯】")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                Text(question.promptTranslation)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
            }
            
            // Core Strategy Explanation
            VStack(alignment: .leading, spacing: 4) {
                Text("【解題關鍵與策略】")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                Text(question.explanation)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    .lineSpacing(3)
            }
            
            // Option Breakdown
            if !question.optionExplanations.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("【各選項逐項剖析】")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                    
                    ForEach(0..<question.optionExplanations.count, id: \.self) { expIdx in
                        Text(question.optionExplanations[expIdx])
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .lineSpacing(2)
                    }
                }
            }
        }
        .padding(.top, 4)
    }
    
    // MARK: - Bottom Action Bar
    
    private var bottomActionBar: some View {
        HStack {
            // Previous Button
            Button(action: {
                previousQuestion()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("上一題")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(canGoPrevious ? .purple : .secondary.opacity(0.5))
            }
            .disabled(!canGoPrevious)
            
            Spacer()
            
            if selectedMode == .learn {
                // Unit Progress & Completion Trigger
                let answeredCount = currentQuestions.filter { recordManager.isQuestionAnswered(questionId: $0.id, in: .part7) }.count
                Button(action: {
                    showUnitCompletionSheet = true
                }) {
                    Text("題組進度 \(answeredCount)/\(currentQuestions.count)")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(answeredCount == currentQuestions.count ? Color.green.opacity(0.15) : Color(.tertiarySystemFill))
                        .foregroundColor(answeredCount == currentQuestions.count ? .green : .primary)
                        .cornerRadius(8)
                }
            } else {
                // Test Mode: Submit button on last question, or status
                if currentQuestionIndexInUnit == currentQuestions.count - 1 {
                    Button(action: {
                        submitTest()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                            Text("交卷結算")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                } else {
                    let answeredTestCount = currentQuestions.filter { testAnswers[$0.id] != nil }.count
                    Text("已作答 \(answeredTestCount)/\(currentQuestions.count)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Next Button
            Button(action: {
                nextQuestion()
            }) {
                HStack(spacing: 4) {
                    Text("下一題")
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(canGoNext ? .purple : .secondary.opacity(0.5))
            }
            .disabled(!canGoNext)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    // MARK: - Unit Summary Sheet (Learn Mode)
    
    private var unitSummarySheet: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    let answered = currentQuestions.filter { recordManager.isQuestionAnswered(questionId: $0.id, in: .part7) }
                    let correctCount = currentQuestions.filter {
                        recordManager.getAttempt(questionId: $0.id, in: .part7)?.isCorrect ?? false
                    }.count
                    let total = currentQuestions.count
                    let percent = total > 0 ? (Double(correctCount) / Double(total)) * 100.0 : 0.0
                    
                    // Mascot Header
                    PurpleParrotCompanionView(
                        context: .unitCompleted,
                        customTitle: percent >= 75 ? "太棒了！Part 7 題組完成！" : "題組練習完成！",
                        customMessage: "長篇閱讀考驗多篇交叉比對與精確定位，每一次練習都在累積實力！"
                    )
                    .padding(.top, 10)
                    
                    VStack(spacing: 8) {
                        Text("本題組成績：\(correctCount) / \(total) 題 (\(Int(percent.rounded()))%)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.primary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 20)
                    
                    // Gentle PRO Recommendation Card
                    GentleProRecommendationCard(
                        unit: .toeicPart7,
                        onExplorePro: {
                            showUnitCompletionSheet = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                showPaywall = true
                            }
                        }
                    )
                    .padding(.horizontal, 20)
                    
                    // Question Review List
                    VStack(spacing: 8) {
                        ForEach(0..<currentQuestions.count, id: \.self) { idx in
                            let q = currentQuestions[idx]
                            let isCorrect = recordManager.getAttempt(questionId: q.id, in: .part7)?.isCorrect ?? false
                            
                            HStack {
                                Text("Question \(q.displayQuestionNumber)")
                                    .font(.system(size: 13, weight: .semibold))
                                Spacer()
                                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(isCorrect ? .green : .red)
                            }
                            .padding(10)
                            .background(Color(.secondarySystemGroupedBackground))
                            .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    // Action Buttons
                    VStack(spacing: 10) {
                        Button(action: {
                            restartCurrentUnit()
                            showUnitCompletionSheet = false
                        }) {
                            Text("重新練習本題組")
                                .font(.system(size: 15, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color(.secondarySystemFill))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }
                        
                        if currentFilteredUnitIndex < filteredUnits.count - 1 {
                            Button(action: {
                                showUnitCompletionSheet = false
                                currentFilteredUnitIndex += 1
                                currentQuestionIndexInUnit = 0
                                activePassageTab = 0
                            }) {
                                Text("前往下一題組")
                                    .font(.system(size: 15, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.purple)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("題組完成結算")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        showUnitCompletionSheet = false
                    }
                }
            }
        }
    }
    
    // MARK: - Test Result Summary Sheet (Test Mode)
    
    private var testResultSummarySheet: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    let total = currentQuestions.count
                    let correctCount = currentQuestions.filter { q in
                        let userChoice = testAnswers[q.id]
                        return userChoice == q.correctAnswer
                    }.count
                    let percent = total > 0 ? (Double(correctCount) / Double(total)) * 100.0 : 0.0
                    
                    // Mascot Header
                    PurpleParrotCompanionView(
                        context: .unitCompleted,
                        customTitle: "Part 7 模擬測驗完成！",
                        customMessage: "完整作答不中斷，能在實戰中保持最佳心態與答題節奏！"
                    )
                    .padding(.top, 10)
                    
                    // Score Card
                    VStack(spacing: 8) {
                        Text("\(correctCount) / \(total)")
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(correctCount == total ? .green : (correctCount >= 2 ? .indigo : .orange))
                        
                        Text("得分率 \(Int(percent.rounded()))%")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .padding(.horizontal, 20)
                    
                    // Gentle PRO Recommendation Card
                    GentleProRecommendationCard(
                        unit: .toeicPart7,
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
                            
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Question \(q.displayQuestionNumber)")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.purple)
                                    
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
                                
                                Text(q.prompt)
                                    .font(.system(size: 13, weight: .medium))
                                    .lineLimit(isExpanded ? nil : 1)
                                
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
                                    explanationPanel(question: q)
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
                        if currentFilteredUnitIndex < filteredUnits.count - 1 {
                            Button(action: {
                                showTestResultSheet = false
                                testAnswers.removeAll()
                                expandedReviewQuestionIds.removeAll()
                                currentFilteredUnitIndex += 1
                                currentQuestionIndexInUnit = 0
                                activePassageTab = 0
                            }) {
                                HStack {
                                    Text("前往下一題組測驗")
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
                            Text("重新進行本題組測驗")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.purple)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.purple.opacity(0.1))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("測驗結果與解析")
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
    
    // MARK: - Navigation Logic
    
    private var canGoPrevious: Bool {
        currentQuestionIndexInUnit > 0 || currentFilteredUnitIndex > 0
    }
    
    private var canGoNext: Bool {
        currentQuestionIndexInUnit < currentQuestions.count - 1 || currentFilteredUnitIndex < filteredUnits.count - 1
    }
    
    private func previousQuestion() {
        if currentQuestionIndexInUnit > 0 {
            currentQuestionIndexInUnit -= 1
        } else if currentFilteredUnitIndex > 0 {
            currentFilteredUnitIndex -= 1
            currentQuestionIndexInUnit = max(currentQuestions.count - 1, 0)
            activePassageTab = 0
        }
    }
    
    private func nextQuestion() {
        if currentQuestionIndexInUnit < currentQuestions.count - 1 {
            currentQuestionIndexInUnit += 1
        } else if currentFilteredUnitIndex < filteredUnits.count - 1 {
            currentFilteredUnitIndex += 1
            currentQuestionIndexInUnit = 0
            activePassageTab = 0
        }
    }
    
    private func selectOption(_ optIdx: Int, for question: TOEICReadingQuestion) {
        if selectedMode == .learn {
            if !usageManager.canAnswer(questionId: question.id) {
                isQuotaExhaustedTrigger = true
                showCompletionChoiceSheet = true
                return
            }
            usageManager.consumeQuota(for: question.id)
            
            selectedOptionIndices[question.id] = optIdx
            let isCorrect = question.isCorrect(selectedOptionIndex: optIdx)
            
            recordManager.recordAttempt(
                questionId: question.id,
                selectedOption: optIdx,
                isCorrect: isCorrect,
                for: .part7
            )
            
            let completed = recordManager.completedCount(for: .part7)
            let isChristmas = ChristmasThemeManager.shared.isChristmasThemeActive
            usageManager.evaluateAndRecordDiagnostic(completedCount: completed, isChristmasActive: isChristmas)
            
            if usageManager.shouldTriggerSharePromptAfterFirstQuestion(completedCount: completed) {
                usageManager.markFirstQuestionSharePromptSeen()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    #if DEBUG
                    print("🎄 [ChristmasPromptDiagnostic] 1.2s delay elapsed (Part 7) -> Setting showShareUnlockSheet = true")
                    #endif
                    showShareUnlockSheet = true
                }
            }
            
            // Check if all questions in unit are now answered
            let totalAnswered = currentQuestions.filter {
                recordManager.isQuestionAnswered(questionId: $0.id, in: .part7)
            }.count
            
            if totalAnswered == currentQuestions.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    showUnitCompletionSheet = true
                }
            }
        } else {
            // Test Mode: record in-memory
            testAnswers[question.id] = optIdx
        }
    }
    
    private func submitTest() {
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
                let isCorrect = q.isCorrect(selectedOptionIndex: userChoice)
                answered += 1
                if isCorrect { correct += 1 }
                recordManager.recordAttempt(
                    questionId: q.id,
                    selectedOption: userChoice,
                    isCorrect: isCorrect,
                    for: .part7
                )
            }
        }
        if answered > 0 {
            let unit = currentFilteredUnitIndex < filteredUnits.count ? filteredUnits[currentFilteredUnitIndex] : nil
            recordManager.recordCompletedSession(
                part: .part7,
                unitId: unit?.id,
                unitTitle: unit?.displayTitle ?? "Part 7 閱讀理解測驗",
                mode: "test",
                totalCount: answered,
                correctCount: correct
            )
        }
        showTestResultSheet = true
    }
    
    private func restartCurrentUnit() {
        for q in currentQuestions {
            selectedOptionIndices.removeValue(forKey: q.id)
        }
        currentQuestionIndexInUnit = 0
        activePassageTab = 0
    }
    
    private func restoreSavedState() {
        for q in currentQuestions {
            if let att = recordManager.getAttempt(questionId: q.id, in: .part7) {
                selectedOptionIndices[q.id] = att.selectedOption
            }
        }
    }
    
    // MARK: - Color Helpers
    
    private func optionBackgroundColor(isThisSelected: Bool, isCorrect: Bool, isAnswered: Bool) -> Color {
        if selectedMode == .learn {
            guard isAnswered else {
                return isThisSelected ? Color.purple.opacity(0.1) : Color(.secondarySystemBackground)
            }
            if isCorrect {
                return Color.green.opacity(0.12)
            }
            if isThisSelected {
                return Color.red.opacity(0.12)
            }
            return Color(.secondarySystemBackground)
        } else {
            // Test Mode: neutral selection
            if isThisSelected {
                return Color.purple.opacity(0.15)
            }
            return Color(.secondarySystemBackground)
        }
    }
    
    private func optionBorderColor(isThisSelected: Bool, isCorrect: Bool, isAnswered: Bool) -> Color {
        if selectedMode == .learn {
            guard isAnswered else {
                return isThisSelected ? Color.purple : Color.clear
            }
            if isCorrect {
                return Color.green
            }
            if isThisSelected {
                return Color.red
            }
            return Color.clear
        } else {
            if isThisSelected {
                return Color.purple
            }
            return Color.clear
        }
    }
    
    private func optionTextColor(isThisSelected: Bool, isCorrect: Bool, isAnswered: Bool) -> Color {
        if selectedMode == .learn {
            guard isAnswered else {
                return isThisSelected ? .purple : .secondary
            }
            if isCorrect {
                return .green
            }
            if isThisSelected {
                return .red
            }
            return .secondary
        } else {
            return isThisSelected ? .purple : .secondary
        }
    }
}
