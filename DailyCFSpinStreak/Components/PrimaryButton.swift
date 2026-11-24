//
//  PrimaryButton.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Our two reusable button styles:
//    • PrimaryButton   - big filled button for the main action (Log In, Spin, Finish...)
//    • SecondaryButton - outlined button for less important actions (Save to Retry List...)
//  Making them reusable components means every button in the app looks the same,
//  and we only style them once.
//

import SwiftUI

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil       // optional SF Symbol icon
    var color: Color = Theme.primary
    var isLoading: Bool = false          // true = show a spinner and block taps
    let action: () -> Void               // what happens when the button is tapped

    var body: some View {
        Button(action: action) {
            PrimaryLabel(title: title, systemImage: systemImage, color: color, isLoading: isLoading)
        }
        .disabled(isLoading)   // prevents double taps while waiting for the network
    }
}

/// The filled look of PrimaryButton on its own, so a NavigationLink can look
/// exactly like a button too (used for "Start Solving").
struct PrimaryLabel: View {
    let title: String
    var systemImage: String? = nil
    var color: Color = Theme.primary
    var isLoading: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            if isLoading {
                ProgressView()                  // the small spinning wheel
                    .tint(Theme.background)
            } else if let systemImage {
                Image(systemName: systemImage)
            }
            Text(title)
                .fontWeight(.bold)
        }
        .frame(maxWidth: .infinity, minHeight: 50)   // full width, tall enough to tap easily (Apple asks for 44pt+)
        .foregroundStyle(Theme.background)
        .background(color)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

/// Outlined button for secondary actions (e.g. "Save to Retry List").
struct SecondaryButton: View {
    let title: String
    var systemImage: String? = nil
    var color: Color = Theme.info
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                Text(title).fontWeight(.semibold)
            } icon: {
                if let systemImage { Image(systemName: systemImage) }
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .foregroundStyle(color)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(color.opacity(0.6), lineWidth: 1.5)
            )
        }
    }
}

#Preview {
    VStack {
        PrimaryButton(title: "Spin", systemImage: "dice.fill") {}
        PrimaryButton(title: "Loading", isLoading: true) {}
        SecondaryButton(title: "Save to Retry", systemImage: "bookmark") {}
    }
    .padding()
    .background(Theme.background)
}
