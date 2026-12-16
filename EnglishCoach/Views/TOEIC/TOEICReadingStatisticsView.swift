import SwiftUI

// MARK: - TOEIC Reading Statistics & Weakness Analytics View (M8-C)

public struct TOEICReadingStatisticsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var recordManager: TOEICReadingRecordManager
    private let bank: TOEICReadingBank
    private let onOpenWrongReview: (() -> Void)?
    
    @State private var showWrongReviewSheet: Bool = false
    
    public init(
        recordManager: TOEICReadingRecordManager = .shared,
        bank: TOEICReadingBank = .shared,
        onOpenWrongReview: (() -> Void)? = nil
    ) {
        self.recordManager = recordManager
        self.bank = bank
        self.onOpenWrongReview = onOpenWrongReview
    }
    
    private var summary: TOEICReadingStatisticsSummary {
        recordManager.computeStatisticsSummary(bank: bank)
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    if !summary.hasAnyData {
                        emptyStateCard
                    } else {
                        overallHeroCard
                        perPartBreakdownCard
                        part7SetTypeCard
                        weakCategoriesCard
                        recentSessionsCard
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("閱讀學習統計")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        dismiss()
                    }
                    .accessibilityIdentifier("reading_stats_close_button")
                }
            }
            .sheet(isPresented: $showWrongReviewSheet) {
                TOEICReadingWrongReviewView(recordManager: recordManager, bank: bank)
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 52))
                .foregroundColor(.purple)
            Text("尚無閱讀學習紀錄")
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(.primary)
            Text("開始練習 Part 5、Part 6 或 Part 7 後，系統會即時彙整各單元正確率、常錯考點排行與歷史場次。")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            
            Button(action: { dismiss() }) {
                Text("返回開始練習")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.purple)
                    .cornerRadius(12)
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
    
    // MARK: - Overall Summary Hero
    
    private var overallHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("閱讀總覽表現")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                    Text("\(summary.overallAccuracyPercentage)%")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("總答題 \(summary.totalAnsweredCount) / \(summary.totalAvailableQuestions) 題・答對 \(summary.totalCorrectCount) 題")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.9))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text("待複習錯題")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                    Text("\(summary.pendingWrongCount) 題")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            
            if summary.pendingWrongCount > 0 {
                Button(action: {
                    if let callback = onOpenWrongReview {
                        dismiss()
                        callback()
                    } else {
                        showWrongReviewSheet = true
                    }
                }) {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("立即複習 \(summary.pendingWrongCount) 題待加強錯題")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.purple)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(10)
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(colors: [.purple, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(18)
    }
    
    // MARK: - Part 5 / 6 / 7 Accuracy Breakdown
    
    private var perPartBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("各 Part 正確率與進度")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
            
            partStatRow(summary.part5Summary)
            Divider()
            partStatRow(summary.part6Summary)
            Divider()
            partStatRow(summary.part7Summary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
    
    private func partStatRow(_ stat: TOEICReadingPartSummary) -> some View {
        let ratio = stat.totalQuestionCount > 0 ? min(1.0, Double(stat.answeredCount) / Double(stat.totalQuestionCount)) : 0.0
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(stat.part.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                Spacer()
                Text(stat.answeredCount > 0 ? "正確率 \(stat.accuracyPercentage)%" : "尚未作答")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(stat.accuracyPercentage >= 75 ? .green : (stat.answeredCount > 0 ? .orange : .secondary))
            }
            
            HStack {
                Text("已答 \(stat.answeredCount) / \(stat.totalQuestionCount) 題")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                if stat.totalUnitsCount > 0 {
                    Text("・完成 \(stat.completedUnitsCount) / \(stat.totalUnitsCount) 組")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            
            ProgressView(value: ratio)
                .tint(.purple)
        }
    }
    
    // MARK: - Part 7 Single / Double / Triple Breakdown
    
    private var part7SetTypeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Part 7 單篇／雙篇／三篇正確率")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
            
            HStack(spacing: 10) {
                ForEach(summary.part7Breakdown) { item in
                    VStack(spacing: 6) {
                        Text(item.setType.badge)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.purple)
                        Text(item.answeredCount > 0 ? "\(item.accuracyPercentage)%" : "--")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.primary)
                        Text("\(item.answeredCount)/\(item.totalQuestionCount) 題")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .cornerRadius(12)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
    
    // MARK: - Weak Categories Ranking
    
    private var weakCategoriesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("常錯考點排行")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
            
            if summary.weakCategories.isEmpty {
                Text("目前沒有常錯考點紀錄，表現非常穩定！")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            } else {
                ForEach(Array(summary.weakCategories.enumerated()), id: \.element.id) { idx, stat in
                    HStack(spacing: 10) {
                        Text("#\(idx + 1)")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 28, height: 28)
                            .background(idx == 0 ? Color.red : (idx == 1 ? Color.orange : Color.purple))
                            .cornerRadius(8)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(stat.category.displayName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.primary)
                            Text("累計作答 \(stat.totalAttempts) 次・正確率 \(stat.accuracyPercentage)%")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("錯 \(stat.wrongCount) 次")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.red)
                    }
                    if idx < summary.weakCategories.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
    
    // MARK: - Recent Completed Sessions
    
    private var recentSessionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近練習場次")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
            
            if summary.recentSessions.isEmpty {
                Text("完成任一場測驗或錯題複習後，將在此紀錄歷史場次。")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            } else {
                ForEach(Array(summary.recentSessions.enumerated()), id: \.element.id) { idx, session in
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(modeLabel(session.mode))
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.purple)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.purple.opacity(0.12))
                                    .cornerRadius(4)
                                Text(session.unitTitle)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                            }
                            Text(formattedDate(session.timestamp))
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(session.accuracyPercentage)%")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(session.accuracyPercentage >= 75 ? .green : .orange)
                            Text("\(session.correctCount)/\(session.totalCount) 題")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                    if idx < summary.recentSessions.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
    
    private func modeLabel(_ mode: String) -> String {
        switch mode {
        case "test": return "測驗"
        case "wrong_review": return "錯題複習"
        default: return "練習"
        }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MM/dd HH:mm"
        return fmt.string(from: date)
    }
}
