//
//  StatCard.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  A small card that shows one number with an icon and a label,
//  e.g. "12  Verified Solves". Used in the grids on Dashboard and History.
//

import SwiftUI

struct StatCard: View {
    let title: String            // label under the number
    let value: String            // the number itself (already turned into text)
    let systemImage: String      // SF Symbol icon name
    var color: Color = Theme.info

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(color)
                .accessibilityHidden(true)       // decorative: VoiceOver reads the text instead

            Text(value)
                .font(.system(.title2, design: .rounded).weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)         // shrink a bit instead of cutting off long numbers

            Text(title)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)   // VoiceOver reads it as one item: "12, Verified Solves"
    }
}

#Preview {
    StatCard(title: "Total Solved", value: "12", systemImage: "checkmark.seal.fill", color: Theme.primary)
        .padding()
        .background(Theme.background)
}
