//
//  AuthenticationViewModel.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Everything about the user's account: register, login, logout, staying
//  logged in after a restart, connecting a Codeforces handle, and keeping
//  the streak number up to date.
//
//  HOW THE SCREENS USE IT (MVVM)
//  Views (Login, Register, Profile, Dashboard) never talk to Firebase.
//  They call functions here, and they watch the @Published properties.
//  When `currentUser` changes, SwiftUI redraws every screen that shows it.
//

import Foundation
import Combine
import FirebaseAuth   // only needed for AuthErrorCode (to show friendly error messages)

final class AuthenticationViewModel: ObservableObject {
    // @Published: every view observing this object redraws when one of these changes.
    @Published var currentUser: AppUser?        // nil = nobody is logged in
    @Published var isLoading = false            // shows spinners on buttons
    /// True while we check for a saved login at app start (ContentView shows a splash).
    @Published var isCheckingSession = true
    @Published var errorMessage: String?        // non-nil = show an error alert

    var isLoggedIn: Bool { currentUser != nil }

    private let firebase = FirebaseService.shared
    private let api = CodeforcesAPIService.shared

    // MARK: - Staying logged in (session persistence)

    /// Called once by ContentView when the app starts.
    /// Firebase remembers the login on the device. If someone is still signed in,
    /// we load their profile from Firestore so they can skip the Login screen.
    func restoreSession() async {
        if let uid = firebase.currentUserId {
            await loadProfile(uid: uid, email: firebase.currentUserEmail ?? "")
        }
        isCheckingSession = false
    }

    // MARK: - Input checks (shared by Login and Register)

    /// Returns an error message if something is wrong, or nil if the input looks fine.
    /// We check this BEFORE calling Firebase, so the user gets instant feedback.
    func validate(email: String, password: String) -> String? {
        if email.trimmingCharacters(in: .whitespaces).isEmpty || !email.contains("@") {
            return "Please enter a valid email address."
        }
        if password.count < 6 {
            return "Password must be at least 6 characters."   // Firebase's own minimum
        }
        return nil
    }

    // MARK: - Actions (async because they wait for Firebase over the network)

    func login(email: String, password: String) async {
        let email = email.trimmingCharacters(in: .whitespaces)
        if let error = validate(email: email, password: password) {
            errorMessage = error
            return
        }

        isLoading = true
        defer { isLoading = false }   // `defer` runs when the function ends, success OR error, so the spinner never gets stuck

        do {
            let uid = try await firebase.login(email: email, password: password)
            await loadProfile(uid: uid, email: email)   // setting currentUser takes us to the tabs
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    func register(name: String, email: String, password: String, confirmPassword: String) async {
        let name = name.trimmingCharacters(in: .whitespaces)
        let email = email.trimmingCharacters(in: .whitespaces)

        // Quick checks first: no point calling Firebase with bad input.
        if name.isEmpty {
            errorMessage = "Please enter your name."
            return
        }
        if let error = validate(email: email, password: password) {
            errorMessage = error
            return
        }
        if password != confirmPassword {
            errorMessage = "Passwords do not match."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            // 1. Create the login account in Firebase Auth.
            let uid = try await firebase.register(email: email, password: password)
            // 2. Create the profile document users/{uid} in Firestore (streak starts at 0).
            let newUser = AppUser(id: uid, name: name, email: email)
            try await firebase.saveUserProfile(newUser)
            // 3. We are logged in, so ContentView switches to the main tabs automatically.
            currentUser = newUser
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    func logout() {
        do {
            try firebase.logout()
            currentUser = nil   // ContentView sees this and shows the Login screen again
        } catch {
            errorMessage = "Could not log out: \(error.localizedDescription)"
        }
    }

    /// First asks Codeforces whether the handle exists, then saves it to Firestore.
    /// This way a typo like "toursit" can never be saved.
    func connectHandle(_ handle: String) async {
        let trimmed = handle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            errorMessage = "Please enter your Codeforces handle."
            return
        }
        guard let uid = currentUser?.id else { return }

        isLoading = true
        defer { isLoading = false }

        // 1. Does this handle exist? (user.info answers FAILED for unknown handles.)
        let codeforcesUser: CodeforcesUser
        do {
            codeforcesUser = try await api.fetchUser(handle: trimmed)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        // 2. Save it with the official capitalisation (e.g. "Tourist" becomes "tourist").
        do {
            try await firebase.updateHandle(uid: uid, handle: codeforcesUser.handle)
            currentUser?.cfHandle = codeforcesUser.handle
        } catch {
            errorMessage = "Could not save handle: \(error.localizedDescription)"
        }
    }

    /// The saved streak number can be out of date. For example, if the user
    /// skipped yesterday, the streak should now be 0. We recalculate it from
    /// `verifiedDays` and save it only if it actually changed.
    func refreshStreak() async {
        guard var user = currentUser else { return }
        let actualStreak = StreakService.currentStreak(verifiedDays: user.verifiedDays)
        guard actualStreak != user.currentStreak else { return }

        user.currentStreak = actualStreak
        currentUser = user
        // `try?` = if saving fails, it's not a big deal; we'll fix it next time.
        try? await firebase.updateStreak(uid: user.id,
                                         verifiedDays: user.verifiedDays,
                                         currentStreak: user.currentStreak,
                                         longestStreak: user.longestStreak)
    }

    // MARK: - Private helpers

    /// Reads users/{uid} from Firestore. If the document is missing (for example,
    /// the account was created in the Firebase console), we create a basic
    /// profile so the app still works.
    private func loadProfile(uid: String, email: String) async {
        do {
            if let profile = try await firebase.fetchUserProfile(uid: uid) {
                currentUser = profile
                await refreshStreak()
            } else {
                let fallbackName = email.split(separator: "@").first.map(String.init) ?? "Coder"
                let newUser = AppUser(id: uid, name: fallbackName, email: email)
                try await firebase.saveUserProfile(newUser)
                currentUser = newUser
            }
        } catch {
            errorMessage = "Could not load your profile: \(error.localizedDescription)"
        }
    }

    /// Firebase errors are technical ("ERROR_WRONG_PASSWORD"...).
    /// This turns the most common ones into messages a normal user understands.
    private func friendlyMessage(for error: Error) -> String {
        let nsError = error as NSError
        guard let code = AuthErrorCode(rawValue: nsError.code) else {
            return error.localizedDescription   // not an Auth error, so use the default text
        }
        switch code {
        case .wrongPassword, .invalidCredential, .userNotFound:
            return "Incorrect email or password."
        case .emailAlreadyInUse:
            return "An account with this email already exists. Try logging in."
        case .invalidEmail:
            return "That email address is not valid."
        case .weakPassword:
            return "Password is too weak. Use at least 6 characters."
        case .networkError:
            return "No internet connection. Please check your network and try again."
        case .tooManyRequests:
            return "Too many attempts. Please wait a moment and try again."
        default:
            return error.localizedDescription
        }
    }
}
