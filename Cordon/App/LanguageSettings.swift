import Foundation
import Observation
import SwiftUI

/// The app language chosen in Cordon's Settings or in the system's per-app language setting.
/// Both write the same "AppleLanguages" entry in the app's own defaults, so they stay in sync.
@MainActor
@Observable
final class LanguageSettings {
    /// Every language Cordon ships in, English first.
    static let supportedCodes = ["en", "bs", "de", "es", "fr", "it", "ja", "ko", "pt-BR", "ru", "zh-Hans", "ar"]

    private static let appleLanguagesKey = "AppleLanguages"

    /// The chosen language code, or nil when Cordon follows the device ("System Default").
    private(set) var chosenCode: String?

    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    init() {
        chosenCode = Self.readChosenCode()
        // Settings can change the per-app language while Cordon is open or in the background.
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        })
    }

    /// The language the interface uses right now.
    var effectiveCode: String {
        chosenCode ?? Self.systemCode
    }

    var locale: Locale {
        Locale(identifier: effectiveCode)
    }

    var layoutDirection: LayoutDirection {
        Locale.Language(identifier: effectiveCode).characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    /// Chooses a language, or follows the device again when code is nil.
    func choose(_ code: String?) {
        if let code {
            UserDefaults.standard.set([code], forKey: Self.appleLanguagesKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.appleLanguagesKey)
        }
        chosenCode = code
    }

    func reload() {
        let stored = Self.readChosenCode()
        if stored != chosenCode {
            chosenCode = stored
        }
    }

    /// Reads only the app's own defaults domain. UserDefaults.standard also sees the system-wide
    /// languages, which would make "System Default" look like an explicit choice.
    private static func readChosenCode() -> String? {
        guard let bundleID = Bundle.main.bundleIdentifier,
              let domain = UserDefaults.standard.persistentDomain(forName: bundleID),
              let languages = domain[appleLanguagesKey] as? [String],
              let first = languages.first
        else { return nil }
        return match(first)
    }

    /// The language Cordon uses when it follows the device.
    static var systemCode: String {
        let systemLanguages = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?[appleLanguagesKey] as? [String] ?? []
        return Bundle.preferredLocalizations(from: supportedCodes, forPreferences: systemLanguages).first ?? "en"
    }

    /// Maps a stored identifier such as "de-AT" or "zh-Hans-CN" to a shipped language.
    private static func match(_ identifier: String) -> String? {
        let normalized = identifier.replacingOccurrences(of: "_", with: "-")
        if supportedCodes.contains(normalized) { return normalized }
        return Bundle.preferredLocalizations(from: supportedCodes, forPreferences: [normalized]).first
    }
}

extension Locale {
    /// Resolves a localized string in this locale's language, so it follows a live language change.
    /// String(localized:) and navigation titles otherwise keep the language from launch.
    func localized(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = self
        return String(localized: resource)
    }

    /// A language's name written in that language, for example "Deutsch" or "日本語".
    static func endonym(for code: String) -> String {
        let locale = Locale(identifier: code)
        let name = locale.localizedString(forIdentifier: code) ?? code
        return name.capitalized(with: locale)
    }

    /// A language's name written in this locale's language, for example "German" in English.
    func name(ofLanguage code: String) -> String {
        let name = localizedString(forIdentifier: code) ?? code
        return name.capitalized(with: self)
    }
}
