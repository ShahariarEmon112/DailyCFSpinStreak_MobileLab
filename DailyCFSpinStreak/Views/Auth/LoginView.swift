//
//  LoginView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The login screen: email + password, a Log In button, and a link to Register.
//  It doesn't log in by itself. It just hands the typed values to the
//  AuthenticationViewModel, which talks to Firebase.
//

import SwiftUI

struct LoginView: View {
    // @ObservedObject: ContentView owns this view model; this screen only watches it.
    @ObservedObject var authVM: AuthenticationViewModel

    // @State: simple values that belong only to this screen (what the user types).
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {   // scrollable, so the keyboard never hides the button on small phones
            VStack(spacing: 28) {
                AppHeader(subtitle: "Spin a problem. Solve it. Keep the streak.")

                VStack(spacing: 16) {
                    FormField(title: "Email", systemImage: "envelope") {
                        TextField("you@example.com", text: $email)   // $email = two-way binding to the @State
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)          // lets iOS suggest saved emails
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    FormField(title: "Password", systemImage: "lock") {
                        SecureField("At least 6 characters", text: $password)   // SecureField hides the characters
                            .textContentType(.password)
                    }
                }

                PrimaryButton(title: "Log In", systemImage: "arrow.right.circle.fill",
                              isLoading: authVM.isLoading) {
                    // Button actions can't be async, so we start a Task to call the async login.
                    Task { await authVM.login(email: email, password: password) }
                }

                // Pushes the Register screen onto the NavigationStack.
                NavigationLink {
                    RegisterView(authVM: authVM)
                } label: {
                    HStack(spacing: 4) {
                        Text("Don't have an account?")
                            .foregroundStyle(Theme.textSecondary)
                        Text("Register")
                            .fontWeight(.bold)
                            .foregroundStyle(Theme.primary)
                    }
                    .font(.subheadline)
                    .frame(minHeight: 44)
                }
            }
            .padding(24)
        }
        .screenBackground()
        .errorAlert($authVM.errorMessage)   // shows Firebase / validation errors
    }
}

/// The flame logo + app name, shared by Login and Register.
struct AppHeader: View {
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "flame.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.streak)
                .padding(.top, 32)
                .accessibilityHidden(true)
            Text("CF Spin Streak")
                .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                .foregroundStyle(Theme.textPrimary)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }
}

#Preview {
    NavigationStack {
        LoginView(authVM: AuthenticationViewModel())
    }
    .preferredColorScheme(.dark)
}
