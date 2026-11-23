//
//  CodeforcesResponse.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Every Codeforces API answer comes wrapped in the same "envelope":
//
//     success: { "status": "OK",     "result": ...the real data... }
//     failure: { "status": "FAILED", "comment": "handle: User with handle xyz not found" }
//
//  Instead of writing one wrapper per endpoint, CodeforcesResponse is GENERIC.
//  `T` is whatever is inside "result", so the same struct works for problems,
//  submissions and users.
//

import Foundation

nonisolated struct CodeforcesResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let status: String      // "OK" or "FAILED"
    let comment: String?    // the error reason, only present when status is "FAILED"
    let result: T?          // the actual data, only present when status is "OK"
}

/// The "result" of problemset.problems looks like { "problems": [...], "problemStatistics": [...] }.
/// We only need "problems"; Codable quietly ignores the other key.
nonisolated struct ProblemsetResult: Decodable, Sendable {
    let problems: [Problem]
}

/// One user from user.info. We call it to check that a handle really exists.
nonisolated struct CodeforcesUser: Decodable, Sendable {
    let handle: String      // the handle with its official capitalisation, e.g. "tourist"
    let rating: Int?        // nil for users who never played a rated contest
    let rank: String?
}
