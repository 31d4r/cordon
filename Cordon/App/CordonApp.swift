import SwiftUI

@main
struct CordonApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(MacAppDelegate.self) private var app

    var body: some Scene {
        @Bindable var menuBar = app.menuBar
        Window("Cordon", id: "main") {
            RootView(router: app.router)
                .dismissalConfirmationDialog("Keep Cordon in the menu bar?", shouldPresent: menuBar.choice == nil) {
                    Button("Move to Menu Bar") { menuBar.isEnabled = true }
                    Button("Keep in Dock") { menuBar.isEnabled = false }
                } message: {
                    Text("Hide Cordon from the Dock and access it from the menu bar.")
                }
                .environment(menuBar)
                .environment(app.model)
                .environment(app.language)
                .environment(app.supportStore)
                .environment(\.locale, app.language.locale)
                .environment(\.layoutDirection, app.language.layoutDirection)
        }
        .defaultSize(width: 920, height: 640)
        .defaultLaunchBehavior(menuBar.isEnabled ? .suppressed : .presented)
        .restorationBehavior(menuBar.isEnabled ? .disabled : .automatic)

        MenuBarExtra("Cordon", systemImage: "shield.lefthalf.filled", isInserted: $menuBar.isEnabled) {
            OverviewView(inMenuBar: true)
                .environment(app.model)
                .environment(app.router)
                .environment(\.locale, app.language.locale)
                .environment(\.layoutDirection, app.language.layoutDirection)
                .tint(Color(.accent))
        }
        .menuBarExtraStyle(.window)
    }
    #else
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
        }
        .backgroundTask(.appRefresh(BackgroundRefresh.taskIdentifier)) { [model] in
            await model.performBackgroundRefresh()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                language.reload()
                Task { await model.refreshBlockerStates() }
            case .background:
                BackgroundRefresh.schedule()
            case .inactive:
                break
            @unknown default:
                break
            }
        }
    }
    #endif
}
