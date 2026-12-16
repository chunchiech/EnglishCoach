import SwiftUI

/// Elegant, modern brand component displaying the current TOEIC content version and continuous update promise.
/// Implements EnglishCoach iOS Phase 15 requirements:
/// - Displays "2026 年 12 月版本" (centrally managed via TOEICContentVersionManager).
/// - Displays "持續更新中" and "內容持續擴充" badges.
/// - Highlights core pillars: TOEIC Vocabulary, TOEIC Listening, TOEIC Reading.
/// - Communicates the continuous expansion promise verbatim.
/// - Displays PRO continuous value: "PRO 不只是解鎖現在，更是享受持續更新".
/// - Fully responsive, supports Dynamic Type and varying iPhone display sizes.
public struct TOEICVersionHeaderBadgeView: View {
    @ObservedObject private var versionManager = TOEICContentVersionManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    
    public let isCompact: Bool
    public let showProPromise: Bool
    
    public init(isCompact: Bool = false, showProPromise: Bool = true) {
        self.isCompact = isCompact
        self.showProPromise = showProPromise
    }
    
    public var body: some View {
        if isCompact {
            compactView
        } else {
            fullCardView
        }
    }
    
    // MARK: - Compact Mode (For Home Dashboard / Inline Cards)
    
    private var compactView: some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 7, height: 7)
                Text(versionManager.versionName)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(8)
            
            Text(TOEICContentVersionManager.updateStatusText)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.purple)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.purple.opacity(0.08))
                .cornerRadius(8)
            
            Spacer()
        }
    }
    
    // MARK: - Full Card Mode (For TOEIC Listening / Reading Home Views)
    
    private var fullCardView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Row: Version & Status Badges
            HStack(spacing: 8) {
                // Version Pill
                HStack(spacing: 5) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.purple)
                    Text(versionManager.versionName)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.purple.opacity(0.12))
                .cornerRadius(10)
                
                // Status Pill
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                    Text(TOEICContentVersionManager.updateStatusText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.green.opacity(0.10))
                .cornerRadius(10)
                
                // Expansion Badge
                Text(TOEICContentVersionManager.continuousExpansionBadge)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.indigo.opacity(0.10))
                    .cornerRadius(10)
                
                Spacer()
            }
            
            // Middle Row: Core Pillars Tags
            HStack(spacing: 6) {
                ForEach(TOEICContentVersionManager.allPillars, id: \.self) { pillar in
                    Text(pillar)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color(.tertiarySystemFill))
                        .cornerRadius(6)
                }
                Spacer()
            }
            
            // Continuous Expansion Description
            Text(TOEICContentVersionManager.expansionSummary)
                .font(.system(size: 12.5, weight: .regular))
                .foregroundColor(.secondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            
            // PRO Continuous Promise Card
            if showProPromise {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.orange)
                        
                        Text(TOEICContentVersionManager.proContinuousPromiseTitle)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        if premiumManager.isPremium {
                            Text("已享有")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange)
                                .cornerRadius(4)
                        }
                    }
                    
                    Text(TOEICContentVersionManager.proContinuousPromiseDescription)
                        .font(.system(size: 11.5))
                        .foregroundColor(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.orange.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.orange.opacity(0.20), lineWidth: 1)
                        )
                )
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.purple.opacity(0.12), lineWidth: 1)
                )
        )
    }
}
