# Cordon – agent guide

Cordon is a Safari content blocker for iOS 18+ and macOS 15+ (newer looks are gated with `#available`). Stack: one multiplatform SwiftUI app target, Swift 6 with complete strict concurrency, `@Observable`, async/await, and a local Swift package `Packages/CordonCore`. No third-party dependencies, no analytics.

## Read the doc for your task

| Task | Read first |
|------|------------|
| Anything structural, new files, targets, data flow | [docs/architecture.md](docs/architecture.md) |
| Running or adding tests | [docs/testing.md](docs/testing.md) |
| Filter lists, parser, converter, rule limits | [docs/filter-lists.md](docs/filter-lists.md) |
| Editing the Xcode project | [docs/architecture.md#xcode-project](docs/architecture.md#xcode-project) |

## Rules that block a change

- Blocking happens only through Safari content blockers (and, later, a Safari Web Extension). No VPN, Network Extension, system extension, proxy, root certificate or packet filtering. These break the App Store plan.
- Don't copy code from GPL projects (Zen, AdGuard converters, uBlock Origin). The parser and converter are our own; keep it that way.
- The app and extensions stay sandboxed. Shared data lives in the App Group `group.com.eldartutnjic.Cordon` only.
- Deployment targets are iOS 18.0 and macOS 15.0 for every target and `Package.swift`. Gate newer APIs with `if #available(iOS 26, macOS 26, *)` and keep a fallback.
- Concurrency: async/await and actors. No Combine, no `DispatchQueue`, no `@unchecked Sendable` without a written reason.
- Never ship an empty blocker JSON. Safari rejects `[]`; use `BlockerStore` which writes the placeholder rule.
- Each blocker must stay under 150,000 rules. `BlockerCompiler` enforces 149,000; don't raise it.
- Every user-facing string goes through `Localizable.xcstrings`. Use `Color(.secondaryText)` and the accent color, not hard-coded colors; state must not rely on color alone.
- No network calls except downloading the filter lists the user turned on.
- Tests must pass with the command in [docs/testing.md](docs/testing.md) before you commit.
- Git: conventional commits, feature branches, never push or rewrite `main` without the owner's say-so.
