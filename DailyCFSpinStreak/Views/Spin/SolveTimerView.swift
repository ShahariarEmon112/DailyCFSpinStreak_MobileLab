//
//  SolveTimerView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  The stopwatch card on the solving screen: a big time label plus
//  Start / Pause / Resume / Finish buttons.
//  It holds no timer logic itself. It only SHOWS the TimerViewModel and
//  calls its functions (this is MVVM: the view stays "dumb").
//

import SwiftUI

struct SolveTimerView: View {
    @ObservedObject var timerVM: TimerViewModel
    /// What to do when Finish is tapped. The parent screen decides (it saves the result).
    let onFinish: () -> Void

    // Small text + color for the status chip in the corner.
    private var statusText: String {
        if timerVM.isRunning { return "Running" }
        return timerVM.hasStarted ? "Paused" : "Not started"
    }

    private var statusColor: Color {
        if timerVM.isRunning { return Theme.primary }
        return timerVM.hasStarted ? Theme.streak : Theme.textSecondary
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Solve Timer", systemImage: "timer")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                TagChip(text: statusText, color: statusColor)
            }

            // The big clock. Monospaced digits stop the numbers from "jumping" as they change.
            Text(timerVM.formattedTime)
                .font(.system(size: 52, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity)
                .accessibilityLabel("Elapsed time \(timerVM.formattedTime)")

            // If the app paused the timer by itself, tell the user why.
            if let reason = timerVM.autoPauseReason {
                Label(reason, systemImage: "pause.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.streak)
            }

            // Which buttons to show depends on the timer's state.
            HStack(spacing: 12) {
                if !timerVM.hasStarted {
                    PrimaryButton(title: "Start", systemImage: "play.fill") {
                        timerVM.start()
                    }
                } else {
                    if timerVM.isRunning {
                        PrimaryButton(title: "Pause", systemImage: "pause.fill", color: Theme.streak) {
                            timerVM.pause()
                        }
                    } else {
                        PrimaryButton(title: "Resume", systemImage: "play.fill") {
                            timerVM.resume()
                        }
                    }
                    PrimaryButton(title: "Finish", systemImage: "flag.checkered", color: Theme.info) {
                        onFinish()
                    }
                }
            }
        }
        .cardStyle()
    }
}

#Preview {
    SolveTimerView(timerVM: TimerViewModel(), onFinish: {})
        .padding()
        .background(Theme.background)
        .preferredColorScheme(.dark)
}
