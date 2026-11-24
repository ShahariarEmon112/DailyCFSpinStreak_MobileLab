//
//  StateViews.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Two reusable "status" screens, so every list behaves the same way:
//    • EmptyStateView - shown when there's nothing to display yet
//                       (e.g. "No saved problems").
//    • LoadingView    - a spinner with a message while data is loading.
//  A blank screen confuses users; these always tell them what's going on.
//

import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String          // a hint about what to do next

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(Theme.textSecondary)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct LoadingView: View {
    var message: String = "Loading..."

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()               // iOS's standard spinner
                .controlSize(.large)
                .tint(Theme.primary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    VStack {
        EmptyStateView(systemImage: "bookmark", title: "No saved problems",
                       message: "Problems you save for later appear here.")
        LoadingView()
    }
    .background(Theme.background)
}
