import CordonCore
import Foundation
import Observation

/// Whether Safari has a given Cordon blocker turned on.
enum BlockerState: Hashable, Sendable {
    case enabled
    case disabled
    case unknown
}

/// Owns everything the user chooses and every action that changes the Safari rule lists.
@MainActor
@Observable
final class AppModel {
    private(set) var settings: UserSettings
    private(set) var report: UpdateReport?
    private(set) var isPaused: Bool
    private(set) var isUpdating = false
    private(set) var blockerStates: [BlockerBucket: BlockerState] = [:]
    /// The last thing that went wrong, shown on the Overview screen until the next success.
    private(set) var problem: LocalizedStringResource?

    /// False in unsigned builds without the App Group; Safari then only sees placeholders.
    let hasSharedContainer: Bool

    private let settingsFile: JSONFile<UserSettings>
    private let reportFile: JSONFile<UpdateReport>
    private let store: BlockerStore
    private let updater: BlockerUpdater
    private let blockers: ContentBlockerService
    private var updateChain: Task<Void, Never>?
    private var applyTask: Task<Void, Never>?
    private var hasStarted = false
    private var isPolling = false

    init(directories: CordonDirectories, hasSharedContainer: Bool, blockers: ContentBlockerService) {
        self.hasSharedContainer = hasSharedContainer
        self.blockers = blockers
        settingsFile = JSONFile(url: directories.settingsFile)
        reportFile = JSONFile(url: directories.reportFile)
        store = BlockerStore(directories: directories)
        updater = BlockerUpdater(directories: directories)
        settings = settingsFile.load() ?? UserSettings.defaults(preferredLanguages: Locale.preferredLanguages)
        report = reportFile.load()
        isPaused = store.isPaused
    }

    static func live() -> AppModel {
        let shared = CordonDirectories.appGroup()
        return AppModel(
            directories: shared ?? .applicationSupportFallback(),
            hasSharedContainer: shared != nil,
            blockers: ContentBlockerService(appBundleIdentifier: Bundle.main.bundleIdentifier ?? "com.eldartutnjic.Cordon")
        )
    }

    // MARK: - Lifecycle

    /// Called from each window's `.task`. The first call prepares and updates; on macOS
    /// the call also keeps the periodic check alive for as long as a window is open.
    func start() async {
        if !hasStarted {
            hasStarted = true
            try? store.prepare()
            await refreshBlockerStates()
            if report == nil {
                // First launch: download everything once, even with automatic updates off.
                await update(policy: .ifOlderThan(BlockerUpdater.automaticRefreshInterval))
            } else {
                await updateIfStale()
            }
        }
        #if os(macOS)
        await runPeriodicUpdates()
        #endif
    }

    /// While the app runs on macOS, check once an hour whether lists are a day old.
    private func runPeriodicUpdates() async {
        guard !isPolling else { return }
        isPolling = true
        defer { isPolling = false }
        while !Task.isCancelled {
            do {
                try await Task.sleep(for: .seconds(60 * 60))
            } catch {
                return
            }
            await updateIfStale()
        }
    }

    func performBackgroundRefresh() async {
        await updateIfStale()
        #if os(iOS)
        BackgroundRefresh.schedule()
        #endif
    }

    private func updateIfStale() async {
        guard settings.isAutomaticUpdateEnabled else { return }
        await update(policy: .ifOlderThan(BlockerUpdater.automaticRefreshInterval))
    }

    // MARK: - Updates

    /// "Update Now": downloads every enabled list again.
    func updateFilters() async {
        await update(policy: .always)
    }

    /// Runs updates one after another so two never race on the same files.
    private func update(policy: BlockerUpdater.DownloadPolicy) async {
        let previous = updateChain
        let task = Task { [weak self] in
            await previous?.value
            await self?.performUpdate(policy: policy)
        }
        updateChain = task
        await task.value
    }

    private func performUpdate(policy: BlockerUpdater.DownloadPolicy) async {
        isUpdating = true
        defer { isUpdating = false }
        do {
            let report = try await updater.update(settings: settings, policy: policy)
            self.report = report
            try? reportFile.save(report)
            problem = report.failedListIDs.isEmpty ? nil : "Some filter lists couldn't be downloaded. Cordon is using the last copy it saved."
        } catch {
            problem = "Cordon couldn't save the updated filters. Try again."
            return
        }
        await reloadAllBlockers()
    }

    /// Recompiles shortly after the last settings change, downloading only new lists.
    private func scheduleApply() {
        applyTask?.cancel()
        applyTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(800))
            } catch {
                return
            }
            await self?.update(policy: .onlyMissing)
        }
    }

    // MARK: - Safari

    func refreshBlockerStates() async {
        var states: [BlockerBucket: BlockerState] = [:]
        for bucket in BlockerBucket.allCases {
            if let isEnabled = await blockers.isEnabled(bucket) {
                states[bucket] = isEnabled ? .enabled : .disabled
            } else {
                states[bucket] = .unknown
            }
        }
        blockerStates = states
    }

    var enabledBlockerCount: Int {
        blockerStates.values.filter { $0 == .enabled }.count
    }

    /// The pause switch only shows while a blocker is on, or while paused so the user can resume.
    var showsPauseToggle: Bool {
        PauseControl.isVisible(enabledBlockerCount: enabledBlockerCount, isPaused: isPaused)
    }

    var hasBlockersNeedingSetup: Bool {
        BlockerBucket.allCases.contains { blockerStates[$0] != .enabled }
    }

    /// True where a public API can open Safari's extension settings: macOS, and iOS 26.2 or later.
    var canOpenSafariExtensionSettings: Bool {
        #if os(macOS)
        true
        #else
        if #available(iOS 26.2, *) { true } else { false }
        #endif
    }

    /// Opens Safari's extension settings at the blockers that are still off.
    /// Returns false if the system couldn't open them; the written steps remain the fallback.
    func openSafariExtensionSettings() async -> Bool {
        let pending = BlockerBucket.allCases.filter { blockerStates[$0] != .enabled }
        let buckets = pending.isEmpty ? BlockerBucket.allCases : pending
        #if os(macOS)
        return await blockers.openSafariExtensionSettings(for: buckets)
        #else
        if #available(iOS 26.2, *) {
            return await blockers.openSafariExtensionSettings(for: buckets)
        }
        return false
        #endif
    }

    private func reloadAllBlockers() async {
        var failedCount = 0
        for bucket in BlockerBucket.allCases {
            if await !blockers.reload(bucket) {
                failedCount += 1
            }
        }
        if failedCount > 0, problem == nil {
            problem = "Safari didn't accept the new rules. Make sure the Cordon blockers are turned on in Safari."
        }
        await refreshBlockerStates()
    }

    // MARK: - Settings

    func isListEnabled(_ list: FilterList) -> Bool {
        settings.enabledListIDs.contains(list.id)
    }

    func setList(_ list: FilterList, isEnabled: Bool) {
        if isEnabled {
            settings.enabledListIDs.insert(list.id)
        } else {
            settings.enabledListIDs.remove(list.id)
        }
        saveSettings()
        scheduleApply()
    }

    func saveCustomRules(_ text: String) async {
        settings.customRules = text
        saveSettings()
        await update(policy: .onlyMissing)
    }

    /// Returns false when the input isn't a website address.
    func addAllowlistDomain(_ input: String) -> Bool {
        guard let domain = DomainName.normalized(input) else { return false }
        if !settings.allowlist.contains(domain) {
            settings.allowlist.append(domain)
            settings.allowlist.sort()
            saveSettings()
            scheduleApply()
        }
        return true
    }

    func removeAllowlistDomains(_ domains: [String]) {
        settings.allowlist.removeAll { domains.contains($0) }
        saveSettings()
        scheduleApply()
    }

    func setPaused(_ paused: Bool) async {
        do {
            try store.setPaused(paused)
            isPaused = paused
        } catch {
            problem = "Cordon couldn't change the pause setting. Try again."
            return
        }
        await reloadAllBlockers()
    }

    func setAutomaticUpdates(_ isEnabled: Bool) {
        settings.isAutomaticUpdateEnabled = isEnabled
        saveSettings()
    }

    func resetToDefaults() async {
        settings = UserSettings.defaults(preferredLanguages: Locale.preferredLanguages)
        saveSettings()
        await update(policy: .onlyMissing)
    }

    private func saveSettings() {
        do {
            try settingsFile.save(settings)
        } catch {
            problem = "Cordon couldn't save your settings. Try again."
        }
    }
}
