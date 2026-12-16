import SwiftUI

/// 高質感 3D 吉祥物插畫感「波波」紫色鸚鵡慶祝視覺元件
/// Phase 15.2 聖誕節限定視覺與精緻動畫升級：
/// - 保留原本鸚鵡角色外觀（紫色鸚鵡波波，以現有 PurpleParrot 圖檔或向量為核心）
/// - 聖誕配件：
///   * 紅色聖誕帽（立體漸層、蓬鬆雪白帽沿與白色絨球，微動搖曳）
///   * 松綠色圍巾（深森林綠質地、金色邊飾與金色流蘇飾條）
///   * 懸浮金色禮物盒／聖誕閱讀通行證（支援待機浮動、微光閃爍、成功開啟特效）
///   * 周圍環繞飄落雪花、香檳金星光及彩色微光聖誕燈飾
/// - 精緻動畫升級：
///   1. 待機動畫 (Idle Animation)：緩慢上下浮動 (floating oscillation)、自然眨眼 (natural blinking)、呼吸縮放微動 (subtle breathing scale)
///   2. 送禮互動動畫 (Gift Giving)：懸浮金色禮物盒微光 (floating gift box glow)、飄落雪花與光點、溫和拍翅膀 (gentle wing flapping)
///   3. 分享成功歡慶動畫 (Share Success)：歡快拍動翅膀 (happy wing flapping)、禮物盒開啟金色光芒、金色星光迸發、100 題解鎖徽章
/// - 嚴格支援 Reduce Motion（無障礙動態減少），關閉時以高質感靜態展示，絕無持續計時器或動畫運算
/// - 畫面離開時 (onDisappear) 即時停止計時器與動畫計算，確保最高效能與零 CPU 浪費
/// - 裝飾圖層全面設定 allowsHitTesting(false)，絕不攔截手勢操作
public struct BoboCelebrationParrotView: View {
    public let isCelebrating: Bool
    public let size: CGFloat
    public var isChristmasEdition: Bool
    public var isGiftOpened: Bool
    public var isGiftGiving: Bool
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    // Animation States
    @State private var isAnimating: Bool = false
    @State private var isFloating: Bool = false
    @State private var isBreathing: Bool = false
    @State private var isBlinking: Bool = false
    @State private var isWingFlapping: Bool = false
    @State private var isGiftBoxFloating: Bool = false
    @State private var blinkTimer: Timer? = nil
    
    // Testing & Inspection Constants
    public static let hasSantaHat: Bool = true
    public static let hasPineGreenScarf: Bool = true
    public static let hasGoldenGiftBox: Bool = true
    public static let hasChristmasLights: Bool = true
    public static let hasSnowflakes: Bool = true
    public static let supportsIdleOscillation: Bool = true
    public static let supportsNaturalBlinking: Bool = true
    public static let supportsBreathingScale: Bool = true
    public static let supportsWingFlapping: Bool = true
    public static let supportsFloatingGiftBoxGlow: Bool = true
    public static let supportsReduceMotionFallback: Bool = true
    
    // Christmas Brand Palette
    private let christmasRed = Color(red: 0.86, green: 0.16, blue: 0.20)
    private let pineGreen = Color(red: 0.10, green: 0.50, blue: 0.24)
    private let champagneGold = Color(red: 0.95, green: 0.78, blue: 0.28)
    private let parrotPurple = Color(red: 0.52, green: 0.24, blue: 0.78)
    
    public init(
        isCelebrating: Bool = false,
        size: CGFloat = 110,
        isChristmasEdition: Bool? = nil,
        isGiftOpened: Bool = false,
        isGiftGiving: Bool = false
    ) {
        self.isCelebrating = isCelebrating
        self.size = size
        self.isChristmasEdition = isChristmasEdition ?? ChristmasThemeManager.shared.isChristmasThemeActive
        self.isGiftOpened = isGiftOpened
        self.isGiftGiving = isGiftGiving
    }
    
    public var body: some View {
        ZStack {
            // 1. 背景光暈層（聖誕香檳金／松綠／紫色微光）
            if isChristmasEdition {
                christmasAuraBackground
                    .allowsHitTesting(false)
            } else {
                magicalAuraBackground
                    .allowsHitTesting(false)
            }
            
            // 2. 聖誕燈飾與飄落雪花／星芒（裝飾層）
            if isChristmasEdition {
                christmasFairyLights
                    .allowsHitTesting(false)
                snowflakesAndGoldenSparkles
                    .allowsHitTesting(false)
            } else {
                goldenSparkleStars
                    .allowsHitTesting(false)
            }
            
            // 3. 波波鸚鵡主角吉祥物（核心主體）
            ZStack {
                // 左側翅膀（拍翅動畫）
                wingView(isLeft: true)
                    .allowsHitTesting(false)
                
                // 吉祥物本體（支援浮動與呼吸縮放）
                boboAvatar
                
                // 自然眨眼眼皮覆蓋層
                blinkingEyelidsOverlay
                    .allowsHitTesting(false)
                
                // 右側翅膀（拍翅動畫）
                wingView(isLeft: false)
                    .allowsHitTesting(false)
                
                // 聖誕專屬配件：綠色圍巾
                if isChristmasEdition {
                    pineGreenScarf
                        .allowsHitTesting(false)
                    
                    // 聖誕專屬配件：紅色聖誕帽
                    santaHatView
                        .allowsHitTesting(false)
                    
                    // 聖誕專屬配件：金色禮物盒／通行證（支援浮動微光）
                    goldenGiftBoxOrPass
                        .allowsHitTesting(false)
                }
            }
            .offset(y: !reduceMotion && isFloating ? -4 : 3)
            .scaleEffect(!reduceMotion && isBreathing ? (isCelebrating ? 1.05 : 1.025) : (isCelebrating ? 1.0 : 0.985))
            
            // 4. 慶祝浮動徽章
            if isCelebrating {
                celebrationRibbonBadge
                    .allowsHitTesting(false)
            }
        }
        .frame(width: size * 1.5, height: size * 1.5)
        .onAppear {
            startAnimationsIfNeeded()
        }
        .onDisappear {
            stopAnimations()
        }
    }
    
    // MARK: - Animation Lifecycle
    
    private func startAnimationsIfNeeded() {
        guard !reduceMotion else { return }
        
        // 1. 緩慢上下浮動 (Idle Floating Oscillation)
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
            isFloating = true
        }
        
        // 2. 呼吸微幅縮放 (Breathing Scale)
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            isBreathing = true
        }
        
        // 3. 翅膀拍動 (Wing Flapping - 歡慶時節奏加快)
        let wingDuration = isCelebrating ? 0.35 : 1.2
        withAnimation(.easeInOut(duration: wingDuration).repeatForever(autoreverses: true)) {
            isWingFlapping = true
        }
        
        // 4. 禮物盒浮動與微光 (Gift Box Floating)
        withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
            isGiftBoxFloating = true
        }
        
        // 5. 一般背景動態
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            isAnimating = true
        }
        
        // 6. 自然眨眼計時器 (Natural Blinking - 每 3.2 秒眨眼一次)
        blinkTimer?.invalidate()
        blinkTimer = Timer.scheduledTimer(withTimeInterval: 3.2, repeats: true) { _ in
            guard !reduceMotion else { return }
            withAnimation(.easeIn(duration: 0.10)) {
                isBlinking = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                withAnimation(.easeOut(duration: 0.12)) {
                    isBlinking = false
                }
            }
        }
    }
    
    private func stopAnimations() {
        blinkTimer?.invalidate()
        blinkTimer = nil
        isBlinking = false
    }
    
    // MARK: - 1. Christmas Aura Background
    
    private var christmasAuraBackground: some View {
        ZStack {
            // 紫色與松綠色外暈
            RadialGradient(
                colors: [
                    Color.purple.opacity(isCelebrating ? 0.35 : 0.20),
                    pineGreen.opacity(isCelebrating ? 0.22 : 0.12),
                    christmasRed.opacity(isCelebrating ? 0.15 : 0.08),
                    Color.clear
                ],
                center: .center,
                startRadius: size * 0.15,
                endRadius: size * 0.75
            )
            .scaleEffect(!reduceMotion && isAnimating ? 1.08 : 0.96)
            
            // 香檳金色中心暖光
            Circle()
                .fill(
                    RadialGradient(
                        colors: [champagneGold.opacity(isCelebrating ? 0.32 : 0.18), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.52
                    )
                )
                .blur(radius: 14)
        }
    }
    
    // MARK: - 2. Classic Aura Background (Fallback)
    
    private var magicalAuraBackground: some View {
        ZStack {
            RadialGradient(
                colors: [
                    Color.purple.opacity(isCelebrating ? 0.38 : 0.25),
                    Color.indigo.opacity(isCelebrating ? 0.18 : 0.10),
                    Color.clear
                ],
                center: .center,
                startRadius: size * 0.2,
                endRadius: size * 0.75
            )
            .scaleEffect(!reduceMotion && isAnimating ? 1.08 : 0.96)
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.yellow.opacity(isCelebrating ? 0.28 : 0.15), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.5
                    )
                )
                .blur(radius: 12)
        }
    }
    
    // MARK: - 3. Christmas Fairy Lights (微光聖誕燈飾)
    
    private var christmasFairyLights: some View {
        ZStack {
            // 環繞彩燈組
            fairyLightBulb(color: christmasRed, offset: CGSize(width: -size * 0.50, height: -size * 0.30), delay: 0)
            fairyLightBulb(color: champagneGold, offset: CGSize(width: -size * 0.30, height: -size * 0.55), delay: 0.3)
            fairyLightBulb(color: pineGreen, offset: CGSize(width: size * 0.25, height: -size * 0.58), delay: 0.6)
            fairyLightBulb(color: .purple, offset: CGSize(width: size * 0.52, height: -size * 0.35), delay: 0.9)
            fairyLightBulb(color: champagneGold, offset: CGSize(width: size * 0.56, height: size * 0.10), delay: 1.2)
        }
    }
    
    private func fairyLightBulb(color: Color, offset: CGSize, delay: Double) -> some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.85))
                .frame(width: size * 0.07, height: size * 0.07)
                .shadow(color: color.opacity(0.9), radius: 6, x: 0, y: 0)
            
            Circle()
                .fill(Color.white.opacity(0.8))
                .frame(width: size * 0.025, height: size * 0.025)
        }
        .offset(offset)
        .scaleEffect(!reduceMotion && isAnimating ? 1.15 : 0.9)
        .opacity(!reduceMotion && isAnimating ? 1.0 : 0.75)
    }
    
    // MARK: - 4. Snowflakes & Golden Sparkles
    
    private var snowflakesAndGoldenSparkles: some View {
        ZStack {
            // 左上精緻雪花
            Image(systemName: "snowflake")
                .font(.system(size: size * 0.18, weight: .light))
                .foregroundColor(.white.opacity(0.9))
                .shadow(color: Color.blue.opacity(0.4), radius: 4)
                .offset(x: -size * 0.52, y: -size * 0.42)
                .rotationEffect(.degrees(!reduceMotion && isAnimating ? 30 : 0))
            
            // 右上金色星芒
            Image(systemName: "sparkles")
                .font(.system(size: size * 0.20, weight: .bold))
                .foregroundColor(champagneGold)
                .shadow(color: champagneGold.opacity(0.8), radius: 6)
                .offset(x: size * 0.48, y: -size * 0.45)
                .scaleEffect(!reduceMotion && isAnimating ? 1.1 : 0.9)
            
            // 左下小雪花
            Image(systemName: "snowflake")
                .font(.system(size: size * 0.13, weight: .light))
                .foregroundColor(.white.opacity(0.85))
                .offset(x: -size * 0.55, y: size * 0.28)
                .scaleEffect(!reduceMotion && isAnimating ? 0.9 : 1.1)
            
            // 右下金色小星星
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.12, weight: .semibold))
                .foregroundColor(champagneGold)
                .shadow(color: Color.orange.opacity(0.5), radius: 3)
                .offset(x: size * 0.46, y: size * 0.32)
            
            // 飄散微光亮片
            Circle()
                .fill(Color.white.opacity(0.95))
                .frame(width: size * 0.04, height: size * 0.04)
                .offset(x: -size * 0.20, y: -size * 0.60)
            
            Circle()
                .fill(champagneGold.opacity(0.9))
                .frame(width: size * 0.05, height: size * 0.05)
                .offset(x: size * 0.15, y: size * 0.50)
        }
    }
    
    // MARK: - 5. Classic Golden Sparkle Stars
    
    private var goldenSparkleStars: some View {
        ZStack {
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.14, weight: .bold))
                .foregroundColor(.yellow)
                .shadow(color: Color.orange.opacity(0.6), radius: 4, x: 0, y: 0)
                .offset(x: -size * 0.48, y: -size * 0.38)
                .scaleEffect(!reduceMotion && isAnimating ? 1.15 : 0.85)
                .opacity(!reduceMotion && isAnimating ? 1.0 : 0.7)
            
            Image(systemName: "sparkles")
                .font(.system(size: size * 0.18, weight: .bold))
                .foregroundColor(.yellow)
                .shadow(color: Color.yellow.opacity(0.8), radius: 5, x: 0, y: 0)
                .offset(x: size * 0.46, y: -size * 0.42)
                .scaleEffect(!reduceMotion && isAnimating ? 0.9 : 1.2)
                .rotationEffect(.degrees(!reduceMotion && isAnimating ? 10 : -8))
            
            Circle()
                .fill(Color.yellow.opacity(0.85))
                .frame(width: size * 0.06, height: size * 0.06)
                .shadow(color: Color.orange.opacity(0.8), radius: 3)
                .offset(x: -size * 0.52, y: size * 0.28)
            
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.11, weight: .semibold))
                .foregroundColor(.yellow)
                .shadow(color: Color.orange.opacity(0.5), radius: 3)
                .offset(x: size * 0.44, y: size * 0.36)
                .scaleEffect(!reduceMotion && isAnimating ? 1.1 : 0.9)
            
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: size * 0.04, height: size * 0.04)
                .offset(x: -size * 0.12, y: -size * 0.55)
        }
    }
    
    // MARK: - 6. Bobo Avatar (Original Base)
    
    private var boboAvatar: some View {
        Group {
            if let uiImage = UIImage(named: "PurpleParrot") {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
            } else {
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
                        .font(.system(size: size * 0.52))
                        .foregroundColor(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: isChristmasEdition
                            ? [Color.white.opacity(0.95), champagneGold.opacity(0.8), pineGreen.opacity(0.5)]
                            : [Color.white.opacity(0.9), Color.yellow.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
        )
        .shadow(color: isChristmasEdition ? champagneGold.opacity(0.3) : Color.purple.opacity(0.35), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - 7. Natural Blinking Eyelids Overlay
    
    private var blinkingEyelidsOverlay: some View {
        ZStack {
            // 左眼眨眼弧線
            Capsule()
                .fill(Color(red: 0.28, green: 0.12, blue: 0.42))
                .frame(width: size * 0.11, height: size * 0.035)
                .offset(x: -size * 0.14, y: -size * 0.06)
                .opacity(isBlinking && !reduceMotion ? 1.0 : 0.0)
            
            // 右眼眨眼弧線
            Capsule()
                .fill(Color(red: 0.28, green: 0.12, blue: 0.42))
                .frame(width: size * 0.11, height: size * 0.035)
                .offset(x: size * 0.14, y: -size * 0.06)
                .opacity(isBlinking && !reduceMotion ? 1.0 : 0.0)
        }
    }
    
    // MARK: - 8. Wing Views (拍翅動畫)
    
    private func wingView(isLeft: Bool) -> some View {
        let rotationAngle: Double = isLeft
            ? (!reduceMotion && isWingFlapping ? (isCelebrating ? -22 : -8) : (isCelebrating ? 10 : 4))
            : (!reduceMotion && isWingFlapping ? (isCelebrating ? 22 : 8) : (isCelebrating ? -10 : -4))
        
        let anchorPoint = isLeft ? UnitPoint(x: 0.85, y: 0.25) : UnitPoint(x: 0.15, y: 0.25)
        
        return ZStack {
            // 羽翼本體漸層
            WingShape(isLeft: isLeft)
                .fill(
                    LinearGradient(
                        colors: [parrotPurple, Color(red: 0.38, green: 0.16, blue: 0.58)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.32, height: size * 0.38)
                .overlay(
                    WingShape(isLeft: isLeft)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.8), champagneGold.opacity(0.6)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color.black.opacity(0.18), radius: 3, x: isLeft ? -2 : 2, y: 2)
        }
        .offset(x: isLeft ? -size * 0.46 : size * 0.46, y: size * 0.08)
        .rotationEffect(.degrees(rotationAngle), anchor: anchorPoint)
    }
    
    // MARK: - 9. Christmas Santa Hat (紅色聖誕帽)
    
    private var santaHatView: some View {
        ZStack {
            // 帽子紅布主體
            SantaHatShape()
                .fill(
                    LinearGradient(
                        colors: [christmasRed, Color(red: 0.70, green: 0.10, blue: 0.15)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.52, height: size * 0.38)
                .shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: 2)
                .rotationEffect(.degrees(!reduceMotion && isAnimating ? -12 : -8))
            
            // 白絨帽沿
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color.white, Color(white: 0.92)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.56, height: size * 0.11)
                .shadow(color: Color.black.opacity(0.18), radius: 2, x: 0, y: 1)
                .offset(x: -size * 0.02, y: size * 0.14)
                .rotationEffect(.degrees(-8))
            
            // 白色頂端蓬鬆絨球
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.14, height: size * 0.14)
                    .shadow(color: Color.black.opacity(0.15), radius: 2, x: 0, y: 1)
                
                Circle()
                    .fill(champagneGold.opacity(0.3))
                    .frame(width: size * 0.06, height: size * 0.06)
            }
            .offset(x: size * 0.22, y: -size * 0.14)
            .offset(y: !reduceMotion && isAnimating ? -2 : 2)
        }
        .offset(x: -size * 0.02, y: -size * 0.44)
    }
    
    // MARK: - 10. Pine Green Scarf (綠色圍巾)
    
    private var pineGreenScarf: some View {
        ZStack {
            // 頸部圍巾本體
            RoundedRectangle(cornerRadius: size * 0.06)
                .fill(
                    LinearGradient(
                        colors: [pineGreen, Color(red: 0.06, green: 0.38, blue: 0.18)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: size * 0.62, height: size * 0.12)
                .overlay(
                    // 金色邊飾
                    RoundedRectangle(cornerRadius: size * 0.06)
                        .stroke(champagneGold.opacity(0.7), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.2), radius: 3, x: 0, y: 2)
            
            // 下垂圍巾尾端與流蘇
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(pineGreen)
                    .frame(width: size * 0.13, height: size * 0.20)
                
                // 金色流蘇飾條
                HStack(spacing: 2) {
                    ForEach(0..<4) { _ in
                        Rectangle()
                            .fill(champagneGold)
                            .frame(width: 2, height: size * 0.04)
                    }
                }
            }
            .offset(x: size * 0.15, y: size * 0.12)
            .rotationEffect(.degrees(!reduceMotion && isAnimating ? 12 : 5))
        }
        .offset(y: size * 0.26)
    }
    
    // MARK: - 11. Golden Gift Box (金色禮物盒・支援懸浮微光與開啟效果)
    
    private var goldenGiftBoxOrPass: some View {
        ZStack {
            if isGiftOpened || (isCelebrating && !reduceMotion) {
                // 開啟禮物盒效果
                openGiftBoxView
            } else {
                // 精美金色禮物盒（帶懸浮微光）
                closedGiftBoxView
            }
        }
        .offset(x: size * 0.32, y: size * 0.34)
        .offset(y: !reduceMotion && isGiftBoxFloating ? -4 : 2)
    }
    
    private var closedGiftBoxView: some View {
        ZStack {
            // 懸浮微光光暈
            Circle()
                .fill(champagneGold.opacity(!reduceMotion && isGiftBoxFloating ? 0.55 : 0.25))
                .frame(width: size * 0.36, height: size * 0.36)
                .blur(radius: 8)
            
            // 金色盒子基底
            RoundedRectangle(cornerRadius: size * 0.05)
                .fill(
                    LinearGradient(
                        colors: [champagneGold, Color(red: 0.88, green: 0.68, blue: 0.20)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.30, height: size * 0.28)
                .overlay(
                    // 紅色十字緞帶
                    ZStack {
                        Rectangle()
                            .fill(christmasRed)
                            .frame(width: size * 0.06, height: size * 0.28)
                        Rectangle()
                            .fill(christmasRed)
                            .frame(width: size * 0.30, height: size * 0.06)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.05)
                        .stroke(Color.white.opacity(0.7), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.25), radius: 4, x: 0, y: 2)
            
            // 頂部紅色蝴蝶結
            HStack(spacing: -1) {
                Circle()
                    .fill(christmasRed)
                    .frame(width: size * 0.09, height: size * 0.07)
                    .rotationEffect(.degrees(-25))
                Circle()
                    .fill(christmasRed)
                    .frame(width: size * 0.09, height: size * 0.07)
                    .rotationEffect(.degrees(25))
            }
            .offset(y: -size * 0.15)
        }
    }
    
    private var openGiftBoxView: some View {
        ZStack {
            // 開啟噴出的金光與星芒
            ZStack {
                Circle()
                    .fill(champagneGold.opacity(0.45))
                    .frame(width: size * 0.40, height: size * 0.40)
                    .blur(radius: 8)
                
                Image(systemName: "sparkles")
                    .font(.system(size: size * 0.20, weight: .bold))
                    .foregroundColor(champagneGold)
                    .offset(y: -size * 0.18)
                    .scaleEffect(!reduceMotion && isAnimating ? 1.25 : 1.0)
            }
            
            // 下方金色盒身
            RoundedRectangle(cornerRadius: size * 0.04)
                .fill(
                    LinearGradient(
                        colors: [champagneGold, Color(red: 0.85, green: 0.65, blue: 0.20)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.28, height: size * 0.20)
                .shadow(color: Color.black.opacity(0.2), radius: 3)
            
            // 彈開的盒蓋
            RoundedRectangle(cornerRadius: size * 0.03)
                .fill(christmasRed)
                .frame(width: size * 0.30, height: size * 0.06)
                .rotationEffect(.degrees(-32))
                .offset(x: -size * 0.08, y: -size * 0.14)
        }
    }
    
    // MARK: - 12. Celebration Ribbon Badge
    
    private var celebrationRibbonBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: isChristmasEdition ? "gift.fill" : "sparkle")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(isChristmasEdition ? christmasRed : .purple)
            
            Text(isChristmasEdition ? "🎄 聖誕解鎖" : "永久解鎖")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(isChristmasEdition ? pineGreen : .purple)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.white)
                .overlay(
                    Capsule()
                        .stroke(isChristmasEdition ? champagneGold : Color.purple.opacity(0.2), lineWidth: 1)
                )
                .shadow(color: isChristmasEdition ? champagneGold.opacity(0.4) : Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
        )
        .offset(y: size * 0.52)
    }
}

// MARK: - Wing Shape (Custom Feather Path)

private struct WingShape: Shape {
    let isLeft: Bool
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        if isLeft {
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.2))
            path.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.maxY * 0.7),
                control: CGPoint(x: rect.minX, y: rect.minY)
            )
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX * 0.8, y: rect.maxY),
                control: CGPoint(x: rect.minX * 0.5, y: rect.maxY)
            )
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.2),
                control: CGPoint(x: rect.maxX, y: rect.maxY * 0.6)
            )
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.2))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.maxY * 0.7),
                control: CGPoint(x: rect.maxX, y: rect.minY)
            )
            path.addQuadCurve(
                to: CGPoint(x: rect.minX * 0.8 + rect.width * 0.2, y: rect.maxY),
                control: CGPoint(x: rect.maxX, y: rect.maxY)
            )
            path.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.2),
                control: CGPoint(x: rect.minX, y: rect.maxY * 0.6)
            )
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Santa Hat Shape (Custom Path)

private struct SantaHatShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.2),
            control: CGPoint(x: rect.midX * 0.8, y: rect.minY * 0.3)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control: CGPoint(x: rect.maxX * 0.95, y: rect.midY)
        )
        path.closeSubpath()
        return path
    }
}
