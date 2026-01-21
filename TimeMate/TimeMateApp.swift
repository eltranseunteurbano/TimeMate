//
//  TimeMateApp.swift
//  TimeMate
//
//  Created by Jaime David Burbano Montoya on 18/03/25.
//

import SwiftUI

@main
struct TimeMateApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            TimeMateAppView()
        }
    }
}
