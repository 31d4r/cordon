import AppKit
import SwiftUI

/// App entry point. Shows Cordon in the menu bar and opens the main window.
@main
struct CordonApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        MenuBarExtra("Cordon", systemImage: menuBarIcon) {
            MenuBarMenu()
                .environment(appState)
        }
        .menuBarExtraStyle(.menu)

        Window("Cordon", id: "main") {
            ContentView()
                .environment(appState)
        }
        .defaultSize(width: 720, height: 620)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }

    // MARK: - Menu Bar Icon

    private var menuBarIcon: String {
        switch appState.proxyState {
        case .on: "shield.lefthalf.filled"
        case .starting, .stopping: "shield"
        case .off: "shield.slash"
        }
    }
}

// MARK: - Menu Bar Menu

private struct MenuBarMenu: View {
    @Environment(AppState.self) private var appState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(toggleTitle) {
            Task { await appState.toggleProxy() }
        }
        .disabled(appState.proxyState == .starting || appState.proxyState == .stopping)

        Button("Open Cordon") {
            openWindow(id: "main")
        }

        Divider()

        Button("Install Certificate") {
            appState.installCertificate()
        }

        Button("Quit") {
            Task {
                await appState.stopProxy()
                NSApplication.shared.terminate(nil)
            }
        }
        .keyboardShortcut("q")
    }

    private var toggleTitle: String {
        switch appState.proxyState {
        case .off, .stopping: "Enable Protection"
        case .on, .starting: "Disable Protection"
        }
    }
}
