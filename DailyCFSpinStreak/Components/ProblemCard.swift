//
//  ProblemCard.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The card that shows a problem: id ("1520A"), name, rating, contest and index.
//
//  THE HIDDEN HINT
//  Tags like "dp" or "greedy" give away how to solve a problem, so they stay
//  hidden. They only appear when `showTags` is true, which happens after the
//  user taps "Show Hint".
//

import SwiftUI

struct ProblemCard: View {
    let problem: Problem
    var showTags: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top row: id on the left, rating on the right.
            HStack(alignment: .firstTextBaseline) {
                Text(problem.id)
                    .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                RatingBadge(rating: problem.rating)
            }

            Text(problem.name)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)   // long names wrap onto more lines instead of being cut

            HStack(spacing: 16) {
                Label("Contest \(problem.contestId.map(String.init) ?? "—")", systemImage: "trophy")
                Label("Index \(problem.index)", systemImage: "number")
            }
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)

            // Tags are shown only after the hint is used.
            if showTags {
                if problem.tagList.isEmpty {
                    Text("No tags available for this problem.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    TagGrid(tags: problem.tagList)
                }
            }
        }
        .cardStyle()
    }
}

/// Lays out tags in a grid that wraps onto new lines on small screens.
struct TagGrid: View {
    let tags: [String]

    // .adaptive = "fit as many 100pt-wide columns as the screen allows".
    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 8, alignment: .leading)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                TagChip(text: tag)
            }
        }
    }
}

#Preview {
    VStack {
        ProblemCard(problem: SampleData.problems[4])
        ProblemCard(problem: SampleData.problems[4], showTags: true)
    }
    .padding()
    .background(Theme.background)
}
