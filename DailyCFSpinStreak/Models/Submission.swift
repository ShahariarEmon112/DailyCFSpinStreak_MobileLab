//
//  Submission.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  One submission of the user, as returned by
//  https://codeforces.com/api/user.status?handle=HANDLE
//  We use these to check whether the user REALLY got Accepted on a problem.
//
//  Example JSON (shortened):
//  { "id": 123456789, "contestId": 4, "creationTimeSeconds": 1731490000,
//    "problem": { "contestId": 4, "index": "A", "name": "Watermelon", ... },
//    "verdict": "OK" }
//

import Foundation

nonisolated struct Submission: Decodable, Identifiable, Sendable {
    let id: Int
    let contestId: Int?
    let creationTimeSeconds: Int    // Unix time: seconds since 1 Jan 1970 (UTC)
    let problem: Problem            // the nested "problem" object reuses our Problem model
    let verdict: String?            // "OK" = Accepted. Missing while the code is still being judged.

    /// Only "OK" means Accepted. WRONG_ANSWER, TIME_LIMIT_EXCEEDED, etc. don't count.
    var isAccepted: Bool { verdict == "OK" }

    /// The submission time as a Date. It's converted to the user's local
    /// time zone later, when we work out which day it belongs to.
    var submittedAt: Date {
        Date(timeIntervalSince1970: TimeInterval(creationTimeSeconds))
    }
}
