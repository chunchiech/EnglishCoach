import SwiftUI

/// A lightweight, warm, non-blocking PRO recommendation card designed to appear
/// strictly upon learning unit completion at most once per unit.
public struct GentleProRecommendationCard: View {
    public let unit: GentleRecommendationUnit
    public let onExplorePro: () -> Void
    public let onDismiss: (() -> Void)?
    
    @State private var isDismissed: Bool = false
    
    public init(
        unit: GentleRecommendationUnit,
        onExplorePro: @escaping () -> Void,
        onDismiss: (() -> Void)? = nil
    ) {
        self.unit = unit
        self.onExplorePro = onExplorePro
        self.onDismiss = onDismiss
    }
    
    private func handleDismiss() {
        GentleRecommendationManager.shared.dismissRecommendation(for: unit)
        isDismissed = true
        onDismiss?()
    }
    
    @ViewBuilder
    public var body: some View {
        if isDismissed || !GentleRecommendationManager.shared.shouldShowRecommendation(for: unit) {
            EmptyView()
        } else {
            cardContent
        }
    }
    
    private var cardContent: some View {
        VStack(spacing: 14) {
            // Header with mascot and close button
            HStack(alignment: .top) {
                PurpleParrotCompanionView(
                    context: .recommendPro,
                    customSpeech: unit.gentleMessage,
                    compact: true
                )
                
                Button(action: handleDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(8)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())
                }
                .accessibilityLabel("關閉推薦")
            }
            
            // Highlight Features
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12))
                        .foregroundColor(.purple)
                    Text("EnglishCoach PRO 會員權益")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.purple)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    featureBadge(icon: "books.vertical.fill", label: "完整 3,600 個核心商務多益單字庫")
                    featureBadge(icon: "waveform", label: "TOEIC 聽力 Part 1~4 全真教材無限聆聽")
                    featureBadge(icon: "camera.viewfinder", label: "照片翻譯無上限，商務文案精準理解")
                    featureBadge(icon: "nosign", label: "全面純淨無廣告學習環境")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Call to Action Buttons
            VStack(spacing: 8) {
                // Primary: Explore PRO
                Button(action: {
                    GentleRecommendationManager.shared.markRecommendationShown(for: unit)
                    onExplorePro()
                }) {
                    HStack {
                        Image(systemName: "crown.fill")
                        Text("探索 EnglishCoach PRO")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(
                        LinearGradient(
                            colors: [Color.purple, Color.indigo],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.purple.opacity(0.25), radius: 6, x: 0, y: 3)
                }
                
                // Secondary: Dismiss & continue free
                Button(action: handleDismiss) {
                    Text("稍後再說，繼續免費學習")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(
                            LinearGradient(
                                colors: [Color.purple.opacity(0.3), Color.indigo.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        )
    }
    
    private func featureBadge(icon: String, label: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(.purple)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.purple.opacity(0.06))
        .cornerRadius(6)
    }
}
