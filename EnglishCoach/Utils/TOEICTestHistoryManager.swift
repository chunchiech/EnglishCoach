import Foundation

@MainActor
public final class TOEICTestHistoryManager: ObservableObject {
    public static let shared = TOEICTestHistoryManager()
    
    private let kHistoryKey = "toeic_test_history_records"
    private let userDefaults: UserDefaults
    
    @Published public private(set) var history: [TOEICTestResult] = []
    
    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadHistory()
    }
    
    public func saveResult(_ result: TOEICTestResult) {
        history.insert(result, at: 0)
        // Keep last 50 records
        if history.count > 50 {
            history = Array(history.prefix(50))
        }
        persist()
    }
    
    public func getResults(for part: TOEICPart) -> [TOEICTestResult] {
        return history.filter { $0.part == part }
    }
    
    private func persist() {
        if let data = try? JSONEncoder().encode(history) {
            userDefaults.set(data, forKey: kHistoryKey)
        }
    }
    
    private func loadHistory() {
        guard let data = userDefaults.data(forKey: kHistoryKey),
              let decoded = try? JSONDecoder().decode([TOEICTestResult].self, from: data) else {
            self.history = []
            return
        }
        self.history = decoded
    }
    
    public func clearForTesting() {
        history = []
        userDefaults.removeObject(forKey: kHistoryKey)
    }
}
