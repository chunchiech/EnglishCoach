import SwiftUI

/// Dedicated completion choice sheet for TOEIC Reading.
/// Adheres strictly to Phase 8 specifications:
/// - TOEIC Reading is 100% free with unlimited practice permanently.
/// - Never pops up Paywall directly.
/// - Option 1: 繼續閱讀 (Continue reading next unit or questions).
/// - Option 2: 查看錯題及解析 (Review mistakes and full explanations).
/// - Option 3: 今天先休息 (Rest today, saves records, mascot resting animation, exits to home).
/// - Completely removes rewarded ad unlock option for reading.
public struct TOEICReadingCompletionChoiceView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var streakManager = StudyStreakManager.shared
    
    public let isQuotaExhausted: Bool
    public let completedCount: Int
    public let onTakeBreak: () -> Void
    public let onContinueLearning: (() -> Void)?
    public let onViewMistakes: (() -> Void)?
    public let onExplorePro: (() -> Void)?
    public let onAdRewardSuccess: (() -> Void)?
    
    @State private var mascotContext: ParrotCompanionContext = .unitCompleted
    @State private var showShareUnlockSheet: Bool = false
    
    public init(
        isQuotaExhausted: Bool = false,
        completedCount: Int,
        onTakeBreak: @escaping () -> Void,
        onContinueLearning: (() -> Void)? = nil,
        onViewMistakes: (() -> Void)? = nil,
        onExplorePro: (() -> Void)? = nil,
        onAdRewardSuccess: (() -> Void)? = nil
    ) {
        self.isQuotaExhausted = isQuotaExhausted
        self.completedCount = completedCount
        self.onTakeBreak = onTakeBreak
        self.onContinueLearning = onContinueLearning
        self.onViewMistakes = onViewMistakes
        self.onExplorePro = onExplorePro
        self.onAdRewardSuccess = onAdRewardSuccess
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    // 1. Purple Parrot Mascot with Warm Encouragement
                    PurpleParrotCompanionView(
                        context: mascotContext,
                        customSpeech: mascotSpeech
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    
                    // Consecutive Study Streak Badge
                    HStack(spacing: 6) {
                        Text("🔥")
                            .font(.system(size: 16))
                        Text("連續學習 \(max(1, streakManager.currentStreak)) 天")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.orange)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.orange.opacity(0.12))
                    .cornerRadius(12)
                    
                    // 2. Learning Summary Card
                    summaryCard
                        .padding(.horizontal, 20)
                    
                    // 3. Action Buttons
                    VStack(spacing: 12) {
                        if !usageManager.isReadingUnlockedPermanently {
                            // Primary Button: Share to unlock reading permanently
                            Button(action: {
                                showShareUnlockSheet = true
                            }) {
                                HStack(spacing: 10) {
                                    Image(systemName: "square.and.arrow.up.fill")
                                        .font(.system(size: 18))
                                    Text("分享給朋友，立即解鎖")
                                        .font(.system(size: 16, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing)
                                )
                                .cornerRadius(14)
                                .shadow(color: Color.purple.opacity(0.25), radius: 6, x: 0, y: 3)
                            }
                            
                            // Secondary Button: Rest today
                            Button(action: {
                                mascotContext = .takeBreak
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    dismiss()
                                    onTakeBreak()
                                }
                            }) {
                                Text("今天先休息")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.vertical, 8)
                            }
                        } else {
                            // Primary Option: 繼續閱讀
                            Button(action: {
                                dismiss()
                                onContinueLearning?()
                            }) {
                                HStack(spacing: 10) {
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 18))
                                    Text("繼續閱讀")
                                        .font(.system(size: 15, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing)
                                )
                                .cornerRadius(14)
                                .shadow(color: Color.purple.opacity(0.25), radius: 6, x: 0, y: 3)
                            }
                            
                            // Secondary Option: 查看錯題及解析
                            if onViewMistakes != nil {
                                Button(action: {
                                    dismiss()
                                    onViewMistakes?()
                                }) {
                                    HStack(spacing: 10) {
                                        Image(systemName: "character.book.closed.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.blue)
                                        Text("查看錯題及解析")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14)
                                            .fill(Color(.secondarySystemGroupedBackground))
                                    )
                                }
                            }
                            
                            // Tertiary Option: 今天先休息
                            Button(action: {
                                mascotContext = .takeBreak
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    dismiss()
                                    onTakeBreak()
                                }
                            }) {
                                Text("今天先休息")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.vertical, 8)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("練習完成")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                streakManager.recordStudyActivity()
            }
            .sheet(isPresented: $showShareUnlockSheet) {
                TOEICReadingShareUnlockView(onStartReading: {
                    dismiss()
                    onContinueLearning?()
                })
            }
        }
    }
    
    private var mascotSpeech: String {
        switch mascotContext {
        case .takeBreak:
            return "今天學得很好！適度休息讓學習效果更好！"
        default:
            return "太棒了！已完成本組 \(completedCount) 題練習！多益閱讀題庫全面免費，隨時想練就練！"
        }
    }
    
    // MARK: - Summary Card
    
    private var summaryCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("學習告一段落")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.primary)
                    Text("TOEIC 閱讀全題庫全面免費，無每日題數限制")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                
                Text("全免費")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.12))
                    .cornerRadius(6)
            }
            
            Divider()
            
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("本次已練：\(completedCount) 題")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .foregroundColor(.purple)
                    Text("永久無限制暢學")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.purple)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
        )
    }
}
