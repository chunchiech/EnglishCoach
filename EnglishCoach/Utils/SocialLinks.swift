import Foundation
import UIKit

/// Centralized configuration for external social feedback and community channels.
/// Adheres strictly to Phase 9 specifications:
/// - Provides Threads and Instagram official handles.
/// - Gracefully falls back to web URLs if native apps are not installed.
/// - Does not execute auto-login or auto-posting.
public struct SocialLinks {
    // Official Account Handles
    public static let instagramHandle: String = "englishcoach_toeic_tw"
    public static let threadsHandle: String = "englishcoach_toeic_tw"
    
    // Official Web URLs
    public static let instagramWebURL: URL = URL(string: "https://www.instagram.com/\(instagramHandle)/")!
    public static let threadsWebURL: URL = URL(string: "https://www.threads.net/@\(threadsHandle)")!
    
    // App URL Schemes
    public static let instagramAppURL: URL = URL(string: "instagram://user?username=\(instagramHandle)")!
    public static let threadsAppURL: URL = URL(string: "barcelona://user?username=\(threadsHandle)")!
    
    /// Opens Instagram with native app scheme first, falling back to web URL.
    @MainActor
    public static func openInstagram() {
        if UIApplication.shared.canOpenURL(instagramAppURL) {
            UIApplication.shared.open(instagramAppURL, options: [:]) { success in
                if !success {
                    UIApplication.shared.open(instagramWebURL, options: [:], completionHandler: nil)
                }
            }
        } else {
            UIApplication.shared.open(instagramWebURL, options: [:], completionHandler: nil)
        }
    }
    
    /// Opens Threads with native app scheme first, falling back to web URL.
    @MainActor
    public static func openThreads() {
        if UIApplication.shared.canOpenURL(threadsAppURL) {
            UIApplication.shared.open(threadsAppURL, options: [:]) { success in
                if !success {
                    UIApplication.shared.open(threadsWebURL, options: [:], completionHandler: nil)
                }
            }
        } else {
            UIApplication.shared.open(threadsWebURL, options: [:], completionHandler: nil)
        }
    }
}
