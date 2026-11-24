//
//  Theme.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The app's "style guide" in code: every color, the card look, and a few
//  small helpers used by many screens. Change a color here and the whole
//  app updates, so no screen has its own random colors.
//

import SwiftUI

enum Theme {
    // MARK: Colors (dark "coding practice" palette)
    static let background    = Color(hex: 0x0F172A)   // app background (deep navy)
    static let card          = Color(hex: 0x192134)   // card and list-row background
    static let cardBorder    = Color.white.opacity(0.08)
    static let primary       = Color(hex: 0x22C55E)   // green = success / main actions
    static let streak        = Color(hex: 0xF59E0B)   // amber = the streak flame
    static let info          = Color(hex: 0x38BDF8)   // blue = neutral information
    static let danger        = Color(hex: 0xEF4444)   // red = delete / logout / errors
    static let textPrimary   = Color(hex: 0xF8FAFC)   // main text (almost white)
    static let textSecondary = Color(hex: 0x94A3B8)   // softer grey text

    // MARK: Layout
    static let cornerRadius: CGFloat = 16
    static let padding: CGFloat = 16

    /// Codeforces-style color for a rating: grey for easy problems, red for very hard ones.
    static func ratingColor(_ rating: Int?) -> Color {
        guard let rating else { return textSecondary }   // unrated
        switch rating {
        case ..<1200: return Color(hex: 0xA3A3A3)   // grey
        case ..<1400: return Color(hex: 0x4ADE80)   // green
        case ..<1600: return Color(hex: 0x22D3EE)   // cyan
        case ..<1900: return Color(hex: 0x60A5FA)   // blue
        case ..<2100: return Color(hex: 0xC084FC)   // violet
        case ..<2400: return Color(hex: 0xFB923C)   // orange
        default:      return Color(hex: 0xF87171)   // red
        }
    }
}

// MARK: - Make a Color from a hex number, e.g. Color(hex: 0x22C55E)
extension Color {
    init(hex: UInt32) {
        // Pull the red, green and blue parts out of the number (each is 0...255),
        // then turn them into 0.0...1.0 values that SwiftUI expects.
        let red   = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue  = Double(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }
}

// MARK: - The card look, written once as a custom ViewModifier
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Theme.padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(Theme.cardBorder, lineWidth: 1)
            )
    }
}

// MARK: - Handy shortcuts available on every view
extension View {
    /// Turns any view into a card. Usage: `Text("Hi").cardStyle()`
    func cardStyle() -> some View {
        modifier(CardStyle())
    }

    /// Fills the whole screen (even behind the notch and home bar) with our background color.
    func screenBackground() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background.ignoresSafeArea())
    }

    /// Shows an Alert with `title` whenever `message` is not nil,
    /// and sets it back to nil when the user taps OK.
    /// Usage: `.messageAlert("Verification", $viewModel.verificationMessage)`
    func messageAlert(_ title: String, _ message: Binding<String?>) -> some View {
        // Alerts need a true/false Binding, so we build one from the optional text.
        let isPresented = Binding<Bool>(
            get: { message.wrappedValue != nil },
            set: { newValue in if !newValue { message.wrappedValue = nil } }
        )
        return alert(title, isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }

    /// The standard error alert used across the app.
    /// Usage: `.errorAlert($viewModel.errorMessage)`
    func errorAlert(_ message: Binding<String?>) -> some View {
        messageAlert("Something went wrong", message)
    }
}

// MARK: - Small text-formatting helpers used by several screens
enum DisplayFormat {
    /// Seconds → clock text. 125 → "02:05", 3725 → "1:02:05"
    static func duration(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Date → short text like "13 Nov 2026" (follows the phone's language).
    static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year())
    }
}
