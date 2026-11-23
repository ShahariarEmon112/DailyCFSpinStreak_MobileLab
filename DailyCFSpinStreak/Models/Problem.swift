//
//  Problem.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Describes ONE Codeforces problem: contest id, index ("A", "B"...), name,
//  rating and tags.
//
//  WHY THE PROPERTY NAMES LOOK LIKE THIS
//  They match the keys in the Codeforces JSON exactly. Because of that,
//  `Codable` can turn the JSON into a Problem automatically; we don't write
//  any parsing code by hand. Example JSON from problemset.problems:
//
//    { "contestId": 4, "index": "A", "name": "Watermelon",
//      "type": "PROGRAMMING", "rating": 800, "tags": ["brute force", "math"] }
//
//  Extra keys like "type" are simply ignored. The same struct is also saved
//  to Firestore (retry list and history), so one model serves both worlds.
//
//  ABOUT `nonisolated`
//  This project runs everything on the main thread (MainActor) by default.
//  A Problem is just plain data, so we mark it `nonisolated`, which means
//  it can be decoded on a background thread too (we do that for the big
//  problem list so the UI never freezes).
//

import Foundation

nonisolated struct Problem: Codable, Identifiable, Hashable, Sendable {
    let contestId: Int?      // optional: a few old problems have no contest id
    let index: String        // "A", "B", "C1"...
    let name: String
    let rating: Int?         // optional: brand-new or special problems can be unrated
    let tags: [String]?      // optional: play it safe in case the API leaves tags out

    /// A unique id like "4A" (contest 4, problem A).
    /// We also use it as the Firestore document id, so the same problem
    /// can never be saved twice in a collection.
    var id: String { "\(contestId ?? 0)\(index)" }

    /// The tags, but never nil: easier to use in views than the optional `tags`.
    var tagList: [String] { tags ?? [] }

    /// Link to the problem page on codeforces.com (nil if there is no contest id).
    var url: URL? {
        guard let contestId else { return nil }
        return URL(string: "https://codeforces.com/problemset/problem/\(contestId)/\(index)")
    }
}
