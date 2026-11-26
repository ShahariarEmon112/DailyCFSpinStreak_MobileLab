//
//  RegisterView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Sign-up screen: name, email, password and password confirmation.
//  When registration succeeds, the view model sets `currentUser`, and
//  ContentView automatically swaps this whole flow for the main tabs.
//  We don't need to navigate anywhere by hand.
//

import SwiftUI

struct RegisterView: View {
    @ObservedObject var authVM: AuthenticationViewModel

    // What the user types. Each field has its own @State.
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                AppHeader(subtitle: "Create your account to start a streak.")

                VStack(spacing: 16) {
                    FormField(title: "Name", systemImage: "person") {
                        TextField("Your name", text: $name)
                            .textContentType(.name)
                    }
                    FormField(title: "Email", systemImage: "envelope") {
                        TextField("you@example.com", text: $email)
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    FormField(title: "Password", systemImage: "lock") {
                        SecureField("At least 6 characters", text: $password)
                            .textContentType(.newPassword)
                    }
                    FormField(title: "Confirm Password", systemImage: "lock.rotation") {
                        SecureField("Type the password again", text: $confirmPassword)
                            .textContentType(.newPassword)
                    }
                }

                PrimaryButton(title: "Create Account", systemImage: "person.badge.plus",
                              isLoading: authVM.isLoading) {
                    // All the checks (empty name, short password, mismatch) happen in the view model.
                    Task {
                        await authVM.register(name: name, email: email,
                                              password: password, confirmPassword: confirmPassword)
                    }
                }
            }
            .padding(24)
        }
        .screenBackground()
        .navigationTitle("Register")
        .navigationBarTitleDisplayMode(.inline)
        .errorAlert($authVM.errorMessage)
    }
}

#Preview {
    NavigationStack {
        RegisterView(authVM: AuthenticationViewModel())
    }
    .preferredColorScheme(.dark)
}
