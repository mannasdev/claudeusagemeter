import Foundation
import Combine

@MainActor
class UsageManager: ObservableObject {
    static let shared = UsageManager()

    @Published var usage: ClaudeUsage = .empty
    @Published var isLoading = false
    @Published var error: String?
    @Published var lastRefresh: Date?

    private var refreshTimer: Timer?
    private let refreshInterval: TimeInterval = 60 // Refresh every 60 seconds

    private init() {
        startAutoRefresh()
    }

    func refresh() async {
        guard !isLoading else { return }

        isLoading = true
        error = nil

        do {
            usage = try await APIService.shared.fetchUsage()
            lastRefresh = Date()
        } catch let apiError as APIError {
            error = apiError.errorDescription
        } catch let keychainError as KeychainError {
            error = keychainError.errorDescription
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func startAutoRefresh() {
        stopAutoRefresh()

        // Initial fetch
        Task {
            await refresh()
        }

        // Set up timer for periodic refresh
        refreshTimer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }

    func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    // MARK: - Computed Properties for Status Bar

    var statusBarText: String {
        guard let session = usage.session else {
            if isLoading {
                return "..."
            }
            return "--"
        }

        let percentage = session.percentageUsed
        let timeRemaining = session.timeRemaining

        return "\(percentage)% • \(timeRemaining)"
    }

    var statusBarColor: StatusBarColor {
        guard let session = usage.session else {
            return .normal
        }

        let percentage = session.percentageUsed

        if percentage >= 90 {
            return .critical
        } else if percentage >= 70 {
            return .warning
        } else {
            return .normal
        }
    }
}

enum StatusBarColor {
    case normal
    case warning
    case critical
}
