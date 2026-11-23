//
//  FirebaseService.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  This is the ONLY file that talks to Firebase (Authentication + Firestore).
//  ViewModels call these small functions; views never touch Firebase directly.
//  Keeping it in one place makes the code easy to read and easy to change.
//
//  HOW OUR DATA IS ORGANISED IN FIRESTORE
//    users/{uid}                       → AppUser (profile + streak)
//    users/{uid}/history/{problemId}   → SolveHistory (one per problem)
//    users/{uid}/retry/{problemId}     → Problem (saved for later)
//
//  Every function is `async throws`: it waits for the network without freezing
//  the app, and throws an error if something goes wrong (no internet,
//  permission denied...). The ViewModel catches it and shows an alert.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirebaseService {
    /// One shared instance used by the whole app (singleton pattern).
    static let shared = FirebaseService()
    private init() {}

    // A computed property, so Firestore is only touched when we actually use it,
    // which is always after FirebaseApp.configure() has run.
    private var db: Firestore { Firestore.firestore() }

    // MARK: - Authentication

    /// The uid of the logged-in user, or nil. Firebase saves the login on the
    /// device, so this is still set after the app restarts (session persistence).
    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }

    var currentUserEmail: String? {
        Auth.auth().currentUser?.email
    }

    /// Creates a new Firebase account and returns the new user's uid.
    func register(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        return result.user.uid
    }

    /// Logs in with email + password and returns the user's uid.
    func login(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        return result.user.uid
    }

    func logout() throws {
        try Auth.auth().signOut()
    }

    // MARK: - User profile (CRUD on users/{uid})

    private func userDocument(_ uid: String) -> DocumentReference {
        db.collection("users").document(uid)
    }

    /// CREATE: saves the whole profile document.
    func saveUserProfile(_ user: AppUser) async throws {
        // Firestore.Encoder turns our Codable struct into a [String: Any] dictionary.
        let data = try Firestore.Encoder().encode(user)
        try await userDocument(user.id).setData(data)
    }

    /// READ: returns the profile, or nil if the document doesn't exist yet.
    func fetchUserProfile(uid: String) async throws -> AppUser? {
        let snapshot = try await userDocument(uid).getDocument()
        guard snapshot.exists else { return nil }
        return try snapshot.data(as: AppUser.self)   // dictionary → AppUser via Codable
    }

    /// UPDATE: changes only the Codeforces handle field (other fields stay untouched).
    func updateHandle(uid: String, handle: String) async throws {
        try await userDocument(uid).updateData(["cfHandle": handle])
    }

    /// UPDATE: saves the streak fields after a verified solve.
    func updateStreak(uid: String, verifiedDays: [String], currentStreak: Int, longestStreak: Int) async throws {
        try await userDocument(uid).updateData([
            "verifiedDays": verifiedDays,
            "currentStreak": currentStreak,
            "longestStreak": longestStreak,
        ])
    }

    // MARK: - Solve history (users/{uid}/history/{problemId})

    private func historyCollection(_ uid: String) -> CollectionReference {
        userDocument(uid).collection("history")
    }

    /// CREATE or UPDATE: the document id is the problem id ("4A"), so saving
    /// the same problem again simply overwrites it. No duplicates possible.
    func saveHistory(uid: String, entry: SolveHistory) async throws {
        let data = try Firestore.Encoder().encode(entry)
        try await historyCollection(uid).document(entry.id).setData(data)
    }

    /// READ: all history entries, newest first.
    func fetchHistory(uid: String) async throws -> [SolveHistory] {
        let snapshot = try await historyCollection(uid)
            .order(by: "attemptedAt", descending: true)
            .getDocuments()
        // compactMap + try? quietly skips any document that can't be decoded,
        // so one broken document can't break the whole list.
        return snapshot.documents.compactMap { try? $0.data(as: SolveHistory.self) }
    }

    // MARK: - Retry list (users/{uid}/retry/{problemId})

    private func retryCollection(_ uid: String) -> CollectionReference {
        userDocument(uid).collection("retry")
    }

    /// CREATE: saves the problem plus an "addedAt" time we use for sorting.
    func addToRetryList(uid: String, problem: Problem) async throws {
        var data = try Firestore.Encoder().encode(problem)
        data["addedAt"] = Timestamp(date: Date())
        try await retryCollection(uid).document(problem.id).setData(data)
    }

    /// READ: saved problems, most recently added first.
    /// ("addedAt" is not a property of Problem, so Codable just ignores it when decoding.)
    func fetchRetryList(uid: String) async throws -> [Problem] {
        let snapshot = try await retryCollection(uid)
            .order(by: "addedAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: Problem.self) }
    }

    /// DELETE: removes one saved problem.
    func removeFromRetryList(uid: String, problemId: String) async throws {
        try await retryCollection(uid).document(problemId).delete()
    }
}
