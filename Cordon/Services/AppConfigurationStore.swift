import Foundation

/// Reads and writes config.json in Application Support.
@MainActor
final class AppConfigurationStore {
    static let shared = AppConfigurationStore()

    private(set) var configuration: AppConfiguration
    private(set) var isFirstLaunch = false

    let configDirectory: URL
    let dataDirectory: URL
    private let configFile: URL

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let root = appSupport.appendingPathComponent("Cordon", isDirectory: true)
        configDirectory = root.appendingPathComponent("Config", isDirectory: true)
        dataDirectory = root
        configFile = configDirectory.appendingPathComponent("config.json")

        let loaded = Self.loadConfiguration(from: configFile, configDirectory: configDirectory)
        configuration = loaded.configuration
        isFirstLaunch = loaded.firstLaunch
    }

    var cacheDirectory: URL {
        let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return cache.appendingPathComponent("Cordon/filters", isDirectory: true)
    }

    var certsDirectory: URL {
        dataDirectory.appendingPathComponent("Certs", isDirectory: true)
    }

    // MARK: - Load and Save

    func reload() {
        let loaded = Self.loadConfiguration(from: configFile, configDirectory: configDirectory)
        configuration = loaded.configuration
    }

    func save() throws {
        try FileManager.default.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        let data = try JSONEncoder.pretty.encode(configuration)
        try data.write(to: configFile, options: .atomic)
    }

    // MARK: - Updates

    func setCAInstalled(_ installed: Bool) throws {
        configuration.certmanager.caInstalled = installed
        try save()
    }

    func setPort(_ port: Int) throws {
        configuration.proxy.port = port
        try save()
    }

    func setIgnoredHosts(_ hosts: [String]) throws {
        configuration.proxy.ignoredHosts = hosts
        try save()
    }

    func setRules(_ rules: [String]) throws {
        configuration.filter.rules = rules
        try save()
    }

    func toggleFilterList(url: String, enabled: Bool) throws {
        guard let index = configuration.filter.filterLists.firstIndex(where: { $0.url == url }) else { return }
        configuration.filter.filterLists[index].enabled = enabled
        try save()
    }

    func addFilterList(_ list: FilterList) throws {
        guard !configuration.filter.filterLists.contains(where: { $0.url == list.url }) else {
            throw ConfigurationError.duplicateFilterList
        }
        configuration.filter.filterLists.append(list)
        try save()
    }

    func removeFilterList(url: String) throws {
        configuration.filter.filterLists.removeAll { $0.url == url }
        try save()
    }

    private static func loadConfiguration(from file: URL, configDirectory: URL) -> (configuration: AppConfiguration, firstLaunch: Bool) {
        do {
            try FileManager.default.createDirectory(at: configDirectory, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: file.path) {
                let data = try Data(contentsOf: file)
                return try (JSONDecoder().decode(AppConfiguration.self, from: data), false)
            }

            let defaultData = try loadBundledDefaultConfiguration()
            try defaultData.write(to: file, options: .atomic)
            return try (JSONDecoder().decode(AppConfiguration.self, from: defaultData), true)
        } catch {
            return (AppConfiguration.makeDefault(), false)
        }
    }

    private static func loadBundledDefaultConfiguration() throws -> Data {
        guard let url = Bundle.main.url(forResource: "default-config", withExtension: "json") else {
            return try JSONEncoder.pretty.encode(AppConfiguration.makeDefault())
        }
        return try Data(contentsOf: url)
    }

    enum ConfigurationError: LocalizedError {
        case duplicateFilterList

        var errorDescription: String? {
            switch self {
            case .duplicateFilterList:
                "A filter list with this URL already exists."
            }
        }
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
