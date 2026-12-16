import SwiftUI
import UIKit

/// Centralized manager and helper for iOS native Share Sheet integration.
/// Adheres strictly to Phase 9 specifications:
/// - Uses official EnglishCoach App Store link (ID: 6800965329).
/// - Detects completion callback (completed == true) to trigger persistent reading unlock.
/// - Does NOT falsely claim "verified friend received message" (uses truthful "完成分享操作後解鎖").
@MainActor
public final class AppShareManager: ObservableObject {
    public static let shared = AppShareManager()
    
    public static let appStoreID: String = "6800965329"
    nonisolated public static let appStoreURL: URL = URL(string: "https://apps.apple.com/app/id6800965329")!
    nonisolated public static let defaultShareMessage: String = """
我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！
如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：
🔍 EnglishCoach TOEIC 多益單字口說
祝你多益考出好成績！
"""
    
    /// Presents the iOS native share sheet from the top-most view controller.
    public func presentShareSheet(
        message: String = defaultShareMessage,
        url: URL? = nil,
        onComplete: ((_ completed: Bool) -> Void)? = nil
    ) {
        var items: [Any] = [message]
        if let url = url {
            items.append(url)
        }
        let activityVC = UIActivityViewController(activityItems: items, applicationActivities: nil)
        
        activityVC.completionWithItemsHandler = { activityType, completed, returnedItems, activityError in
            Task { @MainActor in
                if completed {
                    // Unlock TOEIC Reading permanently via share
                    TOEICReadingUsageManager.shared.unlockReadingViaShare()
                }
                onComplete?(completed)
            }
        }
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController {
            var topVC = rootVC
            while let presented = topVC.presentedViewController {
                topVC = presented
            }
            
            // iPad popover presentation support
            if let popover = activityVC.popoverPresentationController {
                popover.sourceView = topVC.view
                popover.sourceRect = CGRect(x: topVC.view.bounds.midX, y: topVC.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }
            
            topVC.present(activityVC, animated: true)
        }
    }
}

/// SwiftUI wrapper for UIActivityViewController
public struct ShareSheet: UIViewControllerRepresentable {
    public let items: [Any]
    public let onComplete: ((Bool) -> Void)?
    
    public init(
        items: [Any] = [AppShareManager.defaultShareMessage],
        onComplete: ((Bool) -> Void)? = nil
    ) {
        self.items = items
        self.onComplete = onComplete
    }
    
    public func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, _ in
            Task { @MainActor in
                if completed {
                    TOEICReadingUsageManager.shared.unlockReadingViaShare()
                }
                onComplete?(completed)
            }
        }
        return controller
    }
    
    public func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
