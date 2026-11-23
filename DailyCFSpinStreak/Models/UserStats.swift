//
//  UserStats.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The numbers shown on the Dashboard and History screens (total verified
//  solves, average time, highest rating...).
//
//  We don't store these in the database. We CALCULATE them from the history
//  list every time, so they can never get out of sync with the real data.
//

import Foundation

nonisolated struct UserStats {
    var verifiedSolved: Int = 0      // solves confirmed by the Codeforces API
    var manuallyFinished: Int = 0    // "Finish" pressed, but not verified
    var averageSeconds: Int = 0      // average time of finished + verified problems
    var highestRating: Int? = nil    // hardest verified problem (nil if none yet)
    var hintSolves: Int = 0          // how many completed problems used a hint

    /// Builds the statistics from the history list.
    static func from(history: [SolveHistory]) -> UserStats {
        var stats = UserStats()

        // Split the history into the groups we need.
        let verified = history.filter { $0.status == .verified }
        let completed = history.filter { $0.status != .attempted }   // finished OR verified

        stats.verifiedSolved = verified.count
        stats.manuallyFinished = history.filter { $0.status == .finished }.count
        stats.highestRating = verified.compactMap { $0.problem.rating }.max()   // compactMap skips unrated ones
        stats.hintSolves = completed.filter { $0.hintUsed }.count

        // Average = total time / number of problems (only if we have any, to avoid dividing by 0).
        if !completed.isEmpty {
            let total = completed.reduce(0) { $0 + $1.durationSeconds }
            stats.averageSeconds = total / completed.count
        }
        return stats
    }
}
