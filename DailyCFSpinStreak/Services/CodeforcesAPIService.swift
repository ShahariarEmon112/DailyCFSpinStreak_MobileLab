//
//  CodeforcesAPIService.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Everything that talks to the official Codeforces API lives here.
//  It downloads JSON with URLSession (using async/await) and turns it into
//  our Swift structs with Codable.
//
//  Endpoints we use:
//    https://codeforces.com/api/problemset.problems          → all problems
//    https://codeforces.com/api/user.status?handle=HANDLE    → a user's submissions
//    https://codeforces.com/api/user.info?handles=HANDLE     → does this handle exist?
//

import Foundation

/// Everything that can go wrong while talking to Codeforces.
/// Each case has a friendly message, so we can show it straight in an Alert.
nonisolated enum CodeforcesError: LocalizedError {
    case invalidURL
    case noInternet
    case serverError(statusCode: Int)
    case apiFailed(String)          // Codeforces answered "FAILED" with a comment
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not build the Codeforces request."
        case .noInternet:
            return "Could not reach Codeforces. Check your internet connection and try again."
        case .serverError(let statusCode):
            return "Codeforces is unavailable right now (HTTP \(statusCode)). Please try again later."
        case .apiFailed(let comment):
            // Turn Codeforces' technical comments into something a user understands.
            if comment.lowercased().contains("not found") {
                return "Codeforces handle not found. Please check the spelling."
            }
            if comment.lowercased().contains("call limit") {
                return "Too many requests to Codeforces. Wait a few seconds and try again."
            }
            return "Codeforces error: \(comment)"
        case .decodingFailed:
            return "Codeforces sent data in an unexpected format."
        }
    }
}

final class CodeforcesAPIService {
    // One shared instance for the whole app (singleton), so the cache below is shared too.
    static let shared = CodeforcesAPIService()
    private init() {}

    private let baseURL = "https://codeforces.com/api/"

    /// The full problem set (about 10,000 problems) is downloaded once and then
    /// kept in memory, so every Spin after the first one is instant.
    private var cachedProblems: [Problem] = []

    // MARK: - Public functions (used by the ViewModels)

    /// All problems from the Codeforces problemset (cached after the first call).
    func fetchProblems() async throws -> [Problem] {
        if !cachedProblems.isEmpty {
            return cachedProblems
        }
        let result: ProblemsetResult = try await request(method: "problemset.problems", query: [:])
        cachedProblems = result.problems
        return cachedProblems
    }

    /// Every submission the user ever made (newest first). Used to find Accepted solves.
    func fetchSubmissions(handle: String) async throws -> [Submission] {
        try await request(method: "user.status", query: ["handle": handle])
    }

    /// Checks that a handle exists and returns it with the correct capitalisation.
    func fetchUser(handle: String) async throws -> CodeforcesUser {
        let users: [CodeforcesUser] = try await request(method: "user.info", query: ["handles": handle])
        guard let user = users.first else {
            throw CodeforcesError.apiFailed("not found")
        }
        return user
    }

    // MARK: - The generic request (shared by all functions above)

    /// Codeforces only allows about one request every 2 seconds. If we hit that
    /// limit ("Call limit exceeded"), we wait 2 seconds and try ONE more time,
    /// so the user rarely sees that error.
    private func request<T: Decodable & Sendable>(method: String, query: [String: String]) async throws -> T {
        do {
            return try await requestOnce(method: method, query: query)
        } catch CodeforcesError.apiFailed(let comment) where comment.lowercased().contains("call limit") {
            try? await Task.sleep(for: .seconds(2))
            return try await requestOnce(method: method, query: query)
        }
    }

    /// Downloads `baseURL + method`, unwraps the envelope and returns "result" as type T.
    /// `T` is decided by the caller, e.g. `[Submission]` or `ProblemsetResult`.
    private func requestOnce<T: Decodable & Sendable>(method: String, query: [String: String]) async throws -> T {
        // 1. Build the URL. URLComponents safely escapes special characters in the handle.
        guard var components = URLComponents(string: baseURL + method) else {
            throw CodeforcesError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else {
            throw CodeforcesError.invalidURL
        }

        // 2. Download. `await` pauses this function (NOT the UI) until the data arrives.
        let data: Data
        let response: URLResponse
        do {
            let downloaded = try await URLSession.shared.data(from: url)
            data = downloaded.0
            response = downloaded.1
        } catch {
            throw CodeforcesError.noInternet
        }
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

        // 3. Decode the JSON on a background thread. The problem list is several MB,
        //    and decoding it on the main thread could make the screen stutter.
        let decoded: CodeforcesResponse<T>
        do {
            decoded = try await Task.detached(priority: .userInitiated) {
                try JSONDecoder().decode(CodeforcesResponse<T>.self, from: data)
            }.value
        } catch {
            // Not valid JSON. Usually Codeforces is down and sent an HTML error page.
            if statusCode != 200 {
                throw CodeforcesError.serverError(statusCode: statusCode)
            }
            throw CodeforcesError.decodingFailed
        }

        // 4. Codeforces itself said FAILED (for example, an unknown handle), so pass its comment on.
        guard decoded.status == "OK", let result = decoded.result else {
            throw CodeforcesError.apiFailed(decoded.comment ?? "Unknown error")
        }
        return result
    }
}
