//
//  DailyCFSpinStreakApp.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  This is where the app starts. iOS looks for the type marked `@main` and
//  runs it first. We use it for two things:
//    1. Start Firebase as soon as the app launches (in AppDelegate).
//    2. Show the first screen, ContentView.
//
//  WHY AN AppDelegate IN A SwiftUI APP?
//  Firebase's official setup asks us to call `FirebaseApp.configure()` when the
//  app finishes launching. SwiftUI apps don't have that hook by default, so we
//  borrow it from UIKit with `@UIApplicationDelegateAdaptor`.
//  This is our example of the DELEGATE PATTERN: iOS "delegates" (hands over)
//  app events to our AppDelegate object, and we decide what to do with them.
//

import SwiftUI
import UIKit
import FirebaseCore

/// Receives app-level events from iOS. We only care about "the app finished launching".
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Reads GoogleService-Info.plist and connects the app to our Firebase project.
        // It must run before any Auth or Firestore call, which is why it lives here.
        FirebaseApp.configure()
        return true
    }
}

@main
struct DailyCFSpinStreakApp: App {
    // Tells SwiftUI: "create an AppDelegate and forward app events to it".
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // WindowGroup = the app's main window. Everything starts at ContentView.
        WindowGroup {
            ContentView()
        }
    }
}
