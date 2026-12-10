import Foundation

/// The language the app UI runs in. Screen formatting follows this, not the device region,
/// so numbers and dates match the language of the surrounding text.
enum AppLocale {
    static var current: Locale {
        Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    }
}
