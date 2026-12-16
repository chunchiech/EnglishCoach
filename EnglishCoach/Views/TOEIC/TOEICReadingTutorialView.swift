import SwiftUI

/// Model representing a single page in the TOEIC Reading tutorial.
public struct TOEICReadingTutorialStep: Identifiable {
    public let id: Int
    public let title: String
    public let subtitle: String
    public let icon: String
    public let iconColor: Color
    public let bullets: [String]
    public let tipText: String?
}

/// Comprehensive, 100% free interactive tutorial for TOEIC Reading.
/// Adheres strictly to Phase 7 specifications:
/// - Introduces all 10 key features and concepts.
/// - 100% free: does not consume daily quota, no ad required, no paywall barrier.
/// - Can be skipped at any time; completion state saved in UserDefaults.
/// - Can be re-opened anytime from TOEIC Reading Home.
public struct TOEICReadingTutorialView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentStepIndex: Int = 0
    
    public static let tutorialCompletedKey = "toeic_reading_tutorial_completed_v1"
    
    public let steps: [TOEICReadingTutorialStep] = [
        TOEICReadingTutorialStep(
            id: 1,
            title: "歡迎來到 TOEIC 閱讀訓練",
            subtitle: "掌握 100 題完整架構，自信突破多益閱讀高分！",
            icon: "book.circle.fill",
            iconColor: .purple,
            bullets: [
                "精心原創 100 題完整商務閱讀題庫（Part 5: 30 題、Part 6: 16 題、Part 7: 54 題）。",
                "涵蓋電子郵件、備忘錄、商務公告、行程表、合約條款等全真商務情境。",
                "紫金鸚鵡學習教練隨行陪伴，為你提供溫暖即時的解題指引與鼓勵。"
            ],
            tipText: "💡 提示：導讀完全免費，不扣除每日額度，可隨時點擊右上角略過。"
        ),
        TOEICReadingTutorialStep(
            id: 2,
            title: "Part 5 單句文法填空 (30 題)",
            subtitle: "破除文法盲點，30 秒極速秒殺題幹！",
            icon: "text.badge.checkmark",
            iconColor: .blue,
            bullets: [
                "題型焦點：詞性判斷（名詞/形容詞/副詞）、動詞時態、主謂一致、連接詞與介系詞辨析。",
                "解題秘訣：先看空格前後詞性關係，不用整句讀完即可快速鎖定正確選項。",
                "收錄 Q101 ~ Q130 高頻核心單字與必考文法結構。"
            ],
            tipText: "⚡ 策略：辨別詞性後刪除干擾項，可大幅節省後續長文閱讀時間！"
        ),
        TOEICReadingTutorialStep(
            id: 3,
            title: "Part 6 短文填空 (16 題)",
            subtitle: "段落上下文連貫與關鍵句子插入題！",
            icon: "doc.text.fill",
            iconColor: .indigo,
            bullets: [
                "結構特色：4 篇商務文章，每篇固定綁定 4 道題目（共 16 題，Q131 ~ Q146）。",
                "核心題型：每篇文章恰好包含 1 道「完整句子插入題」，考驗上下文脈絡邏輯。",
                "其餘題目涵蓋轉折詞（However/Therefore）、商務專有名詞及代名詞指代。"
            ],
            tipText: "🎯 秘訣：句子插入題先抓代名詞與連接詞線索，閱讀前後句確認邏輯通順！"
        ),
        TOEICReadingTutorialStep(
            id: 4,
            title: "Part 7 長篇篇章閱讀 (54 題)",
            subtitle: "單篇、雙篇與三篇題組跨文件對照訓練！",
            icon: "newspaper.fill",
            iconColor: .teal,
            bullets: [
                "題組結構：涵蓋單篇短文、雙篇對照、三篇多元文件題組（Q147 ~ Q200）。",
                "常見體裁：商務電子郵件、會議議程、客戶回饋表、發票收據與公告。",
                "高分關鍵：跨文件交叉資訊檢索，迅速比對日期、金額與人名關聯。"
            ],
            tipText: "🔍 訣竅：先掃讀題目關鍵字，再回文章精準定位段落，避免無效通讀！"
        ),
        TOEICReadingTutorialStep(
            id: 5,
            title: "雙模式：學習模式 vs. 測驗模式",
            subtitle: "依個人學習節奏自由切換最佳訓練型態！",
            icon: "slider.horizontal.3",
            iconColor: .purple,
            bullets: [
                "學習模式（預設）：每答一題立即顯示對錯、中文翻譯與詳細考點解析，鸚鵡教練即時反饋。",
                "測驗模式：模擬真實考場無干擾情境，答題時不透露答案，答完全部後點擊「交卷結算」。",
                "各 Part 獨立記憶你的模式偏好，隨時無縫切換。"
            ],
            tipText: "📱 隨心切換：平常練習用「學習模式」吸收考點，考前衝刺用「測驗模式」檢驗實力！"
        ),
        TOEICReadingTutorialStep(
            id: 6,
            title: "查看中文翻譯、詳解與錯題紀錄",
            subtitle: "全方位深入研讀，不再錯在同一個陷阱！",
            icon: "character.book.closed.fill",
            iconColor: .green,
            bullets: [
                "中文翻譯：提供道地流暢的中文商務對照翻譯，理解長難句文意。",
                "選項解析：不僅解析正確答案，更詳細說明其餘 3 個錯誤選項的干擾原因。",
                "學習紀錄中心：每次作答自動統計累計答對率，可隨時重溫錯題深入檢討。"
            ],
            tipText: "📊 數據追蹤：錯題自動標記，隨時查看歷史掌握度，針對弱點加強！"
        ),
        TOEICReadingTutorialStep(
            id: 7,
            title: "試做 1 題・分享即可永久解鎖全題庫",
            subtitle: "完成分享操作後，本機永久暢讀全部 100 題！",
            icon: "square.and.arrow.up.circle.fill",
            iconColor: .purple,
            bullets: [
                "免費試做 1 題體驗：首次進入可自由作答 1 題全真閱讀題幹。",
                "分享好友永久解鎖：完成分享操作後，本機永久解鎖 Part 5、6、7 全部題庫。",
                "PRO 會員直接解鎖：升級 PRO 直接解鎖完整閱讀題庫，無需分享即可無限暢練。"
            ],
            tipText: "💡 提示：導讀完全免費，不扣除額度，完成分享後永久不設每日題數限制！"
        )
    ]
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Top Mascot Banner
                PurpleParrotCompanionView(
                    context: .welcomeTutorial,
                    customSpeech: "掌握這 7 大技巧，你的多益閱讀一定能大幅進步！"
                )
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
                
                // Step Carousel / Pager
                TabView(selection: $currentStepIndex) {
                    ForEach(0..<steps.count, id: \.self) { index in
                        stepCard(step: steps[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
                
                // Bottom Action Buttons
                bottomBar
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .padding(.top, 8)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("TOEIC 閱讀功能導讀")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("略過") {
                        completeTutorial()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
                }
            }
        }
    }
    
    // MARK: - Step Card
    
    private func stepCard(step: TOEICReadingTutorialStep) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header with Icon
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(step.iconColor.opacity(0.12))
                            .frame(width: 48, height: 48)
                        Image(systemName: step.icon)
                            .font(.system(size: 24))
                            .foregroundColor(step.iconColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.primary)
                        Text(step.subtitle)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
                
                Divider()
                
                // Bullets
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(step.bullets, id: \.self) { bullet in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(step.iconColor)
                                .padding(.top, 2)
                            Text(bullet)
                                .font(.system(size: 14))
                                .foregroundColor(.primary)
                                .lineSpacing(3)
                        }
                    }
                }
                
                // Tip Box
                if let tip = step.tipText {
                    Text(tip)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(step.iconColor)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(step.iconColor.opacity(0.08))
                        )
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
            )
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
    }
    
    // MARK: - Bottom Bar
    
    private var bottomBar: some View {
        HStack(spacing: 14) {
            if currentStepIndex > 0 {
                Button(action: {
                    withAnimation {
                        currentStepIndex -= 1
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("上一步")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(Color(.tertiarySystemFill))
                    .cornerRadius(12)
                }
            }
            
            Button(action: {
                if currentStepIndex < steps.count - 1 {
                    withAnimation {
                        currentStepIndex += 1
                    }
                } else {
                    completeTutorial()
                }
            }) {
                HStack(spacing: 6) {
                    Text(currentStepIndex < steps.count - 1 ? "下一步" : "完成導讀，開始練習！")
                        .font(.system(size: 15, weight: .bold))
                    if currentStepIndex < steps.count - 1 {
                        Image(systemName: "chevron.right")
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing)
                )
                .cornerRadius(14)
                .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
            }
        }
    }
    
    private func completeTutorial() {
        UserDefaults.standard.set(true, forKey: Self.tutorialCompletedKey)
        dismiss()
    }
}
