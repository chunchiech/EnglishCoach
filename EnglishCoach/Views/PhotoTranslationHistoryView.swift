import SwiftUI

public struct PhotoTranslationHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var historyItems: [PhotoTranslationHistoryItem] = []
    @State private var selectedItem: PhotoTranslationHistoryItem? = nil
    @State private var showDeleteAllAlert: Bool = false
    @State private var copyToastMessage: String? = nil
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if historyItems.isEmpty {
                    emptyStateView
                } else {
                    List {
                        Section {
                            ForEach(historyItems) { item in
                                historyRow(item: item)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedItem = item
                                    }
                            }
                            .onDelete(perform: deleteItems)
                        } header: {
                            HStack {
                                Text("翻譯紀錄 (\(historyItems.count))")
                                Spacer()
                                Text("向左滑動可刪除單筆")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                        } footer: {
                            privacyNoticeFooter
                        }
                    }
                    .listStyle(InsetGroupedListStyle())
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
            .navigationTitle("照片翻譯歷史紀錄")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !historyItems.isEmpty {
                        Button(role: .destructive, action: { showDeleteAllAlert = true }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .alert("確定清空所有翻譯紀錄？", isPresented: $showDeleteAllAlert) {
                Button("清空紀錄", role: .destructive) {
                    DatabaseManager.shared.clearAllPhotoTranslationHistory()
                    loadHistory()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("此操作將永久清除所有照片翻譯紀錄，已收藏的個人單字不受影響。")
            }
            .sheet(item: $selectedItem) { item in
                historyDetailSheet(item: item)
            }
            .onAppear {
                loadHistory()
            }
        }
    }
    
    // MARK: - Subviews
    
    private func historyRow(item: PhotoTranslationHistoryItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(formattedDate(item.createdAt))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            
            Text(item.originalText)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.primary)
                .lineLimit(2)
            
            Text(item.translatedText)
                .font(.system(size: 13))
                .foregroundColor(.purple)
                .lineLimit(2)
        }
        .padding(.vertical, 6)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("尚無照片翻譯紀錄")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text("拍攝或選取英文照片進行翻譯後，系統將自動在此儲存文字紀錄。")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var privacyNoticeFooter: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.shield.fill")
                .foregroundColor(.secondary)
                .font(.system(size: 12))
            Text("本紀錄僅儲存翻譯文字於本機資料庫；依據隱私規範，預設不永久保存您的原始相片檔案。")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.top, 8)
    }
    
    @ViewBuilder
    private func historyDetailSheet(item: PhotoTranslationHistoryItem) -> some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Text("時間：\(formattedDate(item.createdAt))")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("🇺🇸 英文原文")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.primary)
                            Spacer()
                            Button("複製原文") {
                                copyToClipboard(text: item.originalText, label: "已複製原文")
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.purple)
                        }
                        Text(item.originalText)
                            .font(.system(size: 15))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color(.secondarySystemGroupedBackground))
                            .cornerRadius(12)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("🇹🇼 繁體中文翻譯")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.purple)
                            Spacer()
                            Button("複製譯文") {
                                copyToClipboard(text: item.translatedText, label: "已複製譯文")
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.purple)
                        }
                        Text(item.translatedText)
                            .font(.system(size: 15))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.purple.opacity(0.06))
                            .cornerRadius(12)
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("歷史翻譯詳情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { selectedItem = nil }
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func loadHistory() {
        historyItems = DatabaseManager.shared.getPhotoTranslationHistory()
    }
    
    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            let item = historyItems[index]
            DatabaseManager.shared.deletePhotoTranslationHistory(id: item.id)
        }
        loadHistory()
    }
    
    private func formattedDate(_ rawString: String) -> String {
        let isoFormatter = ISO8601DateFormatter()
        if let date = isoFormatter.date(from: rawString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateFormat = "yyyy/MM/dd HH:mm"
            return displayFormatter.string(from: date)
        }
        return rawString
    }
    
    private func copyToClipboard(text: String, label: String) {
        UIPasteboard.general.string = text
        copyToastMessage = label
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if copyToastMessage == label {
                copyToastMessage = nil
            }
        }
    }
}
