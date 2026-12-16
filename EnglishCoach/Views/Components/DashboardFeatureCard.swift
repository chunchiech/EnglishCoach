import SwiftUI

public struct FeatureCardBadge: Equatable, Hashable {
    public var text: String
    public var textColor: Color
    public var backgroundColor: Color
    
    public init(text: String, textColor: Color, backgroundColor: Color) {
        self.text = text
        self.textColor = textColor
        self.backgroundColor = backgroundColor
    }
}

public struct DashboardFeatureCard: View {
    public var title: String
    public var subtitle: String
    public var iconName: String
    public var iconColor: Color
    public var iconGradient: [Color]? = nil
    public var badgeText: String? = nil
    public var badgeColor: Color = .purple
    public var badgeBackgroundColor: Color? = nil
    public var badgeTextColor: Color? = nil
    public var badges: [FeatureCardBadge]? = nil
    public var countBadge: Int? = nil
    public var countBadgeColor: Color = .orange
    public var action: () -> Void
    
    public init(
        title: String,
        subtitle: String,
        iconName: String,
        iconColor: Color = .purple,
        iconGradient: [Color]? = nil,
        badgeText: String? = nil,
        badgeColor: Color = .purple,
        badgeBackgroundColor: Color? = nil,
        badgeTextColor: Color? = nil,
        badges: [FeatureCardBadge]? = nil,
        countBadge: Int? = nil,
        countBadgeColor: Color = .orange,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.iconName = iconName
        self.iconColor = iconColor
        self.iconGradient = iconGradient
        self.badgeText = badgeText
        self.badgeColor = badgeColor
        self.badgeBackgroundColor = badgeBackgroundColor
        self.badgeTextColor = badgeTextColor
        self.badges = badges
        self.countBadge = countBadge
        self.countBadgeColor = countBadgeColor
        self.action = action
    }
    
    public var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    if let gradient = iconGradient {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: gradient,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)
                    } else {
                        Circle()
                            .fill(iconColor.opacity(0.12))
                            .frame(width: 44, height: 44)
                    }
                    
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(iconColor)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        if let badges = badges, badges.count == 1 {
                            badgePillView(badges[0])
                        } else if let badge = badgeText {
                            Text(badge)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(
                                    badgeBackgroundColor ?? (
                                        badge == "NEW"
                                            ? Color.purple.opacity(0.15)
                                            : badgeColor.opacity(0.12)
                                    )
                                )
                                .foregroundColor(badgeTextColor ?? (badge == "NEW" ? .purple : badgeColor))
                                .clipShape(Capsule())
                        }
                    }
                    
                    // Multi-badge row (if multiple badges specified)
                    if let badges = badges, badges.count > 1 {
                        HStack(spacing: 6) {
                            ForEach(badges, id: \.text) { badge in
                                badgePillView(badge)
                            }
                        }
                        .padding(.vertical, 1)
                    }
                    
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                Spacer()
                
                if let count = countBadge, count > 0 {
                    Text("\(count)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(countBadgeColor)
                        .clipShape(Capsule())
                }
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(.tertiaryLabel))
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.primary.opacity(0.04), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    @ViewBuilder
    private func badgePillView(_ badge: FeatureCardBadge) -> some View {
        Text(badge.text)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(badge.backgroundColor)
            .foregroundColor(badge.textColor)
            .clipShape(Capsule())
    }
}
