import SwiftUI

public struct PersonalSavedWordsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var soundPlayer = SoundPlayer.shared
    
    @State private var allSavedWords: [UserSavedWord] = []
    @State private var dueSavedWords: [UserSavedWord] = []
    @State private var searchText: String = ""
    @State private var selectedTab: TabFilter = .all
    
    // Review session states
    @State private var isReviewActive: Bool = false
    @State private var reviewIndex: Int = 0
    @State private var isCardFlipped: Bool = false
    @State private var reviewedCountInSession: Int = 0
    
    // Modals
    @State private var selectedWordDetail: UserSavedWord? = nil
    @State private var showManualAddSheet: Bool = false
    @State private var manualWordInput: String = ""
    @State private var manualSentenceInput: String = ""
    @State private var copyToastMessage: String? = nil
    
    public enum TabFilter: String, CaseIterable {
        case all = "全部收藏"
        case due = "待複習"
    }
    
    public init() {}
    
    private var filteredWords: [UserSavedWord] {
        let baseList = (selectedTab == .due) ? dueSavedWords : allSavedWords
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return baseList }
        return baseList.filter {
            $0.word.localizedCaseInsensitiveContains(trimmed) ||
            $0.translation.localizedCaseInsensitiveContains(trimmed) ||
            $0.sourceSentence.localizedCaseInsensitiveContains(trimmed)
        }
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if isReviewActive {
                    flashcardReviewView
                } else {
                    mainListView
                }
                
                if let toast = copyToastMessage {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.85))
                            .cornerRadius(20)
                            .shadow(radius: 6)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                            .padding(.bottom, 24)
                    }
                    .animation(.easeInOut(duration: 0.3), value: copyToastMessage)
                }
            }
            .navigationTitle(isReviewActive ? "收藏單字複習" : "個人單字收藏")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if isReviewActive {
                        Button("結束複習") {
                            isReviewActive = false
                            loadWords()
                        }
                    } else {
                        Button("關閉") { dismiss() }
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !isReviewActive {
                        Button(action: { showManualAddSheet = true }) {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(item: $selectedWordDetail) { word in
                savedWordDetailSheet(word: word)
            }
            .sheet(isPresented: $showManualAddSheet) {
                manualAddWordSheet
            }
            .onAppear {
                loadWords()
            }
        }
    }
    
    // MARK: - Main List View
    
    private var mainListView: some View {
        VStack(spacing: 0) {
            // Search Bar
            searchBar
            
            // Filter Picker
            Picker("篩選", selection: $selectedTab) {
                Text("全部收藏 (\(allSavedWords.count))").tag(TabFilter.all)
                Text("待複習 (\(dueSavedWords.count))").tag(TabFilter.due)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            
            // Due Banner if due words available
            if !dueSavedWords.isEmpty && selectedTab == .all {
                dueBanner
            }
            
            if filteredWords.isEmpty {
                emptyStateView
            } else {
                List {
                    ForEach(filteredWords) { item in
                        savedWordRow(item: item)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedWordDetail = item
                            }
                    }
                    .onDelete(perform: deleteItems)
                }
                .listStyle(InsetGroupedListStyle())
            }
        }
    }
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("搜尋單字、釋義或例句...", text: $searchText)
                .font(.system(size: 15))
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }
    
    private var dueBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: "clock.badge.exclamationmark.fill")
                    .foregroundColor(.orange)
                    .font(.system(size: 16))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("今日有 \(dueSavedWords.count) 個收藏單字到期")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.primary)
                Text("依 SM-2 間隔演算法進行複習以強化記憶")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button("開始複習") {
                startReviewSession()
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.orange)
            .cornerRadius(10)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
    }
    
    private func savedWordRow(item: UserSavedWord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(item.word)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if item.isToeicWord {
                    Text("TOEIC")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(4)
                } else {
                    Text("自訂收藏")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                }
                
                Spacer()
                
                Button(action: { soundPlayer.speakWord(item.word) }) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.purple)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
            
            if !item.phonetic.isEmpty {
                Text(item.phonetic)
                    .font(.system(size: 12, design: .serif))
                    .foregroundColor(.purple)
            }
            
            Text(item.translation.isEmpty ? "（暫無官方詞典釋義，依上下文記憶）" : item.translation)
                .font(.system(size: 13))
                .foregroundColor(item.translation.isEmpty ? .secondary : .primary)
                .lineLimit(1)
            
            if !item.sourceSentence.isEmpty {
                Text("來源：「\(item.sourceSentence)」")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            HStack(spacing: 8) {
                Text("下次複習：\(item.nextReviewDate)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(item.nextReviewDate <= DatabaseManager.shared.getTodayDateStringPublic() ? .orange : .secondary)
                Text("• 複習次數：\(item.repetitionCount)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "bookmark.slash")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text(selectedTab == .due ? "今日尚無待複習的收藏單字" : "目前尚無收藏的單字")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text("您可以在「照片截圖翻譯」中點擊任何單字加入收藏，或點擊右上角「+」手動收藏。")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }
    
    // MARK: - Flashcard Review View
    
    private var flashcardReviewView: some View {
        VStack(spacing: 20) {
            if reviewIndex < dueSavedWords.count {
                let currentWord = dueSavedWords[reviewIndex]
                
                // Progress Counter
                HStack {
                    Text("複習進度：\(reviewIndex + 1) / \(dueSavedWords.count)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("SM-2 獨立排程")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.purple)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                
                // Flashcard Box
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(.secondarySystemGroupedBackground))
                        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
                    
                    VStack(spacing: 18) {
                        // Word & Audio
                        HStack {
                            Spacer()
                            Button(action: { soundPlayer.speakWord(currentWord.word) }) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.purple)
                                    .padding(10)
                                    .background(Color.purple.opacity(0.1))
                                    .clipShape(Circle())
                            }
                        }
                        
                        Text(currentWord.word)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        if !currentWord.phonetic.isEmpty {
                            Text(currentWord.phonetic)
                                .font(.system(size: 16, design: .serif))
                                .foregroundColor(.purple)
                        }
                        
                        if !isCardFlipped {
                            // Front Context Hint
                            VStack(spacing: 8) {
                                if !currentWord.sourceSentence.isEmpty {
                                    Text("來源上下文：")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.secondary)
                                    Text("“\(currentWord.sourceSentence)”")
                                        .font(.system(size: 13))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }
                                
                                Text("點擊卡片翻面看釋義 ↺")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.purple)
                                    .padding(.top, 12)
                            }
                            .padding(.top, 10)
                        } else {
                            // Back Explanation
                            VStack(spacing: 12) {
                                Divider()
                                
                                Text(currentWord.translation.isEmpty ? "（暫無官方詞典釋義，請依上下文理解）" : currentWord.translation)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                    .multilineTextAlignment(.center)
                                
                                if !currentWord.sourceTranslation.isEmpty {
                                    Text("句子釋義：\(currentWord.sourceTranslation)")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }
                                
                                HStack(spacing: 12) {
                                    Text("難度係數 EF: \(String(format: "%.2f", currentWord.easinessFactor))")
                                    Text("間隔: \(currentWord.intervalDays) 天")
                                }
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .padding(.top, 6)
                            }
                            .transition(.opacity)
                        }
                    }
                    .padding(24)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 320)
                .padding(.horizontal, 24)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring()) {
                        isCardFlipped.toggle()
                    }
                }
                
                Spacer()
                
                // Review Action Buttons
                if isCardFlipped {
                    HStack(spacing: 16) {
                        Button(action: { handleAnswer(isCorrect: false) }) {
                            HStack {
                                Image(systemName: "xmark")
                                Text("忘記了 / 答錯")
                            }
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.85))
                            .cornerRadius(16)
                        }
                        
                        Button(action: { handleAnswer(isCorrect: true) }) {
                            HStack {
                                Image(systemName: "checkmark")
                                Text("記住了 / 答對")
                            }
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green)
                            .cornerRadius(16)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                } else {
                    Button(action: {
                        withAnimation(.spring()) {
                            isCardFlipped = true
                        }
                    }) {
                        Text("查看釋義與答案")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.purple)
                            .cornerRadius(16)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            } else {
                // Review Session Completed
                VStack(spacing: 20) {
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.system(size: 56))
                        .foregroundColor(.purple)
                    Text("🎉 今日個人收藏複習完成！")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("共複習了 \(reviewedCountInSession) 個單字，下次複習日期已依 SM-2 演算法更新。")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Spacer()
                    Button("返回收藏清單") {
                        isReviewActive = false
                        loadWords()
                    }
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.purple)
                    .cornerRadius(16)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
    }
    
    // MARK: - Word Detail Sheet
    
    @ViewBuilder
    private func savedWordDetailSheet(word: UserSavedWord) -> some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(word.word)
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                            if !word.phonetic.isEmpty {
                                Text(word.phonetic)
                                    .font(.system(size: 15, design: .serif))
                                    .foregroundColor(.purple)
                            }
                        }
                        Spacer()
                        Button(action: { soundPlayer.speakWord(word.word) }) {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.purple)
                                .padding(10)
                                .background(Color.purple.opacity(0.1))
                                .clipShape(Circle())
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("中文釋義")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.secondary)
                        Text(word.translation.isEmpty ? "（暫無官方詞典釋義，依來源句子理解）" : word.translation)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    
                    if !word.sourceSentence.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("來源上下文句子")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.secondary)
                            Text(word.sourceSentence)
                                .font(.system(size: 14))
                                .foregroundColor(.primary)
                            if !word.sourceTranslation.isEmpty {
                                Text("句子翻譯：\(word.sourceTranslation)")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(14)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SM-2 智慧複習狀態")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.secondary)
                        HStack {
                            Text("下次複習：\(word.nextReviewDate)")
                            Spacer()
                            Text("複習次數：\(word.repetitionCount)")
                        }
                        .font(.system(size: 13))
                        HStack {
                            Text("正確：\(word.correctCount) 次")
                            Spacer()
                            Text("錯誤：\(word.wrongCount) 次")
                        }
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    
                    Button(role: .destructive, action: {
                        DatabaseManager.shared.removeUserSavedWord(id: word.id)
                        selectedWordDetail = nil
                        loadWords()
                    }) {
                        HStack {
                            Image(systemName: "trash")
                            Text("取消收藏（從個人字庫移除）")
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .padding(.top, 10)
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("單字詳情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { selectedWordDetail = nil }
                }
            }
        }
    }
    
    // MARK: - Manual Add Sheet
    
    private var manualAddWordSheet: some View {
        NavigationView {
            Form {
                Section(header: Text("英文單字")) {
                    TextField("輸入欲收藏的英文單字（如 ubiquitous）", text: $manualWordInput)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                
                Section(header: Text("來源句子或筆記 (選填)")) {
                    TextField("輸入上下文句子...", text: $manualSentenceInput)
                }
                
                Section(footer: Text("加入後系統將為該單字建立獨立的 SM-2 間隔重複學習排程，不影響 TOEIC 原始題庫。")) {
                    Button("加入個人收藏") {
                        let trimmed = manualWordInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        
                        // Check if it's a known TOEIC word to enrich phonetic & translation automatically
                        let allWords = DatabaseManager.shared.getAllWords()
                        let match = allWords.first { $0.word.lowercased() == trimmed.lowercased() }
                        
                        DatabaseManager.shared.saveUserWord(
                            word: trimmed,
                            phonetic: match?.phonetic ?? "",
                            translation: match?.translation ?? "",
                            sourceSentence: manualSentenceInput,
                            sourceTranslation: "",
                            toeicWordId: match?.id,
                            isToeicWord: match != nil
                        )
                        
                        manualWordInput = ""
                        manualSentenceInput = ""
                        showManualAddSheet = false
                        loadWords()
                    }
                    .disabled(manualWordInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("手動收藏單字")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { showManualAddSheet = false }
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func loadWords() {
        allSavedWords = DatabaseManager.shared.getAllSavedWords()
        dueSavedWords = DatabaseManager.shared.getSavedWordsDueForReview()
    }
    
    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            let item = filteredWords[index]
            DatabaseManager.shared.removeUserSavedWord(id: item.id)
        }
        loadWords()
    }
    
    private func startReviewSession() {
        dueSavedWords = DatabaseManager.shared.getSavedWordsDueForReview()
        guard !dueSavedWords.isEmpty else { return }
        reviewIndex = 0
        reviewedCountInSession = 0
        isCardFlipped = false
        isReviewActive = true
    }
    
    private func handleAnswer(isCorrect: Bool) {
        guard reviewIndex < dueSavedWords.count else { return }
        let currentWord = dueSavedWords[reviewIndex]
        
        // Update SM-2 (100% isolated to user_saved_words table!)
        if let updated = DatabaseManager.shared.updateUserSavedWordSM2(savedWordId: currentWord.id, isCorrect: isCorrect) {
            copyToastMessage = isCorrect ? "記住了！下次複習：\(updated.nextReviewDate)" : "已排入明日加強複習"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                copyToastMessage = nil
            }
        }
        
        reviewedCountInSession += 1
        isCardFlipped = false
        reviewIndex += 1
    }
}

// MARK: - Extension for Helper
extension DatabaseManager {
    public func getTodayDateStringPublic() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
