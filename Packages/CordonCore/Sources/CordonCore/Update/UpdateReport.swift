import Foundation

/// The outcome of the last filter update, shown on the Overview screen.
public struct UpdateReport: Codable, Hashable, Sendable {
    public var date: Date
    public var buckets: [BlockerBucket: BucketReport]
    public var customRules: CustomRulesReport
    /// Lists whose download failed this time; their cached copy was used if there was one.
    public var failedListIDs: [String]
    /// Enabled lists with no cached copy at all, so they're not in Safari yet.
    public var missingListIDs: [String]

    public init(
        date: Date,
        buckets: [BlockerBucket: BucketReport],
        customRules: CustomRulesReport,
        failedListIDs: [String],
        missingListIDs: [String]
    ) {
        self.date = date
        self.buckets = buckets
        self.customRules = customRules
        self.failedListIDs = failedListIDs
        self.missingListIDs = missingListIDs
    }

    public var totalRuleCount: Int {
        buckets.values.reduce(0) { $0 + $1.ruleCount }
    }
}
