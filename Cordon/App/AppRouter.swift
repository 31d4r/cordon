import Observation

/// Owns navigation state only. Session-only; nothing here is persisted.
@MainActor
@Observable
final class AppRouter {
    var showsSetup = false
    var selectedTab: AppTab = .overview
    var settingsPath: [SettingsRoute] = []
}
