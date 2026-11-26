//
//  HistoryRowView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  One row in the History list. It shows the problem name, rating, tags,
//  solving time, date, whether a hint was used, and a status badge that
//  clearly separates "Finished (manual)" from "Verified AC".
//

import SwiftUI

struct HistoryRowView: View {
    let entry: SolveHistory

    // Each status gets its own color and icon, so users can tell them apart at a glance.
    private var statusColor: Color {
        switch entry.status {
        case .verified:  return Theme.primary
        case .finished:  return Theme.info
        case .attempted: return Theme.textSecondary
        }
    }

    private var statusIcon: String {
        switch entry.status {
        case .verified:  return "checkmark.seal.fill"
        case .finished:  return "flag.checkered"
        case .attempted: return "hourglass"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.problem.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                RatingBadge(rating: entry.problem.rating)
            }

            // Tags are fine to show here: the user has already worked on the problem.
            Text(entry.problem.tagList.isEmpty ? "No tags" : entry.problem.tagList.joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(2)

            HStack(spacing: 12) {
                Label(DisplayFormat.duration(entry.durationSeconds), systemImage: "timer")
                // Verified solves show the Accepted date; the others show the last attempt date.
                Label(DisplayFormat.shortDate(entry.verifiedAt ?? entry.attemptedAt), systemImage: "calendar")
            }
            .font(.caption)
            .foregroundStyle(Theme.textSecondary)

            HStack(spacing: 8) {
                Label(entry.status.title, systemImage: statusIcon)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .foregroundStyle(statusColor)
                    .background(statusColor.opacity(0.15))
                    .clipShape(Capsule())
                if entry.hintUsed {
                    TagChip(text: "Hint used", color: Theme.streak)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)   // VoiceOver reads the whole row as one item
    }
}

#Preview {
    List {
        ForEach(SampleData.history) { HistoryRowView(entry: $0) }
            .listRowBackground(Theme.card)
    }
    .scrollContentBackground(.hidden)
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
