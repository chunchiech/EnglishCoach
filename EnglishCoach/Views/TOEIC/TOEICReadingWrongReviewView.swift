import SwiftUI

// MARK: - TOEIC Reading Wrong Answer Review View (M8-B: 跨 Part 閱讀錯題複習)

public struct TOEICReadingWrongReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var recordManager: TOEICReadingRecordManager
    private let bank: TOEICReadingBank
    
    @State private var selectedPartFilter: TOEICReadingPart? = nil
    @State private var reviewQueue: [TOEICReadingQuestion] = []
    @State private var currentIndex: Int = 0
    @State private var selectedOptionByQuestionID: [String: Int] = [:]
    @State private var submittedQuestionIDs: Set<String> = []
    @State private var activePassageIndex: Int = 0
    @State private var showPassageTranslation: Bool = false
    @State private var isReviewCompleted: Bool = false
    @State private var sessionCorrectCount: Int = 0
    @State private var sessionAnsweredCount: Int = 0
    
    public init(
        recordManager: TOEICReadingRecordManager = .shared,
        bank: TOEICReadingBank = .shared,
        initialPartFilter: TOEICReadingPart? = nil
    ) {
        self.recordManager = recordManager
        self.bank = bank
        self._selectedPartFilter = State(initialValue: initialPartFilter)
    }
    
    private var currentQuestion: TOEICReadingQuestion? {
        guard currentIndex >= 0 && currentIndex < reviewQueue.count else { return nil }
        return reviewQueue[currentIndex]
    }
    
    private var currentPassages: [ReadingPassageItem] {
        guard let q = currentQuestion else { return [] }
        return bank.getPassages(forQuestionId: q.id)
    }
    
    public var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                partFilterBar
                
                if reviewQueue.isEmpty {
                    emptyStateView
                } else if isReviewCompleted {
                    completedStateView
                } else if let question = currentQuestion {
                    reviewQuestionScrollView(question: question)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("閱讀錯題複習")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        dismiss()
                    }
                    .accessibilityIdentifier("wrong_review_close_button")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    let pending = recordManager.pendingWrongCount(for: selectedPartFilter, bank: bank)
                    Text("待複習 \(pending) 題")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.purple.opacity(0.12))
                        .cornerRadius(8)
                }
            }
            .onAppear {
                loadQueue(for: selectedPartFilter)
            }
        }
    }
    
    // MARK: - Filter Bar
    
    private var partFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "全部 (\(recordManager.pendingWrongCount(for: nil, bank: bank)))", part: nil)
                filterChip(title: "Part 5 (\(recordManager.pendingWrongCount(for: .part5, bank: bank)))", part: .part5)
                filterChip(title: "Part 6 (\(recordManager.pendingWrongCount(for: .part6, bank: bank)))", part: .part6)
                filterChip(title: "Part 7 (\(recordManager.pendingWrongCount(for: .part7, bank: bank)))", part: .part7)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color(.secondarySystemGroupedBackground))
    }
    
    private func filterChip(title: String, part: TOEICReadingPart?) -> some View {
        let isSelected = selectedPartFilter == part
        return Button(action: {
            selectedPartFilter = part
            loadQueue(for: part)
        }) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isSelected ? Color.purple : Color(.tertiarySystemFill))
                .cornerRadius(16)
        }
    }
    
    // MARK: - Active Question View
    
    private func reviewQuestionScrollView(question: TOEICReadingQuestion) -> some View {
        let isSubmitted = submittedQuestionIDs.contains(question.id)
        let selectedIndex = selectedOptionByQuestionID[question.id]
        let passages = currentPassages
        
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Progress Header
                HStack {
                    HStack(spacing: 6) {
                        Text(question.part.shortTitle)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.purple)
                            .cornerRadius(6)
                        
                        Text(question.category.displayName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.purple)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.purple.opacity(0.12))
                            .cornerRadius(6)
                    }
                    
                    Spacer()
                    
                    Text("第 \(currentIndex + 1) / \(reviewQueue.count) 題")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                }
                
                // Full Passage Context (Part 6 / Part 7 Single, Double, Triple)
                if !passages.isEmpty {
                    passageContextCard(passages: passages)
                }
                
                // Question Prompt Card
                VStack(alignment: .leading, spacing: 10) {
                    if let qNum = question.questionNumber {
                        Text("Question #\(qNum)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.purple)
                    }
                    Text(question.prompt)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    if isSubmitted {
                        Divider()
                        Text("中文題意：\(question.promptTranslation)")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                
                // 4 Options
                VStack(spacing: 10) {
                    ForEach(0..<question.options.count, id: \.self) { idx in
                        optionRow(
                            question: question,
                            index: idx,
                            isSelected: selectedIndex == idx,
                            isSubmitted: isSubmitted
                        )
                    }
                }
                
                // Submit or Feedback + Explanation
                if !isSubmitted {
                    Button(action: { submitCurrentAnswer(question: question) }) {
                        Text("確認送出答案")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(selectedIndex != nil ? Color.purple : Color.gray.opacity(0.4))
                            .cornerRadius(14)
                    }
                    .disabled(selectedIndex == nil)
                } else {
                    let isCorrect = selectedIndex == question.correctAnswer
                    
                    HStack(spacing: 10) {
                        Image(systemName: isCorrect ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundColor(isCorrect ? .green : .orange)
                            .font(.system(size: 20))
                        Text(isCorrect ? "答對了！已自動移出待複習清單" : "尚未答對，此題將保留於錯題佇列供再次複習")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(isCorrect ? .green : .orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background((isCorrect ? Color.green : Color.orange).opacity(0.12))
                    .cornerRadius(12)
                    
                    // Detailed Explanation
                    VStack(alignment: .leading, spacing: 10) {
                        Text("詳細解析")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.purple)
                        Text(question.explanation)
                            .font(.system(size: 14))
                            .foregroundColor(.primary)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        if !question.optionExplanations.isEmpty {
                            Divider()
                            Text("各選項解析")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.primary)
                            ForEach(0..<question.optionExplanations.count, id: \.self) { oIdx in
                                Text(question.optionExplanations[oIdx])
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )
                    
                    // Next / Finish Button
                    Button(action: advanceOrFinish) {
                        Text(currentIndex < reviewQueue.count - 1 ? "下一題錯題" : "完成本輪錯題複習")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                            .cornerRadius(14)
                    }
                }
            }
            .padding(16)
        }
    }
    
    private func passageContextCard(passages: [ReadingPassageItem]) -> some View {
        let safeIndex = min(max(0, activePassageIndex), max(0, passages.count - 1))
        let passage = passages[safeIndex]
        
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(passages.count > 1 ? "原文脈絡（共 \(passages.count) 篇）" : "原文脈絡", systemImage: "doc.text.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.purple)
                Spacer()
                Button(action: { showPassageTranslation.toggle() }) {
                    Text(showPassageTranslation ? "隱藏翻譯" : "全文翻譯")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.purple.opacity(0.12))
                        .cornerRadius(8)
                }
            }
            
            if passages.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(0..<passages.count, id: \.self) { idx in
                            let isTabSelected = idx == safeIndex
                            Button(action: { activePassageIndex = idx }) {
                                Text("文章 \(idx + 1)・\(passages[idx].type.badge)")
                                    .font(.system(size: 12, weight: isTabSelected ? .bold : .medium))
                                    .foregroundColor(isTabSelected ? .white : .primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(isTabSelected ? Color.purple : Color(.tertiarySystemFill))
                                    .cornerRadius(10)
                            }
                        }
                    }
                }
            }
            
            Text(passage.title)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            
            Text(passage.body)
                .font(.system(size: 14))
                .foregroundColor(.primary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            
            if showPassageTranslation, let zh = passage.translationZh, !zh.isEmpty {
                Divider()
                Text("繁體中文翻譯")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.purple)
                Text(zh)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
    
    private func optionRow(
        question: TOEICReadingQuestion,
        index: Int,
        isSelected: Bool,
        isSubmitted: Bool
    ) -> some View {
        let letters = ["A", "B", "C", "D"]
        let letter = index < letters.count ? letters[index] : ""
        let isCorrectOpt = index == question.correctAnswer
        
        let borderColor: Color = {
            if isSubmitted {
                if isCorrectOpt { return .green }
                if isSelected { return .red }
                return Color(.separator).opacity(0.4)
            }
            return isSelected ? .purple : Color(.separator).opacity(0.4)
        }()
        
        let bgColor: Color = {
            if isSubmitted {
                if isCorrectOpt { return Color.green.opacity(0.12) }
                if isSelected { return Color.red.opacity(0.12) }
                return Color(.secondarySystemGroupedBackground)
            }
            return isSelected ? Color.purple.opacity(0.12) : Color(.secondarySystemGroupedBackground)
        }()
        
        return Button(action: {
            guard !isSubmitted else { return }
            selectedOptionByQuestionID[question.id] = index
        }) {
            HStack(alignment: .top, spacing: 10) {
                Text("(\(letter))")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(isSubmitted && isCorrectOpt ? .green : (isSelected ? .purple : .secondary))
                Text(question.options[index])
                    .font(.system(size: 15))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if isSubmitted && isCorrectOpt {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                } else if isSubmitted && isSelected && !isCorrectOpt {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.red)
                }
            }
            .padding(14)
            .background(bgColor)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: isSelected || (isSubmitted && isCorrectOpt) ? 1.8 : 1)
            )
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Empty & Completion States
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 56))
                .foregroundColor(.purple)
            Text("太棒了！目前沒有待複習錯題")
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(.primary)
            Text("凡於 Part 5、Part 6 或 Part 7 答錯的題目皆會自動收錄至此，答對後即自動移出。")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button(action: { dismiss() }) {
                Text("返回閱讀測驗主頁")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.purple)
                    .cornerRadius(12)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    private var completedStateView: some View {
        let pct = sessionAnsweredCount > 0 ? Int((Double(sessionCorrectCount) / Double(sessionAnsweredCount)) * 100.0) : 0
        return VStack(spacing: 16) {
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 54))
                .foregroundColor(.purple)
            Text("本輪錯題複習完成！")
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(.primary)
            Text("本次複習答對 \(sessionCorrectCount) / \(sessionAnsweredCount) 題（\(pct)%）")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.purple)
            
            let remaining = recordManager.pendingWrongCount(for: selectedPartFilter, bank: bank)
            Text(remaining == 0 ? "目前所有錯題已全數掌握！" : "尚有 \(remaining) 題待再次鞏固，隨時可重新挑戰。")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            
            HStack(spacing: 12) {
                if remaining > 0 {
                    Button(action: { loadQueue(for: selectedPartFilter) }) {
                        Text("再複習剩餘 \(remaining) 題")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Color.purple)
                            .cornerRadius(12)
                    }
                }
                Button(action: { dismiss() }) {
                    Text("返回主頁")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(Color.purple.opacity(0.12))
                        .cornerRadius(12)
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Actions
    
    private func loadQueue(for filter: TOEICReadingPart?) {
        reviewQueue = recordManager.getWrongQuestions(for: filter, bank: bank)
        currentIndex = 0
        activePassageIndex = 0
        showPassageTranslation = false
        selectedOptionByQuestionID = [:]
        submittedQuestionIDs = []
        isReviewCompleted = false
        sessionCorrectCount = 0
        sessionAnsweredCount = 0
    }
    
    private func submitCurrentAnswer(question: TOEICReadingQuestion) {
        guard let selected = selectedOptionByQuestionID[question.id] else { return }
        guard !submittedQuestionIDs.contains(question.id) else { return }
        
        let isCorrect = question.isCorrect(selectedOptionIndex: selected)
        recordManager.recordAttempt(
            questionId: question.id,
            selectedOption: selected,
            isCorrect: isCorrect,
            for: question.part,
            category: question.category
        )
        submittedQuestionIDs.insert(question.id)
        sessionAnsweredCount += 1
        if isCorrect {
            sessionCorrectCount += 1
        }
    }
    
    private func advanceOrFinish() {
        if currentIndex < reviewQueue.count - 1 {
            currentIndex += 1
            activePassageIndex = 0
            showPassageTranslation = false
        } else {
            if sessionAnsweredCount > 0 {
                let sessionPart = selectedPartFilter ?? reviewQueue.first?.part ?? .part5
                let title = selectedPartFilter.map { "錯題複習・\($0.shortTitle)" } ?? "跨 Part 錯題複習"
                recordManager.recordCompletedSession(
                    part: sessionPart,
                    unitId: nil,
                    unitTitle: title,
                    mode: "wrong_review",
                    totalCount: sessionAnsweredCount,
                    correctCount: sessionCorrectCount
                )
            }
            isReviewCompleted = true
        }
    }
}
