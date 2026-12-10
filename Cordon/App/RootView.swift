import SwiftUI

/// The tab shell. Each tab owns an independent navigation stack.
struct RootView: View {
    @State private var router = AppRouter()

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            Tab("Overview", systemImage: "shield.lefthalf.filled", value: AppTab.overview) {
                NavigationStack { OverviewView() }
            }
            Tab("Filter Lists", systemImage: "list.bullet.rectangle", value: AppTab.filterLists) {
                NavigationStack { FilterListsView() }
            }
            Tab("Rules", systemImage: "text.badge.plus", value: AppTab.rules) {
                NavigationStack { RulesView() }
            }
            Tab("Allowlist", systemImage: "checkmark.shield", value: AppTab.allowlist) {
                NavigationStack { AllowlistView() }
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsNavigationView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Color(.accent))
        .environment(router)
    }
}
