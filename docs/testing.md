# Testing

Tests use Swift Testing and live in `Packages/CordonCore/Tests/CordonCoreTests`. The app scheme runs them.

## Canonical command

```bash
xcodebuild -project Cordon.xcodeproj -scheme Cordon \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -quiet test CODE_SIGNING_ALLOWED=NO
```

macOS:

```bash
xcodebuild -project Cordon.xcodeproj -scheme Cordon \
  -destination 'platform=macOS' -quiet test CODE_SIGNING_ALLOWED=NO
```

Package only (fast, shows warnings that Xcode hides for local packages):

```bash
cd Packages/CordonCore && swift test
swift test -c release   # run this when you touch BlockerUpdater (see architecture.md)
```

Build both platforms without signing:

```bash
xcodebuild -project Cordon.xcodeproj -scheme Cordon -destination 'platform=macOS' build CODE_SIGNING_ALLOWED=NO
xcodebuild -project Cordon.xcodeproj -scheme Cordon -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO
```

## What is covered

| Suite | Covers |
|-------|--------|
| `FilterParserTests` | ABP syntax, hosts files, options, `$domain=`, `$badfilter`, cosmetic rules, unsupported counting |
| `SafariRuleConverterTests` | `url-filter` regex, resource and load types, `if-domain`/`unless-domain`, exceptions, element hiding |
| `BlockerCompilerTests` | Priority, dedupe, bucket limits, custom rules, allowlist, pause |
| `BlockerStoreTests` | Atomic writes, placeholder, pause flag |
| `BlockerUpdaterTests` | Download policies and caching with a fake transport |
| `CatalogAndSettingsTests` | Catalog integrity, regional defaults, settings decoding, color contrast |
| `WebKitCompileTests` | Real WebKit compile of representative rules and the placeholder (`WKContentRuleListStore`) |

## Adding tests

- Use `@Test` and `#expect`; one behavior per test.
- No network: inject a fake `HTTPTransport`.
- Use `TemporaryDirectory` for file-system tests.
- If a change emits new Safari JSON, add a case to `WebKitCompileTests` so WebKit validates it.

## Manual checks (not automated yet)

- Signed build on a device: turn on each blocker in Safari settings and confirm `getStateOfContentBlocker` shows it on.
- Open a known ad-heavy page and an allowlisted page; pause and resume.
- VoiceOver and the largest Dynamic Type size on every tab, in light and dark mode.
