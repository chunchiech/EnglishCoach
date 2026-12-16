import SwiftUI

public struct VoiceTranslationTutorialSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasSeenVoiceTutorial") private var hasSeenVoiceTutorial: Bool = false
    
    public var onStartPractice: (() -> Void)? = nil
    
    public init(onStartPractice: (() -> Void)? = nil) {
        self.onStartPractice = onStartPractice
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.indigo.opacity(0.18), Color.purple.opacity(0.18)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 64, height: 64)
                                Image(systemName: "waveform.and.mic")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.purple)
                            }
                            
                            Text("口語即時翻譯教學")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text("只需 5 個簡單步驟，輕鬆掌握雙向口說對話")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 16)
                        
                        // 5 Steps List
                        VStack(spacing: 12) {
                            stepRow(
                                stepNumber: 1,
                                icon: "arrow.left.arrow.right",
                                title: "確認說話語言",
                                detail: "在畫面上方切換「英文 ➔ 中文」或「中文 ➔ 英文」，選定您即將說出的語言。"
                            )
                            
                            stepRow(
                                stepNumber: 2,
                                icon: "mic.fill",
                                title: "點擊麥克風說話",
                                detail: "輕觸底部麥克風按鈕開始錄音，對著手機清楚說出完整的英文或中文句子。"
                            )
                            
                            stepRow(
                                stepNumber: 3,
                                icon: "waveform",
                                title: "等待辨識與翻譯",
                                detail: "說完後系統即時辨識語音內容，並迅速轉換為精準流暢的雙向翻譯結果。"
                            )
                            
                            stepRow(
                                stepNumber: 4,
                                icon: "speaker.wave.3.fill",
                                title: "聆聽發音與跟讀",
                                detail: "輕觸發音按鈕聆聽道地發音，您可以跟著再次說出句子，鞏固口語手感。"
                            )
                            
                            stepRow(
                                stepNumber: 5,
                                icon: "sparkles",
                                title: "掌握今日免費額度",
                                detail: "免費使用者每日享有 10 句完整體驗額度，頂部進度卡隨時掌握剩餘句數。"
                            )
                        }
                        .padding(.horizontal, 20)
                        
                        // Practice Example Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("🎯 立即跟讀示範句")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(.purple)
                                Spacer()
                                Button(action: {
                                    SoundPlayer.shared.speakSentence("Could I have a glass of water?")
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "speaker.wave.2.fill")
                                        Text("播放發音")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.purple)
                                    .clipShape(Capsule())
                                }
                            }
                            
                            Text("“Could I have a glass of water?”")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text("中文意思：我可以要一杯水嗎？")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                        .padding(16)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                        .padding(.horizontal, 20)
                        
                        // Action Buttons
                        VStack(spacing: 10) {
                            Button(action: {
                                hasSeenVoiceTutorial = true
                                dismiss()
                                onStartPractice?()
                            }) {
                                Text("開始練習 ➜")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        LinearGradient(
                                            colors: [.indigo, .purple],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .cornerRadius(14)
                                    .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
                            }
                            
                            Button(action: {
                                hasSeenVoiceTutorial = true
                                dismiss()
                            }) {
                                Text("跳過教學")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .padding(.vertical, 4)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") {
                        hasSeenVoiceTutorial = true
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.purple)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private func stepRow(stepNumber: Int, icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.purple)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("步驟 \(stepNumber)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.purple.opacity(0.15))
                        .foregroundColor(.purple)
                        .cornerRadius(4)
                    
                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(2)
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}
