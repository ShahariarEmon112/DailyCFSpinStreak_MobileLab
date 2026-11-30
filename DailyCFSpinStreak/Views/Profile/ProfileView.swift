//
//  ProfileView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The Profile tab:
//    • shows the account's name and email,
//    • connects a Codeforces handle (we check with Codeforces that it exists),
//    • logs out (after asking "Are you sure?").
//  Built with Form + Section, the standard iOS "settings" layout.
//

import SwiftUI

struct ProfileView: View {
    @ObservedObject var authVM: AuthenticationViewModel

    @State private var handleInput = ""            // what the user types in the handle box
    @State private var showLogoutConfirm = false   // controls the "Log out?" alert

    private var user: AppUser? { authVM.currentUser }

    var body: some View {
        Form {
            Section("Account") {
                LabeledContent("Name", value: user?.name ?? "—")
                LabeledContent("Email", value: user?.email ?? "—")
            }
            .listRowBackground(Theme.card)

            Section {
                if let handle = user?.cfHandle {
                    LabeledContent("Connected handle") {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text(handle)
                        }
                        .foregroundStyle(Theme.primary)
                    }
                }
                TextField("Codeforces handle (e.g. tourist)", text: $handleInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button {
                    Task { await authVM.connectHandle(handleInput) }
                } label: {
                    HStack {
                        Text(user?.cfHandle == nil ? "Connect Handle" : "Update Handle")
                        if authVM.isLoading {
                            Spacer()
                            ProgressView()   // small spinner while we ask Codeforces
                        }
                    }
                }
                // Can't tap it with an empty box, or while a request is already running.
                .disabled(handleInput.trimmingCharacters(in: .whitespaces).isEmpty || authVM.isLoading)
            } header: {
                Text("Codeforces")
            } footer: {
                Text("Your handle is used to check for accepted submissions. Only verified solves count toward your streak.")
            }
            .listRowBackground(Theme.card)

            Section {
                Button("Log Out", role: .destructive) {   // .destructive makes it red
                    showLogoutConfirm = true
                }
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Profile")
        .onAppear {
            // Pre-fill the box with the saved handle, if there is one.
            handleInput = user?.cfHandle ?? ""
        }
        // Ask before logging out, so a stray tap can't log the user out.
        .alert("Log out?", isPresented: $showLogoutConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Log Out", role: .destructive) { authVM.logout() }
        } message: {
            Text("You can log back in any time. Your data stays saved.")
        }
        .errorAlert($authVM.errorMessage)
    }
}

#Preview {
    let authVM = AuthenticationViewModel()
    authVM.currentUser = SampleData.user
    return NavigationStack {
        ProfileView(authVM: authVM)
    }
    .preferredColorScheme(.dark)
}
