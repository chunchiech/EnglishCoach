import SwiftUI

/// Privacy Disclosure and Consent Sheet for Speech Recognition and Apple Translation.
/// Fully conforms to App Store Review Guidelines 5.1.1(i) and 5.1.2(i).
public struct TranslationPrivacyConsentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var privacyManager = TranslationPrivacyManager.shared
    
    public var onConsentGranted: (() -> Void)? = nil
    public var onConsentDeclined: (() -> Void)? = nil
    
    public init(
        onConsentGranted: (() -> Void)? = nil,
        onConsentDeclined: (() -> Void)? = nil
    ) {
        self.onConsentGranted = onConsentGranted
        self.onConsentDeclined = onConsentDeclined
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Header Icon & Title
                            headerView
                            
                            // Core Disclosures
                            VStack(spacing: 14) {
                                disclosureCard(
                                    icon: "mic.fill",
                                    iconColor: .purple,
                                    title: "1. 麥克風與語音收集",
                                    description: "僅在您主動點擊麥克風按鈕時進行錄音，音訊僅用於即時辨識為文字，以提供中英雙向口說翻譯練習。"
                                )
                                
                                disclosureCard(
                                    icon: "cpu",
                                    iconColor: .blue,
                                    title: "2. 本機優先與 Apple 系統服務",
                                    description: "• 裝置本機優先：若您的設備已下載離線語言套件且支援本機辨識，運算將 100% 於裝置端神經引擎離線執行，資料不離開裝置。\n• Apple 伺服器備援：若離線模型尚未安裝或裝置不支援本機離線，語音與文字將經由 iOS 系統安全傳輸至 Apple 官方伺服器處理，受 Apple 隱私政策保護。\n• 透明原則：非所有情況皆保證離線，模型未安裝前可能連線 Apple 系統服務。"
                                )
                                
                                disclosureCard(
                                    icon: "checkmark.shield.fill",
                                    iconColor: .green,
                                    title: "3. 絕無第三方 AI 服務",
                                    description: "EnglishCoach 絕無將您的語音、文字或個人資料分享給任何第三方 AI 公司（如 OpenAI、Google Gemini、Anthropic、DeepL 等），亦無自建後端伺服器儲存您的對話。"
                                )
                                
                                disclosureCard(
                                    icon: "trash.circle.fill",
                                    iconColor: .orange,
                                    title: "4. 資料不留存與自主撤回",
                                    description: "語音辨識結束後即刻自記憶體釋放，本 App 不留存任何錄音檔案。您可隨時至「設定 > 隱私與資料管理」查看說明或撤回同意。撤回後將停止使用翻譯功能，但絕不影響多益單字學習與測驗。"
                                )
                            }
                            
                            // Privacy Policy Link
                            Link(destination: URL(string: "https://chunchiech.github.io/EnglishCoach/privacy-policy.html") ?? URL(string: "https://apple.com")!) {
                                HStack(spacing: 4) {
                                    Text("閱讀完整 EnglishCoach 隱私權政策")
                                        .font(.system(size: 13, weight: .medium))
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 11))
                                }
                                .foregroundColor(.purple)
                            }
                            .padding(.top, 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 20)
                    }
                    
                    // Bottom Action Buttons
                    actionButtonsSection
                }
            }
            .navigationTitle("隱私與資料處理說明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") {
                        handleDecline()
                    }
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.18), Color.blue.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                
                Image(systemName: "hand.raised.shield.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.purple)
            }
            
            Text("即時翻譯隱私與資料透明告知")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
            
            Text("EnglishCoach 重視您的隱私，在開始使用雙向口說翻譯前，請先瞭解資料處理邊界")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
        }
        .padding(.top, 4)
    }
    
    private func disclosureCard(
        icon: String,
        iconColor: Color,
        title: String,
        description: String
    ) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(iconColor)
                .frame(width: 26, alignment: .center)
                .padding(.top, 2)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
    }
    
    private var actionButtonsSection: some View {
        VStack(spacing: 10) {
            // Agree Button
            Button(action: handleAgree) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("同意並開始使用翻譯")
                }
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    LinearGradient(
                        colors: [.purple, Color(red: 0.45, green: 0.2, blue: 0.85)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(14)
                .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
            }
            
            // Decline Button
            Button(action: handleDecline) {
                Text("不同意（僅使用單字與測驗功能）")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(Color(.secondarySystemGroupedBackground).ignoresSafeArea(edges: .bottom))
        .overlay(
            Divider(),
            alignment: .top
        )
    }
    
    // MARK: - Actions
    
    private func handleAgree() {
        privacyManager.grantConsent()
        dismiss()
        onConsentGranted?()
    }
    
    private func handleDecline() {
        privacyManager.declineConsent()
        dismiss()
        onConsentDeclined?()
    }
}
