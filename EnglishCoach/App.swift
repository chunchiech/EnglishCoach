import SwiftUI

@main
struct EnglishCoachApp: App {
    init() {
        if NSClassFromString("XCTestCase") == nil {
            AdManager.shared.initialize()
        }
    }
    
    var body: some Scene {
        WindowGroup {
            if NSClassFromString("XCTestCase") != nil {
                Text("Running Unit Tests...")
            } else {
                MainTabView()
            }
        }
    }
}

