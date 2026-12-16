import SwiftUI

// MARK: - TOEIC Reading Home View (英文閱讀測驗主頁)

public struct TOEICReadingHomeView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recordManager = TOEICReadingRecordManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    
    @State private var activePart: TOEICReadingPart? = nil
    @State private var showPaywall: Bool = false
    @State private var showComingSoonAlert: Bool = false
    @State private var comingSoonMessage: String = ""
    @State private var showTutorialSheet: Bool = false
    @State private var showShareUnlockSheet: Bool = false
    @State private var showWrongReviewSheet: Bool = false
    @State private var showStatisticsSheet: Bool = false
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header Banner
                    headerBanner
                    
                    // Phase 15: Centralized 2026 年 12 月版本 & Continuous Update Badge
                    TOEICVersionHeaderBadgeView()
                        .padding(.horizontal, 20)
                    
                    // Phase 15.2: Christmas Gift Campaign Hero Visual Card
                    if christmasTheme.isChristmasThemeActive {
                        ChristmasGiftHeroCardView(
                            onTapCTA: { showShareUnlockSheet = true },
                            onStartPractice: {
                                if let firstAvailable = TOEICReadingPart.allCases.first(where: { $0.isAvailable }) {
                                    activePart = firstAvailable
                                }
                            }
                        )
                        .padding(.horizontal, 20)
                    } else {
                        // Free Reading Status Banner (Phase 8: 100% Free)
                        freeReadingBanner
                    }
                    
                    // Overall Reading Progress Card
                    readingProgressOverviewCard
                    
                    // M8-B & M8-C Quick Actions: Wrong Answer Review & Reading Statistics
                    readingToolsActionRow
                    
                    // Parts Section: Part 5, Part 6, Part 7
                    VStack(spacing: 16) {
                        ForEach(TOEICReadingPart.allCases) { part in
                            partCard(part: part)
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    // Continuous Update Explanation Card (Phase 15.2)
                    continuousUpdateExplanationCard
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("英文閱讀測驗")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    HStack(spacing: 12) {
                        Button("關閉") {
                            dismiss()
                        }
                        Button(action: { showTutorialSheet = true }) {
                            HStack(spacing: 3) {
                                Image(systemName: "questionmark.circle")
                                Text("導讀")
                            }
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.purple)
                        }
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 8) {
                        #if DEBUG
                        Button(action: {
                            christmasTheme.toggleChristmasTheme()
                        }) {
                            Text(christmasTheme.isChristmasThemeActive ? "🎄" : "⚪️")
                                .font(.system(size: 15))
                        }
                        .accessibilityLabel("切換聖誕主題 (DEBUG)")
                        #endif
                        
                        if !premiumManager.isPremium {
                            Button(action: { showPaywall = true }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 12))
                                    Text("PRO")
                                        .font(.system(size: 13, weight: .bold))
                                }
                                .foregroundColor(.purple)
                            }
                        }
                    }
                }
            }
            .fullScreenCover(item: $activePart) { part in
                switch part {
                case .part5:
                    TOEICReadingLearningView(part: part)
                case .part6:
                    TOEICReadingPart6View()
                case .part7:
                    TOEICReadingPart7View()
                }
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .reading)
            }
            .sheet(isPresented: $showTutorialSheet) {
                TOEICReadingTutorialView()
            }
            .sheet(isPresented: $showShareUnlockSheet) {
                TOEICReadingShareUnlockView()
            }
            .sheet(isPresented: $showWrongReviewSheet) {
                TOEICReadingWrongReviewView()
            }
            .sheet(isPresented: $showStatisticsSheet) {
                TOEICReadingStatisticsView(onOpenWrongReview: {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showWrongReviewSheet = true
                    }
                })
            }
            .onAppear {
                if !UserDefaults.standard.bool(forKey: TOEICReadingTutorialView.tutorialCompletedKey) {
                    showTutorialSheet = true
                }
            }
            .alert("功能即將推出", isPresented: $showComingSoonAlert) {
                Button("了解", role: .cancel) {}
            } message: {
                Text(comingSoonMessage)
            }
        }
    }
    
    // MARK: - Free Reading Status Banner (Phase 9: Share to Unlock)
    
    private var freeReadingBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: usageManager.isReadingUnlockedPermanently ? "sparkles" : "gift.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.purple)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("TOEIC 閱讀全題庫")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                    Text(usageManager.isReadingUnlockedPermanently ? "永久解鎖" : (christmasTheme.isChristmasThemeActive ? "🎄 聖誕限定" : "分享即解鎖"))
                        .font(.system(size: 11, weight: .heavy))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(usageManager.isReadingUnlockedPermanently ? Color.green.opacity(0.15) : (christmasTheme.isChristmasThemeActive ? Color.red.opacity(0.15) : Color.purple.opacity(0.15)))
                        .foregroundColor(usageManager.isReadingUnlockedPermanently ? .green : (christmasTheme.isChristmasThemeActive ? Color(red: 0.86, green: 0.16, blue: 0.20) : .purple))
                        .cornerRadius(4)
                }
                if usageManager.isReadingUnlockedPermanently {
                    Text("Part 5、Part 6、Part 7 永久不設限，隨時自由暢讀練題")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                } else if christmasTheme.isChristmasThemeActive {
                    Text("聖誕禮物・分享給 1 位好友即可永久解鎖 100 題閱讀")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                } else {
                    Text("免費試做 1 題・完成分享操作後本機永久解鎖全部 100 題")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if !usageManager.isReadingUnlockedPermanently {
                Button(action: {
                    showShareUnlockSheet = true
                }) {
                    Text(christmasTheme.isChristmasThemeActive ? "領取聖誕禮物" : "分享解鎖")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(christmasTheme.isChristmasThemeActive ? Color(red: 0.86, green: 0.16, blue: 0.20) : Color.purple)
                        .cornerRadius(8)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        )
        .padding(.horizontal, 20)
    }
    
    // MARK: - Continuous Update Explanation Card (Phase 15.2)
    
    private var continuousUpdateExplanationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                    .foregroundColor(.purple)
                    .font(.system(size: 14, weight: .bold))
                Text("TOEIC 持續更新保證")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Spacer()
                Text("2026 年 12 月版")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            
            Text(TOEICContentVersionManager.expansionSummaryDetailed)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineSpacing(2)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 12))
                    Text(TOEICContentVersionManager.proContinuousPromiseDetailed)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                Text("※ 聖誕分享禮遇為永久解鎖 100 題擬真閱讀題庫；符合 PRO 權益之未來新增內容屬 PRO 會員權益。")
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary.opacity(0.8))
                    .lineSpacing(2)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        )
        .padding(.horizontal, 20)
    }
    
    // MARK: - Header Banner
    
    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("TOEIC Reading")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.2))
                .cornerRadius(8)
                
                Spacer()
                
                Text("共 \(TOEICReadingBank.shared.totalQuestionsCount) 題完整架構")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
            }
            
            Text("全真閱讀題庫訓練")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            
            Text("涵蓋單句文法填空、短文克漏字與多篇商務長篇閱讀，掌握關鍵破題線索。")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.9))
                .lineSpacing(3)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.purple, Color.indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .padding(.horizontal, 20)
        .shadow(color: Color.purple.opacity(0.25), radius: 8, x: 0, y: 4)
    }
    
    // MARK: - Overall Reading Progress Card
    
    private var readingProgressOverviewCard: some View {
        let p5Completed = recordManager.completedCount(for: .part5)
        let p6Completed = recordManager.completedCount(for: .part6)
        let p7Completed = recordManager.completedCount(for: .part7)
        let totalCompleted = p5Completed + p6Completed + p7Completed
        let totalAvailable = TOEICReadingPart.part5.questionCount + TOEICReadingPart.part6.questionCount + TOEICReadingPart.part7.questionCount
        
        let p5Correct = recordManager.correctCount(for: .part5)
        let p6Correct = recordManager.correctCount(for: .part6)
        let p7Correct = recordManager.correctCount(for: .part7)
        let totalCorrect = p5Correct + p6Correct + p7Correct
        let overallAccuracy = totalCompleted > 0 ? (Double(totalCorrect) / Double(totalCompleted)) * 100.0 : 0.0
        
        return VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("閱讀測驗總體進度")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    Text("已完成 \(totalCompleted) / \(totalAvailable) 題 (Part 5: \(p5Completed)/\(TOEICReadingPart.part5.questionCount) ・ Part 6: \(p6Completed)/\(TOEICReadingPart.part6.questionCount) ・ Part 7: \(p7Completed)/\(TOEICReadingPart.part7.questionCount))")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                Spacer()
                
                // Accuracy Metric
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(overallAccuracy.rounded()))%")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(overallAccuracy >= 70 ? .green : (totalCompleted > 0 ? .orange : .secondary))
                    Text("平均正確率")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.tertiarySystemFill))
                        .frame(height: 8)
                    
                    let progressFraction = totalAvailable > 0 ? CGFloat(totalCompleted) / CGFloat(totalAvailable) : 0.0
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: [.purple, .indigo],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(geo.size.width * min(progressFraction, 1.0), 0), height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
        .padding(.horizontal, 20)
    }
    
    // MARK: - M8-B & M8-C Quick Actions Row
    
    private var readingToolsActionRow: some View {
        let wrongCount = recordManager.pendingWrongCount()
        return HStack(spacing: 12) {
            Button(action: { showWrongReviewSheet = true }) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color.orange.opacity(0.14))
                            .frame(width: 36, height: 36)
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.orange)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("閱讀錯題複習")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                        Text(wrongCount > 0 ? "待複習 \(wrongCount) 題" : "目前無錯題")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(wrongCount > 0 ? .orange : .secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("reading_home_wrong_review_button")
            
            Button(action: { showStatisticsSheet = true }) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.14))
                            .frame(width: 36, height: 36)
                        Image(systemName: "chart.bar.xaxis")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.purple)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("閱讀統計分析")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                        Text("弱點與歷史紀錄")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("reading_home_statistics_button")
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Part Card
    
    private func partCard(part: TOEICReadingPart) -> some View {
        let isAvailable = part.isAvailable
        let completed = isAvailable ? recordManager.completedCount(for: part) : 0
        
        return VStack(alignment: .leading, spacing: 14) {
            // Header: Part Title, Icon, Badge
            HStack {
                ZStack {
                    Circle()
                        .fill(isAvailable ? Color.purple.opacity(0.12) : Color.gray.opacity(0.12))
                        .frame(width: 42, height: 42)
                    Image(systemName: part.systemIcon)
                        .font(.system(size: 18))
                        .foregroundColor(isAvailable ? .purple : .gray)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(part.title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Text(part.statusBadgeText)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(isAvailable ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                            .foregroundColor(isAvailable ? .green : .orange)
                            .cornerRadius(4)
                    }
                    
                    Text(part.englishTitle)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text("\(part.questionCount) 題")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            
            // Subtitle Description
            Text(part.subtitle)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(2)
            
            Divider()
            
            // Action Button
            if isAvailable {
                Button(action: {
                    activePart = part
                }) {
                    HStack {
                        Image(systemName: "pencil.and.outline")
                        Text(completed > 0 ? "繼續練習 (\(completed)/\(part.questionCount))" : "開始練習")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                    .cornerRadius(12)
                }
            } else {
                Button(action: {
                    comingSoonMessage = "\(part.title)（\(part.englishTitle)）目前正在精準原創題庫校準中，預計於後續 Phase 階段正式開放！"
                    showComingSoonAlert = true
                }) {
                    HStack {
                        Image(systemName: "lock.fill")
                        Text("敬請期待 (即將推出)")
                        Spacer()
                        Image(systemName: "clock")
                    }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(Color(.tertiarySystemFill))
                    .cornerRadius(12)
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }
}
