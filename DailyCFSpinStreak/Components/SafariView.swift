//
//  SafariView.swift
//  DailyCFSpinStreak
//
//  WHAT THIS FILE DOES
//  Opens a web page INSIDE our app (using SFSafariViewController), so the user
//  can read the problem statement without leaving the app.
//  Bonus: because the app never goes to the background, the solve timer keeps running.
//
//  WHY THE "Representable"?
//  SFSafariViewController comes from UIKit, the older iOS UI framework.
//  `UIViewControllerRepresentable` is the official bridge that lets SwiftUI
//  show a UIKit screen.
//

import SwiftUI
import SafariServices

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    // SwiftUI calls this once to create the UIKit screen.
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    // SwiftUI calls this when its state changes. The page never changes, so there's nothing to do.
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
