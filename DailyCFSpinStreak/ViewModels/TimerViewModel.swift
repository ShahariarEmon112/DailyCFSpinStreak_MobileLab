//
//  TimerViewModel.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The stopwatch used while solving a problem: Start, Pause, Resume, Finish.
//  It also remembers whether the hint was used for the current problem.
//
//  HOW WE MEASURE TIME (a good viva question!)
//  A naive timer adds +1 every second. That breaks easily: if the app goes
//  to the background, iOS stops our code and those seconds are lost.
//  Instead we remember two things:
//      accumulatedSeconds  = time from earlier running periods
//      runningSince        = the moment the current running period started
//  and calculate:  elapsed = accumulated + (now - runningSince)
//  The 1-second loop only refreshes the number on screen. If a tick is
//  missed, the time is still correct.
//
//  WHY THE TIMER SURVIVES NAVIGATION
//  This object is created once in MainTabView with @StateObject, not inside
//  the problem screen. So switching tabs or going back does NOT reset it.
//

import Foundation
import Combine

final class TimerViewModel: ObservableObject {
    // `private(set)`: views can READ these, but only this class can CHANGE them.
    @Published private(set) var elapsedSeconds = 0
    @Published private(set) var isRunning = false
    @Published private(set) var hasStarted = false
    /// True once the user tapped "Show Hint" for the current problem.
    @Published private(set) var hintUsed = false
    /// Why the timer paused by itself, e.g. "Paused because the app went to the background."
    @Published private(set) var autoPauseReason: String?

    /// Which problem this timer belongs to (opening a different problem starts fresh).
    private(set) var activeProblemId: String?

    private var accumulatedSeconds: TimeInterval = 0
    private var runningSince: Date?
    private var tickTask: Task<Void, Never>?   // the loop that refreshes the label

    /// The text on the big timer label, e.g. "05:42".
    var formattedTime: String { DisplayFormat.duration(elapsedSeconds) }

    // MARK: - One solving session

    /// Called when a problem screen appears.
    /// Same problem as before: keep the time. Different problem: start from zero.
    func prepare(for problem: Problem) {
        guard activeProblemId != problem.id else { return }
        reset()
        activeProblemId = problem.id
    }

    func start() {
        guard !isRunning else { return }   // pressing Start twice does nothing
        autoPauseReason = nil
        hasStarted = true
        isRunning = true
        runningSince = Date()              // remember when this running period began
        startTicking()
    }

    func pause() {
        guard isRunning, let runningSince else { return }
        // Bank the time of this running period, then stop.
        accumulatedSeconds += Date().timeIntervalSince(runningSince)
        self.runningSince = nil
        isRunning = false
        stopTicking()
        updateElapsed()
    }

    func resume() {
        start()   // resuming is just starting a new running period
    }

    /// A pause the APP decided on (user left the screen, or the app went to the
    /// background), not the user. We keep the reason so the screen can explain it.
    func pauseAutomatically(reason: String) {
        guard isRunning else { return }
        pause()
        autoPauseReason = reason
    }

    /// Stops the timer and returns the total solving time in seconds.
    /// The clock goes back to 0, but we remember the problem and the hint.
    func finish() -> Int {
        pause()
        let total = elapsedSeconds
        clearTime()
        return total
    }

    func useHint() {
        hintUsed = true
    }

    /// Full reset: clock, hint and problem. Used when a different problem is opened.
    func reset() {
        clearTime()
        hintUsed = false
        activeProblemId = nil
    }

    private func clearTime() {
        stopTicking()
        autoPauseReason = nil
        accumulatedSeconds = 0
        runningSince = nil
        elapsedSeconds = 0
        isRunning = false
        hasStarted = false
    }

    // MARK: - Screen refresh loop (async/await)

    /// Refreshes `elapsedSeconds` once per second while the timer runs.
    /// `Task.sleep` waits without blocking the app; cancelling the task stops the loop.
    private func startTicking() {
        stopTicking()
        tickTask = Task { [weak self] in   // weak self: don't keep the view model alive just for this loop
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                self?.updateElapsed()
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
    }

    /// elapsed = time banked earlier + time since the current period started.
    private func updateElapsed() {
        var total = accumulatedSeconds
        if let runningSince {
            total += Date().timeIntervalSince(runningSince)
        }
        elapsedSeconds = Int(total)
    }
}
