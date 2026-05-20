import Foundation

// MARK: - Filter Lists

enum FilterListType: String, Codable, CaseIterable, Sendable {
    case general
    case ads
    case privacy
    case malware
    case regional
    case digitalWellbeing
    case custom
}

struct FilterList: Codable, Identifiable, Hashable, Sendable {
    var id: String { url }
    var name: String
    var type: FilterListType
    var url: String
    var enabled: Bool
    var trusted: Bool
    var locales: [String]

    init(
        name: String,
        type: FilterListType,
        url: String,
        enabled: Bool = false,
        trusted: Bool = false,
        locales: [String] = []
    ) {
        self.name = name
        self.type = type
        self.url = url
        self.enabled = enabled
        self.trusted = trusted
        self.locales = locales
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        type = try container.decode(FilterListType.self, forKey: .type)
        url = try container.decode(String.self, forKey: .url)
        enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        trusted = try container.decodeIfPresent(Bool.self, forKey: .trusted) ?? false
        locales = try container.decodeIfPresent([String].self, forKey: .locales) ?? []
    }
}

// MARK: - Routing

enum RoutingMode: String, Codable, Sendable {
    case blocklist
    case allowlist
}

struct RoutingConfiguration: Codable, Sendable {
    var mode: RoutingMode
    var appPaths: [String]

    init(mode: RoutingMode = .blocklist, appPaths: [String] = []) {
        self.mode = mode
        self.appPaths = appPaths
    }
}

// MARK: - App Configuration

/// Saved settings written to config.json for the blocking engine.
struct AppConfiguration: Codable, Sendable {
    struct FilterSection: Codable, Sendable {
        var filterLists: [FilterList]
        var rules: [String]
        var assetPort: Int

        init(filterLists: [FilterList] = [], rules: [String] = [], assetPort: Int = AppConfiguration.defaultAssetPort) {
            self.filterLists = filterLists
            self.rules = rules
            self.assetPort = assetPort
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            filterLists = try container.decodeIfPresent([FilterList].self, forKey: .filterLists) ?? []
            rules = try container.decodeIfPresent([String].self, forKey: .rules) ?? []
            assetPort = try container.decodeIfPresent(Int.self, forKey: .assetPort) ?? AppConfiguration.defaultAssetPort
        }
    }

    struct CertSection: Codable, Sendable {
        var caInstalled: Bool

        init(caInstalled: Bool = false) {
            self.caInstalled = caInstalled
        }
    }

    struct ProxySection: Codable, Sendable {
        var port: Int
        var ignoredHosts: [String]
        var pacPort: Int
        var routing: RoutingConfiguration

        init(
            port: Int = 0,
            ignoredHosts: [String] = [],
            pacPort: Int = AppConfiguration.defaultPACPort,
            routing: RoutingConfiguration = RoutingConfiguration()
        ) {
            self.port = port
            self.ignoredHosts = ignoredHosts
            self.pacPort = pacPort
            self.routing = routing
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            port = try container.decodeIfPresent(Int.self, forKey: .port) ?? 0
            ignoredHosts = try container.decodeIfPresent([String].self, forKey: .ignoredHosts) ?? []
            pacPort = try container.decodeIfPresent(Int.self, forKey: .pacPort) ?? AppConfiguration.defaultPACPort
            routing = try container.decodeIfPresent(RoutingConfiguration.self, forKey: .routing) ?? RoutingConfiguration()
        }
    }

    var filter: FilterSection
    var certmanager: CertSection
    var proxy: ProxySection
    var locale: String

    static let defaultPACPort = 26513
    static let defaultAssetPort = 26514

    /// Version from the app target (MARKETING_VERSION in Xcode).
    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }

    init(
        filter: FilterSection,
        certmanager: CertSection,
        proxy: ProxySection,
        locale: String
    ) {
        self.filter = filter
        self.certmanager = certmanager
        self.proxy = proxy
        self.locale = locale
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        filter = try container.decodeIfPresent(FilterSection.self, forKey: .filter) ?? FilterSection()
        certmanager = try container.decodeIfPresent(CertSection.self, forKey: .certmanager) ?? CertSection()
        proxy = try container.decodeIfPresent(ProxySection.self, forKey: .proxy) ?? ProxySection()
        locale = try container.decodeIfPresent(String.self, forKey: .locale) ?? Locale.current.identifier
    }

    static func makeDefault() -> AppConfiguration {
        AppConfiguration(
            filter: FilterSection(),
            certmanager: CertSection(),
            proxy: ProxySection(),
            locale: Locale.current.identifier
        )
    }
}

// MARK: - Proxy State

enum ProxyState: Sendable, Equatable {
    case off
    case starting
    case on
    case stopping
}

// MARK: - Request Log

struct MatchedRule: Sendable, Hashable {
    let rawRule: String
    let filterName: String
}

nonisolated struct RequestLogEntry: Identifiable, Sendable {
    let id: UUID
    let kind: RequestActionKind
    let method: String
    let url: String
    let referer: String?
    let rules: [MatchedRule]
    let processName: String
    let createdAt: Date

    init(
        kind: RequestActionKind,
        method: String,
        url: String,
        referer: String? = nil,
        rules: [MatchedRule],
        processName: String = "Unknown"
    ) {
        self.id = UUID()
        self.kind = kind
        self.method = method
        self.url = url
        self.referer = referer
        self.rules = rules
        self.processName = processName
        self.createdAt = .now
    }
}

enum RequestActionKind: String, Sendable {
    case allow
    case block
    case redirect
    case modify
}
