//
//  TagChip.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Small rounded "pill" labels:
//    • TagChip     - a problem tag ("dp", "greedy") or a little badge ("Hint used").
//    • RatingBadge - a problem's rating ("1400"), colored like on Codeforces.
//

import SwiftUI

struct TagChip: View {
    let text: String
    var color: Color = Theme.info
    var isSelected: Bool = false   // on the Spin screen, selected topics get a filled background

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            // Selected = solid color with dark text. Not selected = soft tint with colored text.
            .foregroundStyle(isSelected ? Theme.background : color)
            .background(isSelected ? color : color.opacity(0.15))
            .clipShape(Capsule())
    }
}

/// Shows a problem rating, e.g. "1400", or "Unrated" if the problem has none.
struct RatingBadge: View {
    let rating: Int?

    var body: some View {
        TagChip(text: rating.map { "\($0)" } ?? "Unrated",
                color: Theme.ratingColor(rating))
            .accessibilityLabel(rating.map { "Rating \($0)" } ?? "Unrated")
    }
}

#Preview {
    HStack {
        TagChip(text: "dp")
        TagChip(text: "greedy", isSelected: true)
        RatingBadge(rating: 1400)
    }
    .padding()
    .background(Theme.background)
}
