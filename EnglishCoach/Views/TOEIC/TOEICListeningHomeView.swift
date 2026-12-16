import SwiftUI

public struct TOEICListeningHomeView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var usageManager = TOEICListeningUsageManager.shared
    @StateObject private var adManager = AdManager.shared
    
    @State private var selectedPart: TOEICListeningPart = .part1
    @State private var selectedMaterial: TOEICListeningMaterial? = nil
    @State private var showPaywall: Bool = false
    @State private var showRewardedAdOffer: Bool = false
    @State private var isClaimingReward: Bool = false
    @State private var alertMessage: String? = nil
    @State private var showAlert: Bool = false
    
    private let bank = TOEICListeningBank.shared
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header Banner
                    headerBanner
                    
                    // Phase 15: Centralized 2026 年 12 月版本 & Continuous Update Badge
                    TOEICVersionHeaderBadgeView()
                    
                    // Daily Quota & Rewarded Ad Banner
                    quotaBanner
                    
                    // Part 1 ~ Part 4 Segmented Selector
                    partSelectorSection
                    
                    // Material List for Selected Part
                    materialListSection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("英文聽力練習")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        dismiss()
                    }
                    .accessibilityLabel("關閉頁面")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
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
                        .accessibilityLabel("升級 PRO 會員")
                    }
                }
            }
            .sheet(item: $selectedMaterial) { material in
                TOEICListeningDetailView(material: material)
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .general)
            }
            .confirmationDialog("今日聽力額度已用完", isPresented: $showRewardedAdOffer, titleVisibility: .visible) {
                if usageManager.canClaimRewardedAd() {
                    Button("觀看廣告免費解鎖 1 段教材") {
                        handleRewardedAdWatch()
                    }
                }
                Button("升級 PRO 解鎖全題庫無限暢聽") {
                    showPaywall = true
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("一般用戶每日享有 1 段免費教材。您可以觀看一則簡短廣告解鎖額外教材，或加入 PRO 享受無限暢聽。")
            }
            .alert("提示", isPresented: $showAlert) {
                Button("確定", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
            .onAppear {
                usageManager.checkAndResetDailyIfNeeded()
                if !premiumManager.isPremium && !adManager.isRewardedAdReady {
                    adManager.loadRewardedAd()
                }
            }
        }
    }
    
    // MARK: - Header Banner
    
    private var headerBanner: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 56, height: 56)
                Image(systemName: "headphones")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("英文聽力練習")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                Text("全四大題型・純聽力精進・逐句對照")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.85))
            }
            
            Spacer()
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.purple, Color.indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .shadow(color: Color.purple.opacity(0.25), radius: 8, x: 0, y: 4)
    }
    
    // MARK: - Quota & Ad Banner
    
    private var quotaBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: premiumManager.isPremium ? "crown.fill" : "sparkles")
                .foregroundColor(premiumManager.isPremium ? .orange : .purple)
                .font(.system(size: 18))
            
            VStack(alignment: .leading, spacing: 2) {
                if premiumManager.isPremium {
                    Text("PRO 尊榮會員")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                    Text("享有全題庫無限暢聽，不受每日額度限制")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                } else {
                    HStack(spacing: 4) {
                        Text("今日剩餘額度：\(usageManager.totalRemainingQuota) 段教材")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                        if usageManager.bonusQuota > 0 {
                            Text("(含獎勵 \(usageManager.bonusQuota))")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.purple)
                        }
                    }
                    Text("每日免費 1 段・觀看廣告解鎖額外 +1 段")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if !premiumManager.isPremium {
                Button(action: {
                    handleRewardedAdWatch()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 12))
                        Text(usageManager.canClaimRewardedAd() ? "解鎖 +1" : "今日已滿")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(usageManager.canClaimRewardedAd() ? .purple : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(usageManager.canClaimRewardedAd() ? Color.purple.opacity(0.12) : Color.secondary.opacity(0.1))
                    .cornerRadius(10)
                }
                .disabled(!usageManager.canClaimRewardedAd() || isClaimingReward)
                .accessibilityLabel("觀看廣告解鎖教材")
                .accessibilityHint(usageManager.canClaimRewardedAd() ? "觀看廣告獲得 1 段聽力額度" : "今日廣告獎勵已達上限")
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
    }
    
    // MARK: - Rewarded Ad Handling
    
    private func handleRewardedAdWatch() {
        guard usageManager.canClaimRewardedAd() else {
            alertMessage = "今日獎勵已達上限，或今日已在其他功能領取過獎勵。"
            showAlert = true
            return
        }
        
        guard adManager.isRewardedAdReady else {
            adManager.loadRewardedAd()
            alertMessage = "廣告載入中，請稍候重試。"
            showAlert = true
            return
        }
        
        isClaimingReward = true
        var didEarnReward = false
        
        adManager.showRewardedAd(from: nil, onRewardEarned: { sessionID in
            let success = usageManager.grantBonusListeningMaterial(sessionID: sessionID)
            if success {
                didEarnReward = true
                alertMessage = "🎉 已成功解鎖額外 1 段聽力教材！"
                showAlert = true
            } else {
                alertMessage = "獎勵領取失敗或今日獎勵已達上限。"
                showAlert = true
            }
        }, onDismissed: {
            isClaimingReward = false
            if !didEarnReward && alertMessage == nil {
                alertMessage = "未能完成廣告觀看，無法獲得額外額度。"
                showAlert = true
            }
        })
    }
    
    // MARK: - Part Selector
    
    private var partSelectorSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(TOEICListeningPart.allCases) { part in
                    let isSelected = selectedPart == part
                    let count = bank.count(for: part)
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedPart = part
                        }
                    }) {
                        VStack(spacing: 4) {
                            Text(part.shortTitle)
                                .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                            Text("\(count) 段")
                                .font(.system(size: 11))
                        }
                        .foregroundColor(isSelected ? .white : .primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(isSelected ? Color.purple : Color(.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .shadow(color: isSelected ? Color.purple.opacity(0.2) : Color.clear, radius: 4, x: 0, y: 2)
                    }
                    .accessibilityLabel("\(part.title)，共 \(count) 段教材")
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
            }
            
            // Subtitle Description
            HStack {
                Label(selectedPart.subtitle, systemImage: selectedPart.iconName)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                Spacer()
            }
            .padding(.horizontal, 4)
        }
    }
    
    // MARK: - Material List Section
    
    private var materialListSection: some View {
        let materials = bank.getMaterials(for: selectedPart)
        return VStack(spacing: 12) {
            HStack {
                Text("\(selectedPart.title) 教材清單")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.primary)
                Spacer()
                Text("共 \(materials.count) 段")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            
            ForEach(materials) { material in
                materialCard(material: material)
            }
        }
    }
    
    private func materialCard(material: TOEICListeningMaterial) -> some View {
        let isUnlocked = usageManager.isMaterialUnlocked(material.id)
        let canAccess = usageManager.canAccess(materialId: material.id)
        
        return Button(action: {
            handleMaterialSelection(material)
        }) {
            HStack(spacing: 14) {
                // Image or Icon
                if material.part == .part1, let imgName = material.imageName {
                    if let uiImage = UIImage(named: imgName) ?? UIImage(named: imgName, in: Bundle.main, compatibleWith: nil) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 72)
                            .cornerRadius(12)
                            .clipped()
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.purple.opacity(0.12))
                                .frame(width: 72, height: 72)
                            Image(systemName: "photo")
                                .font(.system(size: 22))
                                .foregroundColor(.purple)
                        }
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.12))
                            .frame(width: 52, height: 52)
                        Image(systemName: material.part.iconName)
                            .font(.system(size: 20))
                            .foregroundColor(.purple)
                    }
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(material.title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        // Unlock / Lock Indicator Badge
                        if premiumManager.isPremium {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundColor(.green)
                        } else if isUnlocked {
                            Text("已解鎖")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.green)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.12))
                                .cornerRadius(6)
                        } else if !canAccess {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack(spacing: 8) {
                        Text(material.topic)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.purple)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(6)
                        
                        Text("\(material.sentences.count) 句")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel("\(material.title)，\(material.topic)，共 \(material.sentences.count) 句\(isUnlocked ? "，已解鎖" : (canAccess ? "，可解鎖" : "，未解鎖"))")
    }
    
    private func handleMaterialSelection(_ material: TOEICListeningMaterial) {
        if usageManager.canAccess(materialId: material.id) {
            let success = usageManager.unlockMaterial(materialId: material.id)
            if success {
                selectedMaterial = material
            }
        } else {
            // Quota exhausted and not yet unlocked
            if usageManager.canClaimRewardedAd() {
                showRewardedAdOffer = true
            } else {
                showPaywall = true
            }
        }
    }
}

