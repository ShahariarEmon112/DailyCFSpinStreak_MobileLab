//
//  AppUser.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The profile of the logged-in user. It lives in Firestore at `users/{uid}`
//  and holds everything about the streak.
//
//  We call it AppUser (not User) so it doesn't clash with Firebase's own
//  `User` type from FirebaseAuth.
//

import Foundation

nonisolated struct AppUser: Codable, Identifiable {
    var id: String                 // the Firebase Auth uid, also the Firestore document id
    var name: String
    var email: String
    var cfHandle: String?          // Codeforces handle; nil until the user connects one
    var currentStreak: Int = 0     // consecutive verified days ending today/yesterday
    var longestStreak: Int = 0     // best streak ever

    /// Every day on which the user had at least one VERIFIED solve,
    /// written as "yyyy-MM-dd" in the user's own time zone, e.g. "2026-11-13".
    /// A day is only added once, so solving 3 problems on the same day
    /// still counts as ONE streak day. This is how we prevent double counting.
    var verifiedDays: [String] = []

    var createdAt: Date = Date()   // when the account was created
}
