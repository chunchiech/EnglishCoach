import SwiftUI
import UIKit

// MARK: - Announcement Center List View

public struct AnnouncementCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var manager: AnnouncementManager
    @State private var selectedCategory: AnnouncementCategory? = nil

    public let onNavigate: ((AnnouncementCTADestination) -> Void)?

    @MainActor
    public init(
        manager: AnnouncementManager = .shared,
        onNavigate: ((AnnouncementCTADestination) -> Void)? = nil
    ) {
        self.manager = manager
        self.onNavigate = onNavigate
    }

    private var allActiveAnnouncements: [Announcement] {
        manager.activeAnnouncements
    }

    private var filteredAnnouncements: [Announcement] {
        manager.activeAnnouncements(category: selectedCategory)
    }

    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    if !allActiveAnnouncements.isEmpty {
                        categoryFilterBar
                    }

                    if filteredAnnouncements.isEmpty {
                        emptyStateView
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(filteredAnnouncements) { announcement in
                                    NavigationLink {
                                        AnnouncementDetailView(
                                            announcement: announcement,
                                            manager: manager,
                                            onSelectDestination: { destination in
                                                dismiss()
                                                onNavigate?(destination)
                                            }
                                        )
                                    } label: {
                                        AnnouncementRowCard(
                                            announcement: announcement,
                                            isUnread: manager.isUnread(announcement),
                                            calendar: manager.calendar
                                        )
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                            .padding(.bottom, 28)
                        }
                    }
                }
            }
            .navigationTitle("公告中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") {
                        dismiss()
                    }
                    .foregroundColor(.purple)
                }

                if manager.hasUnreadAnnouncements {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("全部已讀") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                manager.markAllAsRead()
                            }
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.purple)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "全部", isSelected: selectedCategory == nil) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedCategory = nil
                    }
                }

                ForEach(AnnouncementCategory.allCases) { category in
                    filterChip(title: category.displayName, isSelected: selectedCategory == category) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedCategory = category
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .bold : .medium, design: .rounded))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.purple : Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Color.purple : Color.purple.opacity(0.14), lineWidth: 1)
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.10))
                    .frame(width: 72, height: 72)

                Image(systemName: "megaphone")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(.purple)
            }

            Text(selectedCategory == nil ? "目前沒有最新公告" : "此分類目前沒有公告")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            Text(
                selectedCategory == nil
                    ? "新功能、學習活動與版本更新資訊都會在這裡第一時間通知你。"
                    : "可以切換回「全部」查看其他分類的最新公告。"
            )
            .font(.system(size: 14))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 36)

            if selectedCategory != nil && !allActiveAnnouncements.isEmpty {
                Button(action: {
                    withAnimation {
                        selectedCategory = nil
                    }
                }) {
                    Text("查看全部公告")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.purple)
                        .cornerRadius(12)
                }
                .padding(.top, 4)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Announcement Row Card

private struct AnnouncementRowCard: View {
    let announcement: Announcement
    let isUnread: Bool
    let calendar: Calendar

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                if isUnread {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                }

                // Category Pill
                HStack(spacing: 4) {
                    Image(systemName: announcement.category.iconName)
                        .font(.system(size: 10, weight: .bold))
                    Text(announcement.category.displayName)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundColor(announcement.category.accentColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(announcement.category.accentColor.opacity(0.12))
                .cornerRadius(7)

                if announcement.isPinned {
                    HStack(spacing: 3) {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("置頂")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.purple)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(Color.purple.opacity(0.12))
                    .cornerRadius(7)
                }

                if isUnread {
                    Text("NEW")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(Color.red)
                        .cornerRadius(5)
                } else {
                    Text("已讀")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(Color(.tertiarySystemFill))
                        .cornerRadius(5)
                }

                Spacer()

                Text(announcement.formattedPublishedDate(calendar: calendar))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Text(announcement.title)
                .font(.system(size: 16, weight: isUnread ? .bold : .semibold, design: .rounded))
                .foregroundColor(isUnread ? .primary : .primary.opacity(0.78))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            Text(announcement.summary)
                .font(.system(size: 13.5))
                .foregroundColor(.secondary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                if let cta = announcement.cta {
                    HStack(spacing: 4) {
                        Text(cta.title)
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10.5, weight: .bold))
                    }
                    .foregroundColor(.purple)
                }

                Spacer()

                Text("查看詳情")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    isUnread ? Color.purple.opacity(0.32) : Color.primary.opacity(0.06),
                    lineWidth: isUnread ? 1.3 : 1
                )
        )
        .shadow(color: Color.black.opacity(isUnread ? 0.05 : 0.02), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Announcement Detail View

public struct AnnouncementDetailView: View {
    public let announcement: Announcement
    @ObservedObject private var manager: AnnouncementManager
    public let onSelectDestination: ((AnnouncementCTADestination) -> Void)?

    @MainActor
    public init(
        announcement: Announcement,
        manager: AnnouncementManager = .shared,
        onSelectDestination: ((AnnouncementCTADestination) -> Void)? = nil
    ) {
        self.announcement = announcement
        self.manager = manager
        self.onSelectDestination = onSelectDestination
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Metadata Header
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: announcement.category.iconName)
                                .font(.system(size: 11, weight: .bold))
                            Text(announcement.category.displayName)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(announcement.category.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(announcement.category.accentColor.opacity(0.12))
                        .cornerRadius(8)

                        if announcement.isPinned {
                            HStack(spacing: 3) {
                                Image(systemName: "pin.fill")
                                    .font(.system(size: 10, weight: .bold))
                                Text("置頂公告")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(.purple)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4.5)
                            .background(Color.purple.opacity(0.12))
                            .cornerRadius(8)
                        }

                        Spacer()
                    }

                    Text(announcement.title)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 12) {
                        Label(
                            "發布日期：\(announcement.formattedPublishedDate(calendar: manager.calendar))",
                            systemImage: "calendar"
                        )
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(.secondary)

                        if let expiry = announcement.formattedExpiryDate(calendar: manager.calendar) {
                            Label(
                                "至 \(expiry) 止",
                                systemImage: "clock"
                            )
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(announcement.category.accentColor)
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(20)

                // Optional Image Banner
                if let assetName = announcement.imageAssetName,
                   !assetName.isEmpty,
                   UIImage(named: assetName) != nil {
                    Image(assetName)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .cornerRadius(16)
                }

                // Full Announcement Content
                VStack(alignment: .leading, spacing: 12) {
                    Text("公告內容")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.purple)

                    Text(announcement.content)
                        .font(.system(size: 15.5))
                        .foregroundColor(.primary)
                        .lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(20)

                // CTA Action Button
                if let cta = announcement.cta {
                    Button(action: {
                        manager.markAsRead(announcement.id)
                        onSelectDestination?(cta.destination)
                    }) {
                        HStack(spacing: 8) {
                            Text(cta.title)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.system(size: 17, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            LinearGradient(
                                colors: [Color.purple, Color.indigo],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                        .shadow(color: Color.purple.opacity(0.28), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.top, 4)
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("公告詳情")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            manager.markAsRead(announcement.id)
        }
    }
}
