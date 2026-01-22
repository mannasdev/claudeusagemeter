import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case networkError(Error)
    case unauthorized
    case rateLimited
    case serverError(statusCode: Int)
    case parsingError
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unauthorized:
            return "Unauthorized. Please re-authenticate with Claude Code."
        case .rateLimited:
            return "Rate limited. Please wait before refreshing."
        case .serverError(let code):
            return "Server error (HTTP \(code))"
        case .parsingError:
            return "Failed to parse usage data"
        case .unknown:
            return "An unknown error occurred"
        }
    }
}

class APIService {
    static let shared = APIService()

    private let usageEndpoint = "https://api.anthropic.com/api/oauth/usage"

    private init() {}

    /// Fetches usage data from Claude API
    func fetchUsage() async throws -> ClaudeUsage {
        let accessToken = try KeychainService.shared.extractAccessToken()

        guard let url = URL(string: usageEndpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("claude-code/2.1.5", forHTTPHeaderField: "User-Agent")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.timeoutInterval = 30

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.unknown
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let usageData = try JSONDecoder().decode(UsageData.self, from: data)
                return ClaudeUsage(from: usageData)
            } catch {
                print("Parsing error: \(error)")
                throw APIError.parsingError
            }

        case 401, 403:
            throw APIError.unauthorized

        case 429:
            throw APIError.rateLimited

        case 500...599:
            throw APIError.serverError(statusCode: httpResponse.statusCode)

        default:
            throw APIError.serverError(statusCode: httpResponse.statusCode)
        }
    }
}
