//
//  FormField.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  A text box with a visible label above it and an icon inside it.
//  Used on the Login and Register screens.
//
//  WHY IT'S GENERIC (<Content: View>)
//  The same box can hold a TextField (for email) or a SecureField (for a
//  password). The caller decides what goes inside, using a @ViewBuilder.
//

import SwiftUI

struct FormField<Content: View>: View {
    let title: String              // label shown above the box, e.g. "Email"
    let systemImage: String        // icon shown inside the box
    @ViewBuilder let content: Content   // the actual input field

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // A real label above the field (better than a placeholder that disappears while typing).
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)

            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 20)
                    .accessibilityHidden(true)
                content
                    .foregroundStyle(Theme.textPrimary)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Theme.cardBorder, lineWidth: 1)
            )
        }
    }
}

#Preview {
    FormField(title: "Email", systemImage: "envelope") {
        TextField("you@example.com", text: .constant(""))
    }
    .padding()
    .background(Theme.background)
}
