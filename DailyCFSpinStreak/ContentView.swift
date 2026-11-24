//
//  ContentView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  It's the "traffic controller" of the app. Depending on the login state it
//  shows one of three things:
//    • a small "Signing you in..." splash while we check for a saved login,
//    • the Login screen if nobody is logged in,
//    • the main tab bar (MainTabView) if a user is logged in.
//
//  HOW IT WORKS
//  ContentView owns the AuthenticationViewModel. Whenever `currentUser` changes
//  inside it (login, register, logout), SwiftUI redraws this view and the
//  correct screen appears automatically. We never "navigate" to the
//  dashboard by hand; the state decides.
//

import SwiftUI

struct ContentView: View {
    // @StateObject = this view CREATES and OWNS the view model.
    // SwiftUI keeps the same object alive even when the view redraws,
    // and we pass it down to the child screens that need it.
    @StateObject private var authVM = AuthenticationViewModel()

    var body: some View {
        Group {
            if authVM.isCheckingSession {
                // Step 1: app just opened, we are checking if someone is already logged in.
                LoadingView(message: "Signing you in...")
                    .screenBackground()
            } else if authVM.isLoggedIn {
                // Step 2a: logged in, show the 5 main tabs.
                MainTabView(authVM: authVM)
            } else {
                // Step 2b: not logged in, show Login (Register is pushed from there).
                NavigationStack {
                    LoginView(authVM: authVM)
                }
            }
        }
        .preferredColorScheme(.dark)   // the whole app uses our dark theme
        .tint(Theme.primary)           // default accent color for buttons/links
        // `.task` runs async code once when the view first appears.
        // Here it restores the saved Firebase login (session persistence).
        .task {
            await authVM.restoreSession()
        }
    }
}

// No #Preview here on purpose: ContentView talks to Firebase, which only works
// in the simulator or on a real device. Every other screen has its own preview.
