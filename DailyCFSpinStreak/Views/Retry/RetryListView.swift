//
//  RetryListView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The list of hard problems the user saved for later.
//    • Swipe a row to the left → Delete (classic SwiftUI swipe-to-delete).
//    • Or tap "Edit" in the top corner and use the red buttons.
//    • Tap a row → reopen the problem on the solving screen.
//

import SwiftUI

struct RetryListView: View {
    @ObservedObject var authVM: AuthenticationViewModel
    @ObservedObject var problemVM: ProblemViewModel
    @ObservedObject var timerVM: TimerViewModel
    @ObservedObject var statsVM: StatisticsViewModel

    var body: some View {
        Group {
            if problemVM.retryList.isEmpty {
                // Empty state: explain how problems get here.
                EmptyStateView(systemImage: "bookmark",
                               title: "No saved problems",
                               message: "Tap \"Save to Retry List\" on a hard problem to come back to it later.")
            } else {
                List {
                    // We need ForEach (not just List(items)) because .onDelete lives on ForEach.
                    ForEach(problemVM.retryList) { problem in
                        NavigationLink(value: problem) {
                            RetryRow(problem: problem)
                        }
                        .listRowBackground(Theme.card)
                    }
                    // Swipe-to-delete: SwiftUI hands us the positions of the swiped rows.
                    .onDelete { offsets in
                        problemVM.removeFromRetryList(at: offsets)
                    }
                }
                .scrollContentBackground(.hidden)   // hide the default grey list background
                .refreshable {                      // pull down to reload from Firestore
                    await problemVM.loadRetryList()
                }
            }
        }
        .screenBackground()
        .navigationTitle("Retry List")
        .toolbar {
            if !problemVM.retryList.isEmpty {
                EditButton()   // the alternative to swiping: tap Edit, then the red minus buttons
            }
        }
        .errorAlert($problemVM.errorMessage)
        // Tapping a row opens the same solving screen as the Spin tab.
        .navigationDestination(for: Problem.self) { problem in
            ProblemDetailView(problem: problem, authVM: authVM, problemVM: problemVM,
                              timerVM: timerVM, statsVM: statsVM)
        }
    }
}

/// One row: name, id and rating. Tags stay hidden, because they're the hint.
private struct RetryRow: View {
    let problem: Problem

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(problem.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(problem.id)
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            RatingBadge(rating: problem.rating)
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    let problemVM = ProblemViewModel()
    problemVM.retryList = Array(SampleData.problems.prefix(3))
    return NavigationStack {
        RetryListView(authVM: AuthenticationViewModel(), problemVM: problemVM,
                      timerVM: TimerViewModel(), statsVM: StatisticsViewModel())
    }
    .preferredColorScheme(.dark)
}
