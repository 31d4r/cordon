import SwiftUI

struct SettingsNavigationView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.settingsPath) {
            SettingsView()
                .navigationDestination(for: SettingsRoute.self) { route in
                    switch route {
                    case .about: AboutView()
                    case .credits: CreditsView()
                    case .language: LanguagePickerView()
                    case .support: SupportView()
                    }
                }
        }
    }
}
