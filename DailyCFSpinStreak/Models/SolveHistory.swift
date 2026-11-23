//
//  SolveHistory.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  One row of the user's history: which problem, how long it took, whether
//  a hint was used, and how far the user got (attempted / finished / verified).
//  Stored in Firestore at `users/{uid}/history/{problemId}`.
//

import Foundation

/// How far the user got with a problem.
/// The difference between `finished` and `verified` is the heart of the app:
/// only `verified` (a real Accepted verdict on Codeforces) counts for the streak.
nonisolated enum SolveStatus: String, Codable {
    case attempted   // timer was started, but the user left before finishing
    case finished    // user pressed "Finish" by hand; NOT counted for the streak
    case verified    // Codeforces API shows an Accepted submission; counts for the streak

    /// Human-friendly text shown in the History list.
    var title: String {
        switch self {
        case .attempted: return "Attempted"
        case .finished:  return "Finished (manual)"
        case .verified:  return "Verified AC"
        }
    }
}

nonisolated struct SolveHistory: Codable, Identifiable {
    // The id is just the problem id ("4A"). One problem = one history entry,
    // so working on the same problem again updates the entry instead of duplicating it.
    // (It's a computed property, so it is not saved as a separate field.)
    var id: String { problem.id }

    var problem: Problem
    var durationSeconds: Int        // time measured by the solve timer
    var hintUsed: Bool              // true if the user revealed the tags
    var status: SolveStatus
    var attemptedAt: Date           // last time the user worked on it (used for sorting)
    var verifiedAt: Date?           // time of the Accepted submission, taken from Codeforces
}
