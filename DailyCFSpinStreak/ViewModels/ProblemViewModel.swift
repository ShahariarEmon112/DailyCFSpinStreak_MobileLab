//
//  ProblemViewModel.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Runs the Spin screen and the Retry List:
//    • the filters (rating range + topic tags),
//    • picking a random matching problem,
//    • remembering which problems the user already solved on Codeforces,
//    • saving / loading / deleting problems in the retry list.
//
//  Where the data comes from:
//    problems    → Codeforces API (CodeforcesAPIService)
//    retry list  → Firestore (FirebaseService)
//

import Foundation
import Combine

final class ProblemViewModel: ObservableObject {
    // Codeforces ratings go from 800 (easiest) to 3500 (hardest).
    static let lowestRating = 800
    static let highestRating = 3500

    /// Topics the user can filter by. These must be the EXACT tag names Codeforces uses.
    static let availableTags = [
        "dp", "graphs", "greedy", "math", "binary search", "implementation",
        "strings", "number theory", "brute force", "constructive algorithms",
        "sortings", "data structures", "trees", "two pointers", "bitmasks", "dfs and similar",
    ]

    // MARK: Filters (bound to the Steppers and tag chips on the Spin screen)
    @Published var minRating = 800
    @Published var maxRating = 1400
    @Published var selectedTags: Set<String> = []

    // MARK: Spin result
    @Published var currentProblem: Problem?     // the problem shown after Spin
    @Published var isLoading = false
    @Published var errorMessage: String?
    /// A gentle note (not an error), e.g. "this one may be a repeat".
    @Published var infoMessage: String?
    /// How many problems we downloaded (0 = not downloaded yet).
    @Published private(set) var loadedProblemCount = 0

    /// Ids of problems the user already got Accepted on Codeforces. We never spin these.
    @Published private(set) var solvedOnCodeforces: Set<String> = []
    /// Which handle `solvedOnCodeforces` belongs to, so we don't download it again and again.
    private var solvedProblemsHandle: String?

    // MARK: Retry list
    @Published var retryList: [Problem] = []

    private let api = CodeforcesAPIService.shared
    private let firebase = FirebaseService.shared

    // MARK: - Filters

    /// Tap a tag once to select it, tap again to unselect it.
    func toggleTag(_ tag: String) {
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else {
            selectedTags.insert(tag)
        }
    }

    /// Makes sure minimum <= maximum. If the user pushes the minimum above the
    /// maximum, we push the maximum up with it (and the other way round).
    func fixRatingRange(changedMin: Bool) {
        if minRating > maxRating {
            if changedMin { maxRating = minRating } else { minRating = maxRating }
        }
    }

    /// Does this problem fit the filters? It needs a rating inside the range
    /// and ALL the selected tags.
    func matchesFilters(_ problem: Problem) -> Bool {
        guard let rating = problem.rating else { return false }   // skip unrated problems
        guard rating >= minRating && rating <= maxRating else { return false }
        return selectedTags.isSubset(of: Set(problem.tagList))
    }

    // MARK: - Spin

    /// Picks a random problem that matches the filters.
    /// - Parameter seenProblemIds: problems already in the user's history, which we try not to repeat.
    func spin(seenProblemIds: Set<String>) async {
        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        // 1. Get all problems (downloaded the first time, then served from the cache).
        let allProblems: [Problem]
        do {
            allProblems = try await api.fetchProblems()
            loadedProblemCount = allProblems.count
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        // 2. Keep only the ones that match the rating range and tags.
        let candidates = allProblems.filter { matchesFilters($0) }
        if candidates.isEmpty {
            currentProblem = nil
            errorMessage = "No problem matches these filters. Try a wider rating range or fewer topics."
            return
        }

        // 3. Prefer problems the user has never seen, never solved, and isn't looking at right now.
        let fresh = candidates.filter { problem in
            !seenProblemIds.contains(problem.id)
                && !solvedOnCodeforces.contains(problem.id)
                && problem.id != currentProblem?.id
        }

        if let picked = fresh.randomElement() {
            currentProblem = picked
        } else {
            // Every matching problem was already seen, so allow a repeat rather than showing nothing.
            currentProblem = candidates.randomElement()
            infoMessage = "You have already seen every problem with these filters, so this one may be a repeat."
        }
    }

    /// Downloads the user's submissions and remembers which problems are already
    /// Accepted, so Spin won't recommend them. It runs only once per handle
    /// (Codeforces limits how often we may call it). If it fails, Spin still works.
    func loadSolvedProblems(handle: String?) async {
        guard let handle, !handle.isEmpty else {
            solvedOnCodeforces = []
            solvedProblemsHandle = nil
            return
        }
        guard handle != solvedProblemsHandle else { return }   // already loaded for this handle

        do {
            let submissions = try await api.fetchSubmissions(handle: handle)
            solvedOnCodeforces = Set(submissions.filter { $0.isAccepted }.map { $0.problem.id })
            solvedProblemsHandle = handle
        } catch {
            // Not critical: keep the old set and try again next time the screen appears.
            print("Could not load solved problems: \(error.localizedDescription)")
        }
    }

    // MARK: - Retry list (Firestore CRUD)

    /// READ: loads the saved problems from Firestore (called when the tabs appear).
    func loadRetryList() async {
        guard let uid = firebase.currentUserId else { return }
        do {
            retryList = try await firebase.fetchRetryList(uid: uid)
        } catch {
            errorMessage = "Could not load your retry list: \(error.localizedDescription)"
        }
    }

    func isInRetryList(_ problem: Problem) -> Bool {
        retryList.contains { $0.id == problem.id }
    }

    /// CREATE: saves a hard problem for later (ignored if it's already saved).
    func addToRetryList(_ problem: Problem) async {
        guard !isInRetryList(problem), let uid = firebase.currentUserId else { return }
        do {
            try await firebase.addToRetryList(uid: uid, problem: problem)
            retryList.insert(problem, at: 0)   // newest on top
        } catch {
            errorMessage = "Could not save the problem: \(error.localizedDescription)"
        }
    }

    /// DELETE: called by the List's swipe-to-delete. `.onDelete` gives us the
    /// row positions (an IndexSet). The row disappears right away, and
    /// Firestore is updated in the background.
    func removeFromRetryList(at offsets: IndexSet) {
        let removed = offsets.map { retryList[$0] }
        let removedIds = Set(removed.map { $0.id })
        retryList.removeAll { removedIds.contains($0.id) }

        guard let uid = firebase.currentUserId else { return }
        Task {
            for problem in removed {
                do {
                    try await firebase.removeFromRetryList(uid: uid, problemId: problem.id)
                } catch {
                    errorMessage = "Could not delete \(problem.name): \(error.localizedDescription)"
                }
            }
        }
    }

    /// DELETE one problem. Used automatically once a problem is verified as solved,
    /// because it doesn't need a retry anymore.
    func removeSolvedProblem(_ problem: Problem) async {
        guard let index = retryList.firstIndex(where: { $0.id == problem.id }),
              let uid = firebase.currentUserId else { return }
        retryList.remove(at: index)
        try? await firebase.removeFromRetryList(uid: uid, problemId: problem.id)
    }
}
