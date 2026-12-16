import Foundation
import SwiftUI
#if canImport(Translation)
import Translation
#endif

// MARK: - Translation Result & Availability

public struct TranslationResult: Equatable {
    public let text: String
    public let isMock: Bool
    public let sourceLanguage: String
    public let targetLanguage: String
    
    public init(text: String, isMock: Bool = false, sourceLanguage: String, targetLanguage: String) {
        self.text = text
        self.isMock = isMock
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
    }
}

public enum TranslationAvailabilityResult: Equatable {
    case installed
    case supported
    case unsupported
    case unsupportedSystemVersion(minVersion: String)
    case simulatorNotSupported
    
    public var userFriendlyMessage: String {
        switch self {
        case .installed:
            return "語言套件已就緒，可支援本機離線翻譯。"
        case .supported:
            return "系統支援此語言，但離線模型尚未下載，需連網下載或至「設定」下載。"
        case .unsupported:
            return "目前系統不支援此語言配對。"
        case .unsupportedSystemVersion(let minVersion):
            return "此即時翻譯功能需要 \(minVersion) 或以上版本系統支援。"
        case .simulatorNotSupported:
            return "Apple Translation Framework 不支援在 iOS 模擬器中執行，需在實機上測試。"
        }
    }
}

public enum TranslationError: LocalizedError, Equatable {
    case unsupportedSystemVersion(String)
    case simulatorNotSupported
    case languagePairUnsupported
    case modelNotDownloaded(requiresNetwork: Bool)
    case sessionUnavailable
    case translationFailed(String)
    
    public var errorDescription: String? {
        switch self {
        case .unsupportedSystemVersion(let min):
            return "系統版本不支援：此功能需要 \(min) 或以上版本。"
        case .simulatorNotSupported:
            return "iOS 模擬器無法執行 Apple Translation Framework，請使用實機測試或開啟 Mock 模式。"
        case .languagePairUnsupported:
            return "目前不支援所選的語言翻譯配對。"
        case .modelNotDownloaded(let reqNet):
            return reqNet ? "離線模型尚未下載，請先連線網路以進行翻譯或下載語言套件。" : "語言模型尚未安裝。"
        case .sessionUnavailable:
            return "翻譯工作階段 (TranslationSession) 尚未就緒，請重試。"
        case .translationFailed(let reason):
            return "翻譯失敗：\(reason)"
        }
    }
}

// MARK: - Translation Service Protocol

@MainActor
public protocol TranslationServiceProtocol: AnyObject {
    var isSimulator: Bool { get }
    func checkAvailability(from source: Locale.Language, to target: Locale.Language) async -> TranslationAvailabilityResult
    func translate(text: String, from source: Locale.Language, to target: Locale.Language) async throws -> TranslationResult
    func waitForSession(from source: Locale.Language, to target: Locale.Language, timeoutSeconds: Double) async -> Bool
    func hasSession(from source: Locale.Language, to target: Locale.Language) -> Bool
}

extension TranslationServiceProtocol {
    public func waitForSession(from source: Locale.Language, to target: Locale.Language, timeoutSeconds: Double = 12.0) async -> Bool {
        return true
    }
    public func hasSession(from source: Locale.Language, to target: Locale.Language) -> Bool {
        return true
    }
}

// MARK: - Apple Translation Service (iOS 18.0+)

@MainActor
public final class AppleTranslationService: ObservableObject, TranslationServiceProtocol {
    public static let shared = AppleTranslationService()
    
    public var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    
    // Holds reference to active TranslationSession provided by SwiftUI .translationTask
    private var activeSession: Any? = nil
    private var sessionsByPair: [String: Any] = [:]
    
    private final class ContinuationBox: @unchecked Sendable {
        private var continuation: CheckedContinuation<Bool, Never>?
        private let lock = NSLock()
        
        init(_ continuation: CheckedContinuation<Bool, Never>) {
            self.continuation = continuation
        }
        
        func resume(returning value: Bool) {
            lock.lock()
            defer { lock.unlock() }
            if let cont = continuation {
                continuation = nil
                cont.resume(returning: value)
            }
        }
    }
    
    // Reactive continuation list for waiting translation tasks
    private var sessionWaiters: [String: [ContinuationBox]] = [:]
    
    public static func pairKey(from source: Locale.Language, to target: Locale.Language) -> String {
        let srcCode = source.languageCode?.identifier ?? ""
        let tgtCode = target.languageCode?.identifier ?? ""
        
        let srcKey: String
        if srcCode == "zh" {
            let script = source.script?.identifier ?? ""
            srcKey = (script == "Hans") ? "zh-Hans" : "zh-Hant"
        } else {
            srcKey = srcCode.isEmpty ? "unknown" : srcCode
        }
        
        let tgtKey: String
        if tgtCode == "zh" {
            let script = target.script?.identifier ?? ""
            tgtKey = (script == "Hans") ? "zh-Hans" : "zh-Hant"
        } else {
            tgtKey = tgtCode.isEmpty ? "unknown" : tgtCode
        }
        
        return "\(srcKey)->\(tgtKey)"
    }
    
    public func pairKey(from source: Locale.Language, to target: Locale.Language) -> String {
        return Self.pairKey(from: source, to: target)
    }
    
    #if canImport(Translation)
    @available(iOS 18.0, macOS 15.0, *)
    public func registerSession(_ session: TranslationSession) {
        self.activeSession = session
        if let sSrc = session.sourceLanguage, let sTgt = session.targetLanguage {
            registerSession(session, source: sSrc, target: sTgt)
        }
    }
    
    @available(iOS 18.0, macOS 15.0, *)
    public func registerSession(_ session: TranslationSession, source: Locale.Language, target: Locale.Language) {
        let key = pairKey(from: source, to: target)
        self.activeSession = session
        self.sessionsByPair[key] = session
        
        let now = Date()
        let srcName = source.languageCode?.identifier ?? "unknown"
        let tgtName = target.languageCode?.identifier ?? "unknown"
        #if DEBUG
        print("[DEBUG Translation] Session 注入 Service: key = \(key), sourceLanguage = \(srcName), targetLanguage = \(tgtName), 注入時間 = \(now)")
        #endif
        
        // Notify all waiters immediately
        if let waiters = sessionWaiters.removeValue(forKey: key) {
            #if DEBUG
            print("[DEBUG Translation] 喚醒 \(waiters.count) 個掛起等待該 Session 的翻譯任務！")
            #endif
            for waiter in waiters {
                waiter.resume(returning: true)
            }
        }
    }
    
    @available(iOS 18.0, macOS 15.0, *)
    public func invalidateSession(from source: Locale.Language, to target: Locale.Language) {
        let key = pairKey(from: source, to: target)
        #if DEBUG
        print("[DEBUG Translation] 釋放 Session: key = \(key)")
        #endif
        sessionsByPair.removeValue(forKey: key)
        if let active = activeSession as? TranslationSession,
           let aSrc = active.sourceLanguage, let aTgt = active.targetLanguage,
           pairKey(from: aSrc, to: aTgt) == key {
            activeSession = nil
        }
    }
    
    public func clearSession() {
        #if DEBUG
        print("[DEBUG Translation] 清空所有 TranslationSession 快取")
        #endif
        self.activeSession = nil
        self.sessionsByPair.removeAll()
        for (_, waiters) in sessionWaiters {
            for waiter in waiters {
                waiter.resume(returning: false)
            }
        }
        sessionWaiters.removeAll()
    }
    
    public func hasSession(from source: Locale.Language, to target: Locale.Language) -> Bool {
        let key = pairKey(from: source, to: target)
        return sessionsByPair[key] != nil
    }
    #endif
    
    public func waitForSession(
        from source: Locale.Language,
        to target: Locale.Language,
        timeoutSeconds: Double = 12.0
    ) async -> Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        let key = pairKey(from: source, to: target)
        if sessionsByPair[key] != nil {
            #if DEBUG
            print("[DEBUG Translation] Session 已存在，立即通過等待: key = \(key)")
            #endif
            return true
        }
        
        #if DEBUG
        print("[DEBUG Translation] 開始等待 Session 建立完成: key = \(key), 最大等候時間 = \(timeoutSeconds) 秒...")
        #endif
        return await withCheckedContinuation { continuation in
            let box = ContinuationBox(continuation)
            if self.sessionWaiters[key] == nil {
                self.sessionWaiters[key] = []
            }
            self.sessionWaiters[key]?.append(box)
            
            // Safety timeout task to prevent indefinite hanging
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(timeoutSeconds * 1_000_000_000))
                guard let self = self else {
                    box.resume(returning: false)
                    return
                }
                let isPresent = await MainActor.run {
                    self.sessionWaiters[key]?.removeAll { $0 === box }
                    return self.sessionsByPair[key] != nil
                }
                if isPresent {
                    box.resume(returning: true)
                } else {
                    #if DEBUG
                    print("[DEBUG Translation] 等待 Session 逾時 (\(timeoutSeconds) 秒): key = \(key)")
                    #endif
                    box.resume(returning: false)
                }
            }
        }
        #endif
    }
    
    public func checkAvailability(from source: Locale.Language, to target: Locale.Language) async -> TranslationAvailabilityResult {
        #if targetEnvironment(simulator)
        return .simulatorNotSupported
        #else
        if #available(iOS 18.0, *) {
            #if canImport(Translation)
            let availability = LanguageAvailability()
            let status = await availability.status(from: source, to: target)
            switch status {
            case .installed:
                return .installed
            case .supported:
                return .supported
            case .unsupported:
                return .unsupported
            @unknown default:
                return .unsupported
            }
            #else
            return .unsupportedSystemVersion(minVersion: "iOS 18.0")
            #endif
        } else {
            return .unsupportedSystemVersion(minVersion: "iOS 18.0")
        }
        #endif
    }
    
    public func translate(text: String, from source: Locale.Language, to target: Locale.Language) async throws -> TranslationResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return TranslationResult(
                text: "",
                isMock: false,
                sourceLanguage: source.languageCode?.identifier ?? "unknown",
                targetLanguage: target.languageCode?.identifier ?? "unknown"
            )
        }
        
        #if targetEnvironment(simulator)
        throw TranslationError.simulatorNotSupported
        #else
        if #available(iOS 18.0, macOS 15.0, *) {
            #if canImport(Translation)
            let key = pairKey(from: source, to: target)
            var sessionToUse: TranslationSession? = sessionsByPair[key] as? TranslationSession
            
            if sessionToUse == nil, let active = activeSession as? TranslationSession {
                // Strict direction guard: verify that activeSession matches requested source and target
                if let activeSrc = active.sourceLanguage, let activeTgt = active.targetLanguage {
                    let aKey = pairKey(from: activeSrc, to: activeTgt)
                    if aKey == key {
                        sessionToUse = active
                    }
                }
            }
            
            #if os(macOS)
            if sessionToUse == nil {
                sessionToUse = TranslationSession(installedSource: source, target: target)
            }
            #endif
            
            guard let session = sessionToUse else {
                #if DEBUG
                print("[DEBUG Translation] 翻譯失敗: Session 尚未就緒 (pairKey = \(key))")
                #endif
                throw TranslationError.sessionUnavailable
            }
            
            // Critical Direction Guard: If session target does not match requested target, refuse!
            if let sTgt = session.targetLanguage {
                let sTgtCode = sTgt.languageCode?.identifier ?? ""
                let reqTgtCode = target.languageCode?.identifier ?? ""
                if !sTgtCode.isEmpty && !reqTgtCode.isEmpty && sTgtCode != reqTgtCode {
                    #if DEBUG
                    print("[DEBUG Translation] 翻譯失敗: 語言配對不符 (session target = \(sTgtCode), requested target = \(reqTgtCode))")
                    #endif
                    throw TranslationError.languagePairUnsupported
                }
            }
            
            let startTime = Date()
            #if DEBUG
            print("[DEBUG Translation] 翻譯任務開始時間 = \(startTime), 字元長度 = \(trimmed.count), 配對 = \(key)")
            #endif
            
            do {
                let response = try await withThrowingTaskGroup(of: TranslationSession.Response.self) { group in
                    group.addTask {
                        return try await session.translate(trimmed)
                    }
                    group.addTask {
                        try await Task.sleep(nanoseconds: 12_000_000_000)
                        throw TranslationError.translationFailed("翻譯請求逾時（12 秒），離線模型尚未就緒或網路連線不穩。")
                    }
                    guard let res = try await group.next() else {
                        group.cancelAll()
                        throw TranslationError.translationFailed("翻譯任務無回傳結果或已被取消。")
                    }
                    group.cancelAll()
                    return res
                }
                let duration = Date().timeIntervalSince(startTime)
                #if DEBUG
                print("[DEBUG Translation] 翻譯成功: 回傳字元數 = \(response.targetText.count), 耗時 = \(String(format: "%.2f", duration)) 秒")
                #endif
                return TranslationResult(
                    text: response.targetText,
                    isMock: false,
                    sourceLanguage: source.languageCode?.identifier ?? "unknown",
                    targetLanguage: target.languageCode?.identifier ?? "unknown"
                )
            } catch {
                #if DEBUG
                print("[DEBUG Translation] 翻譯失敗: \(error.localizedDescription)")
                #endif
                throw TranslationError.translationFailed(error.localizedDescription)
            }
            #else
            throw TranslationError.unsupportedSystemVersion("iOS 18.0")
            #endif
        } else {
            throw TranslationError.unsupportedSystemVersion("iOS 18.0")
        }
        #endif
    }
}

// MARK: - Mock Translation Service (For Tests & Simulator)

@MainActor
public final class MockTranslationService: TranslationServiceProtocol {
    public var isSimulator: Bool { true }
    public var simulatedAvailability: TranslationAvailabilityResult = .installed
    public var shouldThrowError: TranslationError? = nil
    public var simulatedHasSession: Bool = true
    public var simulatedWaitForSessionResult: Bool = true
    public var waitForSessionDelaySeconds: Double = 0
    
    public init(simulatedAvailability: TranslationAvailabilityResult = .installed) {
        self.simulatedAvailability = simulatedAvailability
    }
    
    public func hasSession(from source: Locale.Language, to target: Locale.Language) -> Bool {
        return simulatedHasSession
    }
    
    public func waitForSession(from source: Locale.Language, to target: Locale.Language, timeoutSeconds: Double = 12.0) async -> Bool {
        if waitForSessionDelaySeconds > 0 {
            try? await Task.sleep(nanoseconds: UInt64(waitForSessionDelaySeconds * 1_000_000_000))
        }
        return simulatedWaitForSessionResult
    }
    
    public func checkAvailability(from source: Locale.Language, to target: Locale.Language) async -> TranslationAvailabilityResult {
        return simulatedAvailability
    }
    
    public func translate(text: String, from source: Locale.Language, to target: Locale.Language) async throws -> TranslationResult {
        if let error = shouldThrowError {
            throw error
        }
        
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let srcCode = source.languageCode?.identifier ?? "unknown"
        let tgtCode = target.languageCode?.identifier ?? "unknown"
        
        // Mock translation response with explicit isMock: true flag
        let mockTranslatedText: String
        if (trimmed == "今天的天氣真的很好。" || trimmed == "今天的天氣真的很好") && tgtCode.contains("en") {
            mockTranslatedText = "The weather is really nice today."
        } else if trimmed == "The weather is really nice today." && (tgtCode.contains("zh") || tgtCode.contains("hant") || tgtCode.contains("hans")) {
            mockTranslatedText = "今天的天氣真的很好。"
        } else if srcCode.contains("en") && (tgtCode.contains("zh") || tgtCode.contains("hant") || tgtCode.contains("hans")) {
            mockTranslatedText = "[模擬翻譯] 繁體中文：" + trimmed
        } else if (srcCode.contains("zh") || srcCode.contains("hant") || srcCode.contains("hans")) && tgtCode.contains("en") {
            mockTranslatedText = "[Mock Translation] English: " + trimmed
        } else if (srcCode.contains("ja") || srcCode.contains("ko")) && (tgtCode.contains("zh") || tgtCode.contains("hant")) {
            mockTranslatedText = "[模擬翻譯] 繁體中文：" + trimmed
        } else if srcCode.contains("en") {
            mockTranslatedText = "[模擬翻譯] 繁體中文：" + trimmed
        } else {
            mockTranslatedText = "[Mock Translation] English: " + trimmed
        }
        
        return TranslationResult(
            text: mockTranslatedText,
            isMock: true,
            sourceLanguage: srcCode,
            targetLanguage: tgtCode
        )
    }
}
