import SwiftUI

/// Rounded purple-branded Dashboard entry card for the Announcement Center.
/// Displays megaphone icon, "最新公告", unread red dot + NEW badge + unread count,
/// latest announcement title & summary, and a "查看全部" action without any forced popup.
public struct DashboardAnnouncementCardView: View {
    @ObservedObject private var manager: AnnouncementManager
    public let onOpenAnnouncementCenter: () -> Void

    @MainActor
    public init(
        manager: AnnouncementManager = .shared,
        onOpenAnnouncementCenter: @escaping () -> Void
    ) {
        self.manager = manager
        self.onOpenAnnouncementCenter = onOpenAnnouncementCenter
    }

    private var unreadCount: Int {
        manager.unreadCount
    }

    private var hasUnread: Bool {
        unreadCount > 0
    }

    private var latestAnnouncement: Announcement? {
        manager.latestAnnouncement
    }

    public var body: some View {
        Button(action: onOpenAnnouncementCenter) {
            VStack(alignment: .leading, spacing: 10) {
                // Header Row
                HStack(spacing: 8) {
                    ZStack(alignment: .topTrailing) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.purple.opacity(0.18), Color.indigo.opacity(0.14)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 30, height: 30)

                            Image(systemName: "megaphone.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.purple)
                        }

                        if hasUnread {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 9, height: 9)
                                .overlay(
                                    Circle()
                                        .stroke(Color(.secondarySystemGroupedBackground), lineWidth: 1.5)
                                )
                                .offset(x: 3, y: -3)
                        }
                    }

                    Text("最新公告")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    if hasUnread {
                        Text("NEW")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red)
                            .cornerRadius(5)

                        Text("\(unreadCount)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple)
                            .clipShape(Capsule())
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 3) {
                        Text("查看全部")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.purple)
                }

                // Latest Announcement Preview or Empty State
                if let latest = latestAnnouncement {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text(latest.category.displayName)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(latest.category.accentColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(latest.category.accentColor.opacity(0.12))
                                .cornerRadius(5)

                            if latest.isPinned {
                                HStack(spacing: 2) {
                                    Image(systemName: "pin.fill")
                                        .font(.system(size: 8, weight: .bold))
                                    Text("置頂")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                }
                                .foregroundColor(.purple)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.purple.opacity(0.10))
                                .cornerRadius(5)
                            }

                            Spacer()

                            Text(latest.formattedPublishedDate(calendar: manager.calendar))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.secondary)
                        }

                        Text(latest.title)
                            .font(.system(size: 14.5, weight: manager.isUnread(latest) ? .bold : .semibold, design: .rounded))
                            .foregroundColor(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(latest.summary)
                            .font(.system(size: 12.5))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text("目前沒有最新公告，有任何新功能與活動將顯示於此。")
                        .font(.system(size: 12.5))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(.secondarySystemGroupedBackground),
                                Color.purple.opacity(hasUnread ? 0.06 : 0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(
                        Color.purple.opacity(hasUnread ? 0.28 : 0.14),
                        lineWidth: hasUnread ? 1.2 : 1
                    )
            )
            .shadow(color: Color.purple.opacity(hasUnread ? 0.08 : 0.03), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(hasUnread ? "最新公告，\(unreadCount) 則未讀" : "最新公告")
    }
}
