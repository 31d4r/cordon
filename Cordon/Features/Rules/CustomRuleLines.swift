import CordonCore
import Foundation

/// The stored custom-rules text, split into lines the list can show and edit.
/// The text stays the source of truth: comments and blank lines are kept in storage and
/// only hidden from the list.
struct CustomRuleLines {
    struct Entry: Identifiable, Hashable {
        /// Index of the line in the stored text.
        let id: Int
        let text: String
        let kind: Kind
    }

    enum Kind: Hashable {
        case rule(FilterRule)
        case badfilter
        case unsupported
        case comment
    }

    private(set) var lines: [String]
    let entries: [Entry]

    init(text: String) {
        lines = text.isEmpty ? [] : text.components(separatedBy: .newlines)
        let parser = FilterParser()
        entries = lines.enumerated().compactMap { index, line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return nil }
            let kind: Kind
            switch parser.parseLine(trimmed) {
            case .rule(let rule): kind = .rule(rule)
            case .badfilter: kind = .badfilter
            case .unsupported: kind = .unsupported
            case .ignored: kind = .comment
            }
            return Entry(id: index, text: trimmed, kind: kind)
        }
    }

    var text: String { lines.joined(separator: "\n") }

    /// Lines that count as rules, including unsupported ones.
    var ruleCount: Int {
        entries.filter { $0.kind != .comment }.count
    }

    mutating func append(_ rule: String) {
        while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty {
            lines.removeLast()
        }
        lines.append(rule.trimmingCharacters(in: .whitespaces))
    }

    mutating func remove(lineIndexes: [Int]) {
        for index in lineIndexes.sorted(by: >) where lines.indices.contains(index) {
            lines.remove(at: index)
        }
    }
}

/// What the add sheet says about the text in its field.
enum CustomRuleCheck: Equatable {
    case empty
    /// More than one line was entered.
    case multipleLines
    /// A comment, which belongs in Edit as Text.
    case comment
    case unsupported
    case valid(FilterRule)
    case validBadfilter

    init(_ input: String) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            self = .empty
            return
        }
        if trimmed.contains(where: \.isNewline) {
            self = .multipleLines
            return
        }
        switch FilterParser().parseLine(trimmed) {
        case .rule(let rule): self = .valid(rule)
        case .badfilter: self = .validBadfilter
        case .ignored: self = .comment
        case .unsupported: self = .unsupported
        }
    }

    var canAdd: Bool {
        switch self {
        case .valid, .validBadfilter: true
        case .empty, .multipleLines, .comment, .unsupported: false
        }
    }
}

/// Short, plain descriptions of what a rule does.
enum CustomRuleDescription {
    static func text(for rule: FilterRule, locale: Locale) -> LocalizedStringResource {
        switch rule {
        case .cosmetic(let cosmetic):
            let sites = list(cosmetic.includedDomains, locale: locale)
            if cosmetic.isException {
                return sites.isEmpty ? "Stops hiding \(cosmetic.selector)" : "Stops hiding \(cosmetic.selector) on \(sites)"
            }
            return sites.isEmpty ? "Hides \(cosmetic.selector) on every site" : "Hides \(cosmetic.selector) on \(sites)"
        case .network(let network):
            let target = target(of: network.pattern, locale: locale)
            if network.isException {
                if network.isDocumentWide {
                    return "Allows everything on \(target)"
                }
                return "Allows \(target)"
            }
            return "Blocks \(target)"
        }
    }

    /// Turns a pattern into words: a domain anchor pattern becomes "domain and its subdomains".
    private static func target(of pattern: String, locale: Locale) -> String {
        var p = pattern
        if p.hasPrefix("||") {
            p.removeFirst(2)
            if p.hasSuffix("^") { p.removeLast() }
            if !p.isEmpty, !p.contains("*"), !p.contains("/") {
                return locale.localized("\(p) and its subdomains")
            }
            return p.isEmpty ? pattern : p
        }
        if p.hasPrefix("|") { p.removeFirst() }
        if p.hasSuffix("|") { p.removeLast() }
        return p.isEmpty ? locale.localized("every request") : p
    }

    private static func list(_ domains: [String], locale: Locale) -> String {
        domains.formatted(.list(type: .and).locale(locale))
    }
}
