#if os(macOS)
import SwiftUI

@MainActor
@Observable
final class MenuBarSettings {
    // A missing value means the user hasn't answered the first-close question.
    private let key = "showInMenuBar"
    private(set) var choice: Bool?

    init() {
        choice = UserDefaults.standard.object(forKey: key) as? Bool
    }

    var isEnabled: Bool {
        get { choice == true }
        set {
            guard NSApp.setActivationPolicy(newValue ? .accessory : .regular) else { return }
            choice = newValue
            UserDefaults.standard.set(newValue, forKey: key)
        }
    }
}

@MainActor
final class MacAppDelegate: NSObject, NSApplicationDelegate {
    let menuBar = MenuBarSettings()
    let model = AppModel.live()
    let language = LanguageSettings()
    let supportStore = SupportStore()
    let router = AppRouter()

    func applicationWillFinishLaunching(_ notification: Notification) {
        if menuBar.isEnabled {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await model.start() }
        Task { await supportStore.start() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        language.reload()
        Task { await model.refreshBlockerStates() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
#endif
