#if os(iOS)
import BackgroundTasks
import Foundation

/// Schedules the iOS background app refresh that keeps filter lists current.
/// The task itself is handled by the `.backgroundTask(.appRefresh)` scene modifier.
enum BackgroundRefresh {
    /// Must match `BGTaskSchedulerPermittedIdentifiers` in Info.plist.
    static let taskIdentifier = "com.eldartutnjic.Cordon.refresh"

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 12 * 60 * 60)
        // Fails in the simulator and when Background App Refresh is off; the next
        // launch or foreground update covers it.
        try? BGTaskScheduler.shared.submit(request)
    }
}
#endif
