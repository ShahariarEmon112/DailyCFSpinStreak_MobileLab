# DailyCFSpinStreak — Project & Viva Explanation Guide

This document explains **every folder and file** in the `DailyCFSpinStreak` project, where each piece lives, how the pieces connect, and the **key viva/teacher questions** you can expect about the design and code.

---

## 1. Quick Project Summary

- **Goal:** Help competitive programmers build a daily Codeforces practice habit by spinning a random problem within chosen difficulty/topic filters, solving it against a stopwatch, saving tough problems to a retry list, and maintaining a **verified** daily streak.
- **Platform & Stack:** iOS 18.0+ • SwiftUI • Swift Concurrency (`async`/`await`) • Firebase Authentication & Cloud Firestore (via Swift Package Manager) • Codeforces Public REST API.
- **Architecture:** **MVVM** (Model–View–ViewModel) with a dedicated **Services** layer for Firebase, Codeforces networking, and pure streak calculations.

### High-Level Data Flow

```text
Views (SwiftUI screens & Components)
   │  observes @Published state / calls async actions
   ▼
ViewModels (Authentication, Problem, Timer, Statistics)
   │  orchestrates business logic & state
   ├──► Services (FirebaseService, CodeforcesAPIService, StreakService)
   │       │
   │       ├──► Firebase Auth & Firestore (users/{uid}, history, retry)
   │       └──► Codeforces API (problemset.problems, user.info, user.status)
   ▼
Models (AppUser, Problem, SolveHistory, Submission, UserStats, CodeforcesResponse)
```

---

## 2. Folder & File Map (Where Everything Is Located)

### Root Directory (`DailyCFSpinStreak/`)

| File / Folder | Purpose & Key Points |
|---|---|
| `README.md` | Project overview, features, Firebase setup steps, Firestore collection layout, and MVVM folder tree. |
| `firestore.rules` | Cloud Firestore security rules. Ensures `allow read, write: if request.auth != null && request.auth.uid == userId;` on `users/{userId}/{document=**}`, so every user can only access their own profile, history, and retry list. |
| `.gitignore` | Ignores `GoogleService-Info.plist` (so Firebase project keys are not leaked), Xcode user state (`xcuserdata/`, `*.xcuserstate`), build folders (`DerivedData/`, `build/`), and macOS metadata (`.DS_Store`, `__MACOSX/`). |
| `DailyCFSpinStreak.xcodeproj/` | Xcode project file and workspace metadata. Inside `project.xcworkspace/xcshareddata/swiftpm/Package.resolved`, it locks Swift Package Manager dependencies (`firebase-ios-sdk` v13.1.1 and transitive packages). |

---

### `DailyCFSpinStreak/App/` — App Entry Point & Navigation Root

| File | Location | What It Does & Main Points |
|---|---|---|
| `DailyCFSpinStreakApp.swift` | `DailyCFSpinStreak/App/DailyCFSpinStreakApp.swift` | The `@main` entry point of the app. Uses `@UIApplicationDelegateAdaptor(AppDelegate.self)` to hook into UIKit's `application(_:didFinishLaunchingWithOptions:)` and call `FirebaseApp.configure()` before any Auth or Firestore call runs. Launches `ContentView()` inside a `WindowGroup`. |
| `ContentView.swift` | `DailyCFSpinStreak/App/ContentView.swift` | Root state-driven router ("traffic controller"). Owns `AuthenticationViewModel` via `@StateObject`. Automatically switches between: (1) `LoadingView("Signing you in...")` while `isCheckingSession` is true, (2) `MainTabView` if `isLoggedIn` (`currentUser != nil`), or (3) `LoginView` inside a `NavigationStack`. Calls `authVM.restoreSession()` on startup via `.task`, enforces `.preferredColorScheme(.dark)`, and sets `.tint(Theme.primary)`. |
| `MainTabView.swift` | `DailyCFSpinStreak/App/MainTabView.swift` | Hosts the 5-tab `TabView` (`Home`, `Spin`, `History`, `Retry`, `Profile`), each wrapped in its own `NavigationStack`. Creates and owns `ProblemViewModel`, `TimerViewModel`, and `StatisticsViewModel` as `@StateObject` so their state (e.g., running timer, loaded history, retry list) persists across tab switches. Loads Firestore `history` and `retryList` once in `.task`. |

---

### `DailyCFSpinStreak/Core/` — App-Wide Styling & Utilities

| File | Location | What It Does & Main Points |
|---|---|---|
| `Theme.swift` | `DailyCFSpinStreak/Core/Theme.swift` | Central design system and helpers: (1) `Theme` enum with dark navy palette (`background`, `card`, `primary`, `streak`, `info`, `danger`, etc.) and `ratingColor(_:)` matching Codeforces rating colors (grey `<1200` up to red `2400+`). (2) `Color(hex:)` initializer using bit-shifting. (3) `CardStyle` `ViewModifier` + `.cardStyle()`, `.screenBackground()`, `.messageAlert(_:_:)`, and `.errorAlert(_:)` `View` extensions to prevent duplicated styling/alert code. (4) `DisplayFormat` enum formatting seconds (`02:05` / `1:02:05`) and short dates. |

---

### `DailyCFSpinStreak/Models/` — Data Structures (`Codable` & `Identifiable`)

| File | Location | What It Does & Main Points |
|---|---|---|
| `AppUser.swift` | `DailyCFSpinStreak/Models/AppUser.swift` | Represents a user stored in Firestore at `users/{uid}` (`id`, `name`, `email`, `cfHandle`, `currentStreak`, `longestStreak`, `verifiedDays`, `createdAt`). Named `AppUser` to avoid colliding with FirebaseAuth's `User` class. `verifiedDays` stores unique `"yyyy-MM-dd"` strings so multiple solves on one day never double-count. |
| `Problem.swift` | `DailyCFSpinStreak/Models/Problem.swift` | Represents a Codeforces problem (`contestId`, `index`, `name`, `rating`, `tags`). Marked `nonisolated` + `Sendable` so it can be decoded on a background thread. Uses computed `id` (`"\(contestId ?? 0)\(index)"`, e.g., `"4A"`) as both SwiftUI `Identifiable` key and Firestore document ID (preventing duplicates). Builds `url` to `codeforces.com/problemset/problem/{contestId}/{index}`. |
| `SolveHistory.swift` | `DailyCFSpinStreak/Models/SolveHistory.swift` | Represents one entry in `users/{uid}/history/{problemId}` (`problem`, `durationSeconds`, `hintUsed`, `status`, `attemptedAt`, `verifiedAt`). Defines `SolveStatus` enum: `.attempted` (left before finishing), `.finished` (manual Finish — never counts for streak), and `.verified` (Confirmed AC on Codeforces — counts for streak). Computed `id` equals `problem.id` so re-attempting updates the same doc instead of duplicating. |
| `Submission.swift` | `DailyCFSpinStreak/Models/Submission.swift` | Decodes items from Codeforces `user.status` (`id`, `contestId`, `creationTimeSeconds`, `problem`, `verdict`). `isAccepted` checks `verdict == "OK"`. `submittedAt` converts Unix timestamp (`creationTimeSeconds`) into a Swift `Date`. |
| `UserStats.swift` | `DailyCFSpinStreak/Models/UserStats.swift` | Holds summary metrics (`verifiedSolved`, `manuallyFinished`, `averageSeconds`, `highestRating`, `hintSolves`). Not stored in Firestore; calculated dynamically via `UserStats.from(history:)` so stats can never go out of sync with history. |
| `CodeforcesResponse.swift` | `DailyCFSpinStreak/Models/CodeforcesResponse.swift` | Generic API response wrapper `CodeforcesResponse<T: Decodable & Sendable>` matching Codeforces' `{ status, comment, result }` envelope. Also defines `ProblemsetResult` (`problems: [Problem]`) and `CodeforcesUser` (`handle`, `rating`, `rank`). |

---

### `DailyCFSpinStreak/Services/` — Networking, Database & Business Logic

| File | Location | What It Does & Main Points |
|---|---|---|
| `FirebaseService.swift` | `DailyCFSpinStreak/Services/FirebaseService.swift` | Singleton (`FirebaseService.shared`) isolating all Firebase SDK calls (`FirebaseAuth` + `FirebaseFirestore`). Handles `register`, `login`, `logout`, `currentUserId`/`currentUserEmail`, and CRUD for `users/{uid}`, `users/{uid}/history/{problemId}`, and `users/{uid}/retry/{problemId}`. Uses `Firestore.Encoder()` and `snapshot.data(as:)` with `async`/`throws`. |
| `CodeforcesAPIService.swift` | `DailyCFSpinStreak/Services/CodeforcesAPIService.swift` | Singleton (`CodeforcesAPIService.shared`) handling all Codeforces REST calls (`problemset.problems`, `user.status`, `user.info`) via `URLSession.shared.data(from:)`. Caches ~10,000 problems in `cachedProblems` after the first spin. Decodes large JSON payloads off the main thread using `Task.detached(priority: .userInitiated)`. Auto-retries once after 2 seconds if Codeforces returns `"call limit"` rate limiting. Maps network/API errors to user-friendly `CodeforcesError` messages. |
| `StreakService.swift` | `DailyCFSpinStreak/Services/StreakService.swift` | Pure, stateless enum with zero network/Firebase dependencies. Uses a fixed `"en_US_POSIX"` `DateFormatter` (`"yyyy-MM-dd"`) in `TimeZone.autoupdatingCurrent` so day keys match the user's local calendar. `currentStreak(verifiedDays:today:)` counts consecutive days backwards—starting from today if solved, or from yesterday if today isn't solved yet (grace period until midnight). `longestStreak(verifiedDays:)` sorts unique day keys and scans consecutive runs. |

---

### `DailyCFSpinStreak/ViewModels/` — State & Coordination (`ObservableObject`)

| File | Location | What It Does & Main Points |
|---|---|---|
| `AuthenticationViewModel.swift` | `DailyCFSpinStreak/ViewModels/AuthenticationViewModel.swift` | Manages `currentUser`, `isLoading`, `isCheckingSession`, `errorMessage`. Validates email/password locally before hitting Firebase, maps `AuthErrorCode` to readable messages (`friendlyMessage(for:)`), restores saved login on startup (`restoreSession()`), verifies Codeforces handles via `user.info` before saving official capitalization (`connectHandle(_:)`), and recalculates expired streaks (`refreshStreak()`). |
| `ProblemViewModel.swift` | `DailyCFSpinStreak/ViewModels/ProblemViewModel.swift` | Controls Spin filters (`minRating`, `maxRating`, `selectedTags`, `availableTags`), ensures `minRating <= maxRating` (`fixRatingRange`), filters problems matching rating + all selected tags (`matchesFilters`), avoids problems already in history, solved on Codeforces (`loadSolvedProblems`), or currently displayed, and falls back with `infoMessage` if all candidates were seen. Also manages Firestore CRUD for `retryList` (`loadRetryList`, `addToRetryList`, swipe `removeFromRetryList`, and `removeSolvedProblem`). |
| `StatisticsViewModel.swift` | `DailyCFSpinStreak/ViewModels/StatisticsViewModel.swift` | Holds `history` (`[SolveHistory]`), `isVerifying`, `verificationMessage`, and computed `stats`, `seenProblemIds`, `attemptedTodayCount`. Saves `.attempted` (never downgrading `.finished` or `.verified`) and `.finished` (manual finish, never updates streak). Implements `verifySolve(...)`: fetches `user.status`, matches `contestId` + `index`, picks earliest `"OK"` verdict, saves `.verified` entry, adds local `dayKey` to `verifiedDays`, recomputes `currentStreak`/`longestStreak`, and persists to Firestore. |
| `TimerViewModel.swift` | `DailyCFSpinStreak/ViewModels/TimerViewModel.swift` | Manages the solve stopwatch (`elapsedSeconds`, `isRunning`, `hasStarted`, `hintUsed`, `autoPauseReason`, `activeProblemId`). Calculates elapsed time using `accumulatedSeconds + Date().timeIntervalSince(runningSince)` so backgrounding or dropped ticks never lose accuracy. Uses a cancellable async `Task` loop (`Task.sleep(for: .seconds(1))`) with `[weak self]` to refresh the UI without memory leaks. Supports `pauseAutomatically(reason:)`. |

---

### `DailyCFSpinStreak/Views/` — Feature Screens

| File | Location | What It Does & Main Points |
|---|---|---|
| `Auth/LoginView.swift` | `DailyCFSpinStreak/Views/Auth/LoginView.swift` | Email + password login form using `FormField`, `PrimaryButton`, and `NavigationLink` to `RegisterView`. Also defines the shared `AppHeader` (flame icon + title + subtitle). |
| `Auth/RegisterView.swift` | `DailyCFSpinStreak/Views/Auth/RegisterView.swift` | Account creation screen with name, email, password, and confirm password fields. Calls `authVM.register(...)`; once `currentUser` is set, `ContentView` automatically transitions to `MainTabView`. |
| `Dashboard/DashboardView.swift` | `DailyCFSpinStreak/Views/Dashboard/DashboardView.swift` | Home tab. Displays the prominent Streak Card (current streak, best streak, and whether today's verified solve is complete), a 2×2 `StatCard` grid (Verified Solves, Attempted Today, Avg. Solve Time, Highest Rating), and 4 Quick Action buttons using `@Binding var selectedTab` to switch tabs. Calls `authVM.refreshStreak()` on appear. |
| `Spin/SpinView.swift` | `DailyCFSpinStreak/Views/Spin/SpinView.swift` | Spin tab. Lets users pick `minRating`/`maxRating` with `Stepper`s (step 100), toggle topic `TagChip`s in a `LazyVGrid`, tap **Spin** to run `problemVM.spin(...)`, view the `ProblemCard` (with tags hidden), and navigate to `ProblemDetailView` via value-based `NavigationLink(value: problem)` + `.navigationDestination(for: Problem.self)`. Uses `.task(id: cfHandle)` to load solved problems whenever the handle changes. |
| `Spin/ProblemDetailView.swift` | `DailyCFSpinStreak/Views/Spin/ProblemDetailView.swift` | Solving screen (reachable from both Spin and Retry List). Shows status banner, `ProblemCard(showTags: timerVM.hintUsed)`, **Open Problem Statement** button (opens `SafariView` in `.sheet`), Hint card (`Show Hint`), `SolveTimerView` (passing `onFinish` closure), **Save to Retry List** button, and **Verify Accepted Submission** card. Handles lifecycle hooks: `.onAppear` prepares timer, `.onDisappear` and `.onChange(of: scenePhase)` (`== .background`) auto-pause and save `.attempted` progress. |
| `Spin/SolveTimerView.swift` | `DailyCFSpinStreak/Views/Spin/SolveTimerView.swift` | Pure UI stopwatch card displaying status chip (`Not started` / `Running` / `Paused`), monospaced `formattedTime`, `autoPauseReason` notice if applicable, and contextual `Start` / `Pause` / `Resume` / `Finish` buttons. |
| `History/HistoryView.swift` | `DailyCFSpinStreak/Views/History/HistoryView.swift` | History tab. Top section displays a 6-card statistics grid (`Verified Solves`, `Manual Finishes`, `Avg. Solve Time`, `Highest Rating`, `Current Streak`, `Best Streak`). Bottom section lists `SolveHistory` entries with loading/empty states and `.refreshable` pull-to-refresh. |
| `History/HistoryRowView.swift` | `DailyCFSpinStreak/Views/History/HistoryRowView.swift` | Single row in `HistoryView`: problem name, `RatingBadge`, tags, solve duration, verified/attempt date, color-coded status pill (`Attempted`, `Finished (manual)`, `Verified AC`), and optional `"Hint used"` chip. |
| `Retry/RetryListView.swift` | `DailyCFSpinStreak/Views/Retry/RetryListView.swift` | Retry tab. Lists saved problems with `EditButton()`, `.onDelete` swipe-to-delete, `.refreshable` pull-to-refresh, and `NavigationLink(value: problem)` to reopen any saved problem in `ProblemDetailView`. Keeps tags hidden in `RetryRow` to avoid spoiling hints. |
| `Profile/ProfileView.swift` | `DailyCFSpinStreak/Views/Profile/ProfileView.swift` | Profile tab built with SwiftUI `Form`. Shows account name/email, lets the user connect or update their Codeforces handle (validated against Codeforces API), and provides a destructive **Log Out** button with a confirmation `.alert`. |

---

### `DailyCFSpinStreak/Components/` — Reusable UI Building Blocks

| File | Location | What It Does & Main Points |
|---|---|---|
| `FormField.swift` | `DailyCFSpinStreak/Components/FormField.swift` | Generic container `FormField<Content: View>` using `@ViewBuilder` to wrap either a `TextField` or `SecureField` with a title label and leading SF Symbol icon. |
| `PrimaryButton.swift` | `DailyCFSpinStreak/Components/PrimaryButton.swift` | Defines `PrimaryButton` (filled button with optional `isLoading` spinner that disables taps), `PrimaryLabel` (shared visual style so `NavigationLink` looks identical to `PrimaryButton`), and `SecondaryButton` (outlined button). |
| `ProblemCard.swift` | `DailyCFSpinStreak/Components/ProblemCard.swift` | Displays problem ID, `RatingBadge`, wrapped title, contest/index metadata, and an adaptive `TagGrid` only when `showTags == true`. |
| `SafariView.swift` | `DailyCFSpinStreak/Components/SafariView.swift` | Bridges UIKit's `SFSafariViewController` into SwiftUI using `UIViewControllerRepresentable` so users can read Codeforces problem statements inside the app without backgrounding the app and pausing the timer. |
| `StatCard.swift` | `DailyCFSpinStreak/Components/StatCard.swift` | Reusable metric tile showing an SF Symbol icon, large rounded number (`.minimumScaleFactor(0.6)`), and label, grouped for VoiceOver with `.accessibilityElement(children: .combine)`. |
| `StateViews.swift` | `DailyCFSpinStreak/Components/StateViews.swift` | Reusable `EmptyStateView` (icon, title, guidance text) and `LoadingView` (`ProgressView` + message) so lists never show unexplained blank screens. |
| `TagChip.swift` | `DailyCFSpinStreak/Components/TagChip.swift` | Defines `TagChip` (capsule pill with selected/unselected styling) and `RatingBadge` (wraps `TagChip` using `Theme.ratingColor(_:)`). |

---

### `DailyCFSpinStreak/PreviewContent/` & `Resources/`

| File | Location | What It Does & Main Points |
|---|---|---|
| `SampleData.swift` | `DailyCFSpinStreak/PreviewContent/SampleData.swift` | Static mock problems (`Watermelon`, `Boredom`, etc.), a demo `AppUser` with a 3-day streak, and sample `SolveHistory` rows used strictly by `#Preview` blocks in Xcode so UI previews work offline without Firebase. |
| `GoogleService-Info.plist` | `DailyCFSpinStreak/Resources/GoogleService-Info.plist` | Firebase iOS configuration file linking the app to its Firebase project (API key, Project ID, Bundle ID). Git-ignored in `.gitignore`. |
| `Assets.xcassets/` | `DailyCFSpinStreak/Resources/Assets.xcassets/` | Xcode asset catalog containing `AccentColor` and `AppIcon` configuration JSONs. |

---

## 3. Most Likely Teacher / Viva Questions & Model Answers

### Q1. Why did you choose MVVM architecture, and how do SwiftUI views update automatically?
- **Answer:** In MVVM, **Views** handle only UI layout, **ViewModels** (`ObservableObject`) hold screen/app state (`@Published` properties) and business coordination, **Services** talk to Firebase/Codeforces, and **Models** define the data (`Codable`).
- Views declare `@StateObject` (when the view **creates and owns** the ViewModel, e.g., `ContentView` owning `AuthenticationViewModel` and `MainTabView` owning `ProblemViewModel`, `TimerViewModel`, `StatisticsViewModel`) or `@ObservedObject` (when a child view **watches** a ViewModel passed from a parent). Whenever a `@Published` property changes, SwiftUI automatically redraws the affected view.

### Q2. Why are `ProblemViewModel`, `TimerViewModel`, and `StatisticsViewModel` initialized in `MainTabView` instead of inside `SpinView` or `ProblemDetailView`?
- **Answer:** Creating them as `@StateObject` in `MainTabView` scopes their lifetime to the logged-in session. This ensures:
  1. The **solve timer does not reset** if the user navigates back or switches tabs.
  2. All tabs (`Dashboard`, `Spin`, `History`, `Retry`) share the **exact same live history and retry list** without duplicate Firestore fetches.

### Q3. Why does a SwiftUI app still have an `AppDelegate` in `DailyCFSpinStreakApp.swift`?
- **Answer:** Firebase requires `FirebaseApp.configure()` to run during app launch before any Auth or Firestore call. SwiftUI's `App` struct does not expose UIKit's `didFinishLaunchingWithOptions` callback directly, so we use `@UIApplicationDelegateAdaptor(AppDelegate.self)` — an example of the **Delegate Pattern** — to bridge that UIKit lifecycle hook into SwiftUI.

### Q4. How does the app keep users logged in across app restarts?
- **Answer:** Firebase Auth persists the signed-in session locally on the device. When `ContentView` launches, its `.task` modifier calls `authVM.restoreSession()`. While `isCheckingSession` is `true`, a loading view is shown; if `FirebaseService.shared.currentUserId` is non-nil, it loads `users/{uid}` from Firestore and switches straight to `MainTabView`.

### Q5. How do you ensure the "Verified Streak" cannot be cheated by tapping Finish?
- **Answer:**
  1. `SolveStatus` strictly separates `.finished` (manual Finish button) from `.verified` (Codeforces API verification).
  2. `recordFinished(...)` saves `.finished` to history and **never** touches `verifiedDays` or `currentStreak`.
  3. Only `StatisticsViewModel.verifySolve(...)` updates the streak: it queries `https://codeforces.com/api/user.status?handle=...`, filters for matching `contestId` and `index` with `verdict == "OK"`, takes the **earliest** Accepted submission, and checks if that problem is already `.verified` (preventing double verification).
  4. `verifiedDays` stores unique `"yyyy-MM-dd"` strings in the user's local timezone (`StreakService.dayKey`), so solving multiple problems on the same calendar day only counts as **1 streak day**.

### Q6. How does the streak calculation handle "today not solved yet" vs. a broken streak?
- **Answer:** In `StreakService.currentStreak(verifiedDays:today:)`:
  - If today's date key is in `verifiedDays`, it counts backwards starting from **today**.
  - If today's date key is **not** in `verifiedDays` yet, the user still has until midnight, so it checks starting from **yesterday** and counts backwards from there.
  - If neither today nor yesterday is in `verifiedDays`, the loop stops immediately and returns `0`.
  - Additionally, `DashboardView` calls `authVM.refreshStreak()` on appear so stale streak counts in Firestore drop to `0` automatically after a missed day.

### Q7. How does the Spin feature pick problems and avoid repeats?
- **Answer:**
  1. `CodeforcesAPIService.fetchProblems()` downloads the full problemset (~10,000 problems) once and caches it in `cachedProblems` in memory.
  2. `ProblemViewModel.matchesFilters(_:)` keeps rated problems within `minRating...maxRating` that contain **all** `selectedTags` (`selectedTags.isSubset(of: Set(problem.tagList))`).
  3. It filters out problems already in `seenProblemIds` (history), `solvedOnCodeforces` (fetched once per handle from `user.status`), and `currentProblem?.id`, then calls `.randomElement()`. If no fresh problems remain, it picks from all matching candidates and displays an `infoMessage`.

### Q8. How did you handle networking, Codeforces rate limits, and UI responsiveness?
- **Answer:**
  - All API calls use Swift Concurrency (`async`/`await`) with `URLSession.shared.data(from:)`, so the main UI thread never blocks.
  - Because `problemset.problems` returns several megabytes of JSON, `CodeforcesAPIService` decodes the JSON inside `Task.detached(priority: .userInitiated)` (which works cleanly because all Models are `nonisolated` and `Sendable`).
  - Codeforces enforces ~1 request per 2 seconds. If the API returns `"call limit"`, `CodeforcesAPIService.request` waits 2 seconds (`Task.sleep`) and automatically retries once.

### Q9. How does the Solve Timer stay accurate if the app goes to the background or the screen closes?
- **Answer:** Instead of incrementing a counter by `+1` every second (which drifts or stops when iOS suspends background tasks), `TimerViewModel` stores `accumulatedSeconds` + `runningSince: Date?` and computes `elapsedSeconds = Int(accumulatedSeconds + Date().timeIntervalSince(runningSince))`. The 1-second `Task.sleep` loop only refreshes the UI label.
- Additionally, `ProblemDetailView` observes `.onDisappear` and `@Environment(\.scenePhase)` (`scenePhase == .background`) to automatically pause the timer and save `.attempted` progress.

### Q10. Why did you wrap `SFSafariViewController` in `SafariView` instead of opening the problem in the external Safari app?
- **Answer:** Using `UIViewControllerRepresentable` (`SafariView`) presents Codeforces inside an in-app `.sheet`. Because the user never leaves the app, `scenePhase` remains `.active`, allowing the solve timer to keep running while reading the problem statement.

### Q11. How is Firestore structured and secured?
- **Answer:**
  - `users/{uid}` → `AppUser` document
  - `users/{uid}/history/{problemId}` → `SolveHistory` document (document ID = e.g. `"4A"` prevents duplicate entries for the same problem)
  - `users/{uid}/retry/{problemId}` → `Problem` document + `addedAt` timestamp
  - `firestore.rules` enforces `request.auth != null && request.auth.uid == userId`, preventing any user from reading or modifying another user's documents.
  - `GoogleService-Info.plist` is excluded via `.gitignore` so project configuration isn't committed to version control.

### Q12. Why are `UserStats` computed on the fly instead of stored in Firestore?
- **Answer:** Storing derived totals (`verifiedSolved`, `averageSeconds`, `highestRating`) separately in the database risks data inconsistency if a write partially fails. Computing `UserStats.from(history:)` directly from `StatisticsViewModel.history` guarantees a single source of truth.
