import UIKit
import SwiftUI

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Keep screen on to prevent device from sleeping
        UIApplication.shared.isIdleTimerDisabled = true
        return true
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        // Re-enable idle timer when app closes
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
