import SwiftUI

/// Emotional & pedagogical contexts for the Purple Parrot learning companion.
public enum ParrotCompanionContext {
    case welcomeTutorial
    case startLearning
    case correctAnswer
    case incorrectAnswer
    case unitCompleted
    case quotaExhausted
    case adRewardSuccess
    case takeBreak
    case recommendPro
    
    public var defaultSpeech: String {
        switch self {
        case .welcomeTutorial:
            return "歡迎來到 TOEIC 閱讀！掌握技巧，輕鬆提升閱讀力！"
        case .startLearning:
            return "今天也一起進步一點點吧！"
        case .correctAnswer:
            return "答對了！你的英文越來越好了！"
        case .incorrectAnswer:
            return "沒關係，我們一起看看解題關鍵。"
        case .unitCompleted:
            return "太棒了！又完成一個學習目標！"
        case .quotaExhausted:
            return "今日免費額度用完囉！可以看廣告再獲得 2 題，或今天先休息～"
        case .adRewardSuccess:
            return "太棒了！再獲得 2 題！"
        case .takeBreak:
            return "今天學得很好！適度休息讓學習效果更好！"
        case .recommendPro:
            return "想練習更多題目嗎？讓我繼續陪你學習！"
        }
    }
    
    public var badgeIcon: String {
        switch self {
        case .welcomeTutorial:
            return "hand.wave.fill"
        case .startLearning:
            return "book.fill"
        case .correctAnswer:
            return "checkmark.circle.fill"
        case .incorrectAnswer:
            return "lightbulb.fill"
        case .unitCompleted:
            return "star.fill"
        case .quotaExhausted:
            return "cup.and.saucer.fill"
        case .adRewardSuccess:
            return "gift.fill"
        case .takeBreak:
            return "leaf.fill"
        case .recommendPro:
            return "sparkles"
        }
    }
    
    public var badgeColor: Color {
        switch self {
        case .welcomeTutorial:
            return .purple
        case .startLearning:
            return .purple
        case .correctAnswer:
            return .green
        case .incorrectAnswer:
            return .orange
        case .unitCompleted:
            return .yellow
        case .quotaExhausted:
            return .indigo
        case .adRewardSuccess:
            return .yellow
        case .takeBreak:
            return .teal
        case .recommendPro:
            return .purple
        }
    }
}

/// The official Purple Parrot learning companion component for EnglishCoach.
/// Renders a gentle, encouraging mascot avatar with contextual speech bubble.
public struct PurpleParrotCompanionView: View {
    public let context: ParrotCompanionContext
    public let customSpeech: String?
    public let customTitle: String?
    public let customMessage: String?
    public let compact: Bool
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating: Bool = false
    
    public init(
        context: ParrotCompanionContext,
        customSpeech: String? = nil,
        customTitle: String? = nil,
        customMessage: String? = nil,
        compact: Bool = false
    ) {
        self.context = context
        self.customSpeech = customSpeech
        self.customTitle = customTitle
        self.customMessage = customMessage
        self.compact = compact
    }
    
    private var speechText: String {
        if let customSpeech = customSpeech {
            return customSpeech
        }
        if let customMessage = customMessage {
            if let customTitle = customTitle {
                return "\(customTitle)\n\(customMessage)"
            }
            return customMessage
        }
        if let customTitle = customTitle {
            return customTitle
        }
        return context.defaultSpeech
    }
    
    private var parrotAnimationOffset: CGFloat {
        guard !reduceMotion && isAnimating else { return 0 }
        switch context {
        case .correctAnswer:
            return -8
        case .adRewardSuccess:
            return -7
        case .startLearning:
            return -3
        default:
            return 0
        }
    }
    
    private var parrotAnimationRotation: Double {
        guard !reduceMotion && isAnimating else { return 0 }
        switch context {
        case .welcomeTutorial:
            return 7
        case .incorrectAnswer:
            return 4
        default:
            return 0
        }
    }
    
    private var parrotAnimationScale: CGFloat {
        guard !reduceMotion && isAnimating else { return 1.0 }
        switch context {
        case .unitCompleted:
            return 1.06
        case .takeBreak:
            return 0.96
        default:
            return 1.0
        }
    }
    
    private var parrotImage: some View {
        Group {
            if let uiImage = UIImage(named: "PurpleParrot") {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
            } else {
                // Vector fallback with friendly purple parrot aesthetics
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.purple, Color.indigo],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "bird.fill")
                        .font(.system(size: compact ? 22 : 36))
                        .foregroundColor(.white)
                }
            }
        }
        .frame(width: compact ? 44 : 68, height: compact ? 44 : 68)
        .clipShape(RoundedRectangle(cornerRadius: compact ? 12 : 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: compact ? 12 : 18, style: .continuous)
                .stroke(Color.white.opacity(0.8), lineWidth: 1.5)
        )
        .shadow(color: Color.purple.opacity(0.25), radius: 6, x: 0, y: 3)
        .offset(y: parrotAnimationOffset)
        .rotationEffect(.degrees(parrotAnimationRotation))
        .scaleEffect(parrotAnimationScale)
        .overlay(
            // Context badge
            ZStack {
                Circle()
                    .fill(context.badgeColor)
                    .frame(width: compact ? 18 : 24, height: compact ? 18 : 24)
                Image(systemName: context.badgeIcon)
                    .font(.system(size: compact ? 10 : 13, weight: .bold))
                    .foregroundColor(.white)
            }
            .offset(x: compact ? 16 : 26, y: compact ? -16 : -26),
            alignment: .topTrailing
        )
        .overlay(
            // Celebration sparkle stars for correct answer or ad reward success
            Group {
                if !reduceMotion && isAnimating && (context == .correctAnswer || context == .adRewardSuccess) {
                    Image(systemName: "sparkles")
                        .font(.system(size: compact ? 12 : 16))
                        .foregroundColor(.yellow)
                        .offset(x: compact ? -18 : -28, y: compact ? -14 : -22)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        )
    }
    
    public var body: some View {
        HStack(spacing: compact ? 10 : 14) {
            parrotImage
            
            // Speech Bubble
            VStack(alignment: .leading, spacing: 2) {
                Text("鸚鵡學習教練")
                    .font(.system(size: compact ? 11 : 12, weight: .bold))
                    .foregroundColor(.purple)
                
                Text(speechText)
                    .font(.system(size: compact ? 13 : 14, weight: .medium, design: .rounded))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer(minLength: 0)
        }
        .padding(compact ? 10 : 14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.purple.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.purple.opacity(0.15), lineWidth: 1)
                )
        )
        .onAppear {
            guard !reduceMotion else { return }
            switch context {
            case .welcomeTutorial:
                withAnimation(.easeInOut(duration: 0.6).repeatCount(3, autoreverses: true)) {
                    isAnimating = true
                }
            case .correctAnswer, .adRewardSuccess:
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5).repeatCount(2, autoreverses: true)) {
                    isAnimating = true
                }
            case .startLearning:
                withAnimation(.easeInOut(duration: 0.5).repeatCount(2, autoreverses: true)) {
                    isAnimating = true
                }
            case .unitCompleted:
                withAnimation(.easeInOut(duration: 0.6).repeatCount(2, autoreverses: true)) {
                    isAnimating = true
                }
            case .incorrectAnswer:
                withAnimation(.easeInOut(duration: 0.4).repeatCount(2, autoreverses: true)) {
                    isAnimating = true
                }
            case .takeBreak, .quotaExhausted:
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            case .recommendPro:
                withAnimation(.easeInOut(duration: 0.5)) {
                    isAnimating = true
                }
            }
        }
    }
}
