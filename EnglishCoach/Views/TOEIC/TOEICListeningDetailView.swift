import SwiftUI

public struct TOEICListeningDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var audioPlayer = TOEICListeningAudioPlayer.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var usageManager = TOEICListeningUsageManager.shared
    
    @State private var material: TOEICListeningMaterial
    @State private var showTranslation: Bool = false
    @State private var showQuotaAlert: Bool = false
    @State private var showPaywall: Bool = false
    
    private let bank = TOEICListeningBank.shared
    
    public init(material: TOEICListeningMaterial) {
        _material = State(initialValue: material)
    }
    
    private var allMaterialsInPart: [TOEICListeningMaterial] {
        bank.getMaterials(for: material.part)
    }
    
    private var currentMaterialIndex: Int {
        allMaterialsInPart.firstIndex(where: { $0.id == material.id }) ?? 0
    }
    
    private var hasPreviousMaterial: Bool {
        currentMaterialIndex > 0
    }
    
    private var hasNextMaterial: Bool {
        currentMaterialIndex + 1 < allMaterialsInPart.count
    }
    
    public var body: some View {
        NavigationView {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(spacing: 20) {
                        // Header Tag Bar & Navigation Counter
                        headerMetaBar
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                        
                        // Part 1 Picture Presentation Card
                        if material.part == .part1, let imgName = material.imageName {
                            part1ImageCard(imageName: imgName)
                        }
                        
                        // Audio Player Controller
                        audioControlCard
                            .padding(.horizontal, 20)
                        
                        // Sentences & Transcript Section
                        sentencesSection(scrollProxy: scrollProxy)
                            .padding(.horizontal, 20)
                        
                        // Traditional Chinese Translation Section (Collapsible / Auto-revealed)
                        translationCard
                            .padding(.horizontal, 20)
                        
                        // Key Clue / Learning Strategy
                        if let clue = material.keyClue, !clue.isEmpty {
                            clueCard(clue: clue)
                                .padding(.horizontal, 20)
                        }
                        
                        // Gentle PRO Recommendation Card (Listening Training Unit Completed)
                        GentleProRecommendationCard(
                            unit: .listeningTraining,
                            onExplorePro: {
                                showPaywall = true
                            }
                        )
                        .padding(.horizontal, 20)
                    }
                    .padding(.vertical, 16)
                }
                .background(Color(.systemGroupedBackground))
                .onChange(of: audioPlayer.activeSentenceIndex) { newIndex in
                    guard audioPlayer.isPlaying else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        scrollProxy.scrollTo("sentence_\(newIndex)", anchor: .center)
                    }
                }
            }
            .navigationTitle(material.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        audioPlayer.stop()
                        dismiss()
                    }
                    .accessibilityLabel("關閉頁面")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            showTranslation.toggle()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: showTranslation ? "eye.slash.fill" : "eye.fill")
                                .font(.system(size: 13))
                            Text(showTranslation ? "隱藏翻譯" : "中文翻譯")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(.purple)
                    }
                    .accessibilityLabel(showTranslation ? "隱藏中文翻譯" : "顯示中文翻譯")
                    .accessibilityHint("切換逐句翻譯與全篇中文翻譯顯示")
                }
            }
            .alert("今日免費聽力額度已用完", isPresented: $showQuotaAlert) {
                Button("升級 PRO 解鎖全題庫") {
                    showPaywall = true
                }
                Button("確定", role: .cancel) {}
            } message: {
                Text("一般用戶每日享有 1 段免費教材。若欲學習更多教材，可返回主頁觀看廣告解鎖，或升級 PRO 會員享受無限聽力練習。")
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .general)
            }
            .onAppear {
                setupPlayerForCurrentMaterial()
            }
            .onDisappear {
                audioPlayer.stop()
            }
        }
    }
    
    // MARK: - Setup & Events
    
    private func setupPlayerForCurrentMaterial() {
        if audioPlayer.currentMaterial?.id != material.id {
            audioPlayer.play(material: material, startIndex: 0)
        }
        
        // Connect auto-reveal translation callback upon completion
        audioPlayer.onMaterialFinished = { _ in
            withAnimation(.easeInOut(duration: 0.35)) {
                self.showTranslation = true
            }
        }
    }
    
    private func switchToMaterial(_ newMat: TOEICListeningMaterial) {
        if usageManager.canAccess(materialId: newMat.id) {
            let success = usageManager.unlockMaterial(materialId: newMat.id)
            if success {
                audioPlayer.stop()
                self.material = newMat
                self.showTranslation = false
                audioPlayer.play(material: newMat, startIndex: 0)
            }
        } else {
            audioPlayer.pause()
            showQuotaAlert = true
        }
    }
    
    // MARK: - Header Meta Bar
    
    private var headerMetaBar: some View {
        HStack {
            Label(material.part.title, systemImage: material.part.iconName)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.purple)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.purple.opacity(0.12))
                .clipShape(Capsule())
            
            Spacer()
            
            // Index Indicator (e.g. 第 3 / 25 段)
            Text("第 \(currentMaterialIndex + 1) / \(allMaterialsInPart.count) 段")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(8)
        }
    }
    
    // MARK: - Part 1 Picture Presentation Card
    
    @ViewBuilder
    private func part1ImageCard(imageName: String) -> some View {
        VStack(spacing: 8) {
            if let uiImage = UIImage(named: imageName) ?? UIImage(named: imageName, in: Bundle.main, compatibleWith: nil) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: 250)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.purple.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: [Color.purple.opacity(0.12), Color.blue.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 200)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.purple.opacity(0.2), lineWidth: 1)
                        )
                    
                    VStack(spacing: 8) {
                        Image(systemName: "photo.artframe")
                            .font(.system(size: 40))
                            .foregroundColor(.purple)
                        
                        Text(material.topic)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Text("【照片描述場景】請仔細觀察圖片細節並聆聽描述")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 16)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Audio Control Card
    
    private var audioControlCard: some View {
        VStack(spacing: 14) {
            // Title & Status
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(material.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 6) {
                        Text(statusDescription)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(audioPlayer.isPlaying ? .purple : .secondary)
                        
                        Text("•")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        
                        Text(audioPlayer.preferredVoiceLanguage == "en-GB" ? "英式發音" : "美式英語 (en-US)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                
                // Audio Status Badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(audioPlayer.isPlaying ? Color.green : Color.secondary.opacity(0.4))
                        .frame(width: 8, height: 8)
                    Text(audioPlayer.status.rawValue)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
            
            Divider()
            
            // Playback Buttons Bar: Previous, Replay, Play/Pause, Next
            HStack(spacing: 14) {
                // Previous Material Button
                Button(action: {
                    if hasPreviousMaterial {
                        switchToMaterial(allMaterialsInPart[currentMaterialIndex - 1])
                    }
                }) {
                    Image(systemName: "chevron.left.to.line")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(hasPreviousMaterial ? .purple : .secondary.opacity(0.3))
                        .frame(width: 38, height: 38)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Circle())
                }
                .disabled(!hasPreviousMaterial)
                .accessibilityLabel("上一段教材")
                .accessibilityHint(hasPreviousMaterial ? "切換至第 \(currentMaterialIndex) 段教材" : "目前已是第一段")
                
                // Replay from beginning
                Button(action: {
                    audioPlayer.replay()
                }) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.purple)
                        .frame(width: 38, height: 38)
                        .background(Color.purple.opacity(0.1))
                        .clipShape(Circle())
                }
                .accessibilityLabel("從頭重播")
                .accessibilityHint("從第一句重新播放聽力")
                
                // Play / Pause Main Button
                Button(action: {
                    audioPlayer.togglePlayPause()
                }) {
                    Image(systemName: audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                        .frame(width: 52, height: 52)
                        .background(
                            LinearGradient(
                                colors: [Color.purple, Color.indigo],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Circle())
                        .shadow(color: Color.purple.opacity(0.35), radius: 6, x: 0, y: 3)
                }
                .accessibilityLabel(audioPlayer.isPlaying ? "暫停播放" : "播放聽力")
                .accessibilityHint("切換播放或暫停聽力")
                
                // Next Material Button
                Button(action: {
                    if hasNextMaterial {
                        switchToMaterial(allMaterialsInPart[currentMaterialIndex + 1])
                    }
                }) {
                    Image(systemName: "chevron.right.to.line")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(hasNextMaterial ? .purple : .secondary.opacity(0.3))
                        .frame(width: 38, height: 38)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Circle())
                }
                .disabled(!hasNextMaterial)
                .accessibilityLabel("下一段教材")
                .accessibilityHint(hasNextMaterial ? "切換至第 \(currentMaterialIndex + 2) 段教材" : "目前已是最後一段")
                
                Spacer()
                
                // 5-Level Speed Selector
                HStack(spacing: 3) {
                    ForEach([0.5, 0.75, 1.0, 1.25, 1.5], id: \.self) { speed in
                        let isSelected = abs(audioPlayer.playbackSpeed - Float(speed)) < 0.01
                        Button(action: {
                            audioPlayer.setSpeed(Float(speed))
                        }) {
                            Text(String(format: "%.2gx", speed))
                                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .white : .primary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 5)
                                .background(isSelected ? Color.purple : Color(.secondarySystemBackground))
                                .cornerRadius(8)
                        }
                        .accessibilityLabel(String(format: "語速 %.2gx", speed))
                        .accessibilityHint("設定播放語速為 \(speed) 倍")
                        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
    }
    
    private var statusDescription: String {
        if audioPlayer.isPlaying {
            return "播放第 \(audioPlayer.activeSentenceIndex + 1)/\(material.sentences.count) 句"
        } else if audioPlayer.isPaused {
            return "已暫停於第 \(audioPlayer.activeSentenceIndex + 1) 句"
        } else if audioPlayer.hasFinishedCurrentMaterial {
            return "全段播放結束"
        } else {
            return "點擊播放聽力"
        }
    }
    
    // MARK: - Sentences Section
    
    private func sentencesSection(scrollProxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("英文逐字稿")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("點選句子即可單獨精聽")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            
            LazyVStack(spacing: 8) {
                ForEach(material.sentences) { sentence in
                    sentenceRow(sentence: sentence, scrollProxy: scrollProxy)
                }
            }
        }
    }
    
    private func sentenceRow(sentence: TOEICListeningSentence, scrollProxy: ScrollViewProxy) -> some View {
        let isCurrent = (audioPlayer.activeSentenceIndex == sentence.index) && (audioPlayer.isPlaying || audioPlayer.isPaused)
        return Button(action: {
            audioPlayer.playSentence(at: sentence.index)
            withAnimation(.easeInOut(duration: 0.35)) {
                scrollProxy.scrollTo("sentence_\(sentence.index)", anchor: .center)
            }
        }) {
            HStack(alignment: .top, spacing: 10) {
                if let speaker = sentence.speaker {
                    Text(speaker)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isCurrent ? .white : .purple)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(isCurrent ? Color.purple : Color.purple.opacity(0.12))
                        .cornerRadius(6)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(sentence.englishText)
                        .font(.system(size: 15, weight: isCurrent ? .semibold : .regular))
                        .foregroundColor(isCurrent ? .purple : .primary)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    if showTranslation {
                        Text(sentence.chineseTranslation)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                
                Spacer()
                
                Image(systemName: isCurrent ? "waveform" : "speaker.wave.2.fill")
                    .font(.system(size: 12))
                    .foregroundColor(isCurrent ? .purple : .secondary.opacity(0.3))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isCurrent ? Color.purple.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isCurrent ? Color.purple.opacity(0.4) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .id("sentence_\(sentence.index)")
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelForSentence(sentence, isCurrent: isCurrent))
        .accessibilityHint("點擊即可單獨精聽此句並接續播放")
        .accessibilityAddTraits(isCurrent ? [.isSelected] : [])
    }
    
    private func accessibilityLabelForSentence(_ sentence: TOEICListeningSentence, isCurrent: Bool) -> String {
        var label = ""
        if let speaker = sentence.speaker {
            label += "\(speaker)："
        }
        label += sentence.englishText
        if showTranslation {
            label += "。中文翻譯：\(sentence.chineseTranslation)"
        }
        if isCurrent {
            label += "。（目前正在播放）"
        }
        return label
    }
    
    // MARK: - Full Translation Card
    
    private var translationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showTranslation.toggle()
                }
            }) {
                HStack {
                    Image(systemName: "character.book.closed.fill")
                        .foregroundColor(.purple)
                    Text("繁體中文完整翻譯")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: showTranslation ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                }
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel(showTranslation ? "收合繁體中文完整翻譯" : "展開繁體中文完整翻譯")
            .accessibilityHint("切換下方完整繁體中文翻譯卡片")
            
            if showTranslation {
                Text(material.fullTranslation)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .lineSpacing(6)
                    .padding(.top, 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Clue Card
    
    private func clueCard(clue: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lightbulb.fill")
                .foregroundColor(.orange)
                .font(.system(size: 18))
            VStack(alignment: .leading, spacing: 4) {
                Text("聽力關鍵線索")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.primary)
                Text(clue)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.08))
        .cornerRadius(14)
    }
}
