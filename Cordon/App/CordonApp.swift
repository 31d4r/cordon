import SwiftUI

@main
struct CordonApp: App {
    @State private var model = AppModel.live()
    @State private var language = LanguageSettings()
    @State private var supportStore = SupportStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(language)
                .environment(supportStore)
                .environment(\.locale, language.locale)
                .environment(\.layoutDirection, language.layoutDirection)
                .task { await model.start() }
                .task {
                    // Starts the StoreKit transaction listener and reads the Supporter entitlement.
                    await supportStore.start()
                }
                #if os(macOS)
                .task { await refreshBlockerStatesOnActivation() }
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 920, height: 640)
        #endif
        #if os(iOS)
        .backgroundTask(.appRefresh(BackgroundRefresh.taskIdentifier)) { [model] in
            await model.performBackgroundRefresh()
        }
        #endif
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                language.reload()
                Task { await model.refreshBlockerStates() }
            case .background:
                #if os(iOS)
                BackgroundRefresh.schedule()
                #endif
            case .inactive:
                break
            @unknown default:
                break
            }
        }
    }

    #if os(macOS)
    /// scenePhase doesn't reliably follow app activation on macOS, so also listen for it.
    /// Coming back from Safari's settings then shows the new blocker state right away.
    private func refreshBlockerStatesOnActivation() async {
        for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
            await model.refreshBlockerStates()
        }
    }
    #endif
}
