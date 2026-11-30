# Daily Codeforces Spin Streak

An iOS app (SwiftUI + Firebase + Codeforces API) that helps competitive programmers keep a daily habit:
spin a random Codeforces problem, solve it against a timer, and keep a **verified** daily streak.

Built as a Mobile Computing lab mini-project.

## Progress

- [x] Step 1: Project inspection and plan
- [x] Step 2: SwiftUI UI and navigation (placeholder data)
- [x] Step 3: Firebase Authentication and Firestore
- [x] Step 4: Codeforces API and JSON parsing
- [x] Step 5: Spin, timer, hints, retry list, history with real data
- [x] Step 6: Accepted-submission verification and daily streak
- [x] Step 7: Review, polish and documentation

## Features

- Email/password accounts with Firebase Auth; the session survives app restarts
- **Spin** a random real Codeforces problem by rating range and topics (avoids problems you have already seen or solved)
- **Solve timer** with pause/resume/finish; auto-pauses when you leave the screen or the app goes to the background
- **Hidden tags** you can reveal as a hint (recorded in history)
- **Verified streak**: only an Accepted submission found through the Codeforces API counts; manual "Finish" never does
- **Retry list** with swipe-to-delete, **history** and **statistics**, all stored in Firestore

## Requirements

- Xcode with the iOS 18+ SDK (deployment target: **iOS 18.0**)
- A Firebase project with **Email/Password** sign-in and **Cloud Firestore** enabled

## Setup

1. Clone the repo and open `DailyCFSpinStreak.xcodeproj`.
2. **Add your own `GoogleService-Info.plist`.** It is git-ignored on purpose, so it is not in this repo.
   Download it from Firebase Console → Project settings → Your apps → iOS app, and place it in
   `DailyCFSpinStreak/Resources/` (or drag it into `Resources` in Xcode).
3. Xcode resolves the Firebase Swift package automatically (FirebaseAuth, FirebaseCore, FirebaseFirestore).
4. Choose an iPhone simulator and press **Run** (⌘R).

## Firebase configuration

1. Firebase Console → **Authentication** → Sign-in method → enable **Email/Password**.
2. Firebase Console → **Firestore Database** → Create database.
3. Firestore → **Rules**: paste the contents of [`firestore.rules`](firestore.rules) and click **Publish**
   (each user can only read/write their own data).
4. The iOS app's bundle ID in Firebase must match Xcode (`com.example.DailyCFSpinStreak`).

Firestore layout:

```
users/{uid}                      profile: name, email, cfHandle, currentStreak, longestStreak, verifiedDays
users/{uid}/history/{problemId}  one solve attempt (doc id = problem id, e.g. "4A")
users/{uid}/retry/{problemId}    saved problem + addedAt
```

## Folder structure (MVVM)

```
DailyCFSpinStreak/
├── App/                         DailyCFSpinStreakApp, ContentView, MainTabView
├── Core/                        Theme (+ cardStyle, alerts, DisplayFormat)
├── Models/                      Problem, AppUser, SolveHistory, UserStats, Submission, CodeforcesResponse
├── ViewModels/                  Authentication, Problem, Timer, Statistics
├── Services/                    FirebaseService, CodeforcesAPIService, StreakService
├── Views/                       Auth, Dashboard, Spin, History, Retry, Profile
├── Components/                  Reusable UI views (cards, buttons, chips, SafariView...)
├── PreviewContent/              SampleData (Xcode previews only)
└── Resources/                   Assets.xcassets, GoogleService-Info.plist (git-ignored)
```
