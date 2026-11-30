//
//  MainTabView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The bottom tab bar with our 5 sections: Home, Spin, History, Retry, Profile.
//  Each tab has its own NavigationStack, so going deeper in one tab doesn't
//  affect the others.
//
//  WHY THE VIEW MODELS ARE CREATED HERE
//  The problem, timer and statistics view models are created here with
//  @StateObject and shared with every tab. They live as long as the user is
//  logged in. That's why the solve timer keeps its value when you switch
//  tabs or go back, and why every tab sees the same data.
//

import SwiftUI

/// Names for each tab, so code (like the Dashboard buttons) can switch tabs.
enum AppTab: Hashable {
    case dashboard, spin, history, retry, profile
}

struct MainTabView: View {
    @ObservedObject var authVM: AuthenticationViewModel   // owned by ContentView

    // Created and owned here; passed down to the tabs as @ObservedObject.
    @StateObject private var problemVM = ProblemViewModel()
    @StateObject private var timerVM = TimerViewModel()
    @StateObject private var statsVM = StatisticsViewModel()

    @State private var selectedTab: AppTab = .dashboard   // which tab is showing

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "flame.fill", value: AppTab.dashboard) {
                NavigationStack {
                    // $selectedTab passes a @Binding, so the Dashboard's buttons can change the tab.
                    DashboardView(authVM: authVM, statsVM: statsVM, selectedTab: $selectedTab)
                }
            }

            Tab("Spin", systemImage: "dice.fill", value: AppTab.spin) {
                NavigationStack {
                    SpinView(authVM: authVM, problemVM: problemVM, timerVM: timerVM, statsVM: statsVM)
                }
            }

            Tab("History", systemImage: "clock.arrow.circlepath", value: AppTab.history) {
                NavigationStack {
                    HistoryView(authVM: authVM, statsVM: statsVM)
                }
            }

            Tab("Retry", systemImage: "bookmark.fill", value: AppTab.retry) {
                NavigationStack {
                    RetryListView(authVM: authVM, problemVM: problemVM, timerVM: timerVM, statsVM: statsVM)
                }
            }

            Tab("Profile", systemImage: "person.crop.circle", value: AppTab.profile) {
                NavigationStack {
                    ProfileView(authVM: authVM)
                }
            }
        }
        // Load the user's saved data from Firestore once, when the tabs first appear.
        .task {
            await statsVM.loadHistory()
            await problemVM.loadRetryList()
        }
    }
}

// No #Preview: MainTabView loads data from Firebase in `.task`,
// which only works in the simulator or on a real device.
