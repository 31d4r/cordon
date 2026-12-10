# Architecture

## Overview

Cordon downloads public filter lists (Adblock Plus syntax and hosts files), converts them into Safari content-blocker JSON, and hands that JSON to five Safari content-blocker extensions. Safari applies the rules itself; Cordon never sees browsing traffic.

```
filter list URLs ──URLSession──▶ FilterListCache (App Group/Lists)
                                     │
                         FilterParser (ABP + hosts)
                                     │
                       SafariRuleConverter + CosmeticRuleGrouper
                                     │
                 BlockerCompiler (priority, dedupe, buckets ≤149k)
                                     │
                 BlockerStore (App Group/Blockers/<bucket>.json)
                                     │
       SFContentBlockerManager.reloadContentBlocker ▶ extension ▶ Safari
```

## Folder map

| Path | What lives there |
|------|------------------|
| `Cordon/App` | `CordonApp`, `RootView` (tabs), `AppRouter`, `AppModel` (the one `@MainActor @Observable` model) |
| `Cordon/Features/<Tab>` | One folder per tab: Overview, FilterLists, Rules, Allowlist, Settings |
| `Cordon/Services` | `ContentBlockerService` (SafariServices), `BackgroundRefresh` (iOS BGTaskScheduler) |
| `Cordon/Design`, `Cordon/Models` | Shared view modifiers, display formatting, UI extensions on core types |
| `Cordon/Resources` | Assets, `Info.plist`, entitlements, `PrivacyInfo.xcprivacy`, `Localizable.xcstrings` |
| `ContentBlocker` | One shared request handler used by all five extension targets |
| `Packages/CordonCore` | All logic with no UI: catalog, parsing, conversion, compilation, storage, updates |

### CordonCore modules

| Folder | Responsibility |
|--------|----------------|
| `Catalog` | `FilterListCatalog`, `FilterList`, `FilterListCategory`, `BlockerBucket` |
| `Parsing` | `FilterParser` → `NetworkRule` / `CosmeticRule`; unsupported syntax is counted, never approximated |
| `Conversion` | `SafariRuleConverter` (network rules), `CosmeticRuleGrouper` (`##` element hiding), `ContentBlockerRule` (Codable Safari JSON) |
| `Compilation` | `BlockerCompiler`: ordering, dedupe, limits, user rules, allowlist, reports |
| `Storage` | App Group directories, atomic JSON files, list cache, blocker files, pause flag |
| `Update` | `FilterListDownloader` (ETag/If-Modified-Since, 30 MB cap), `BlockerUpdater` actor, `UserSettings`, `UpdateReport` |
| `Design` | Contrast ratio helper and brand palette, used by tests to check WCAG contrast |

## Buckets (extension targets)

| Bucket | Extension bundle ID | Contents |
|--------|--------------------|----------|
| Ads | `com.eldartutnjic.Cordon.ContentBlocker.Ads` | Ads lists |
| Privacy | `…ContentBlocker.Privacy` | Tracking lists |
| Annoyances | `…ContentBlocker.Annoyances` | Cookie, social, annoyance lists |
| Security | `…ContentBlocker.Security` | Phishing and malware lists |
| Custom | `…ContentBlocker.Custom` | Regional lists and the user's own block rules |

All five targets compile `ContentBlocker/ContentBlockerRequestHandler.swift`. Each target sets `CORDON_BUCKET`, which `Info.plist` exposes as `CordonBucket`; the handler serves that bucket's file from the App Group, or an inline placeholder if the file is missing.

Inside each bucket the order is: list block rules → element hiding → list exceptions → user exceptions → allowlist (`ignore-previous-rules`). User exceptions and the allowlist are added to every bucket, because `ignore-previous-rules` only affects rules in the same blocker. User block rules go first in the Custom bucket so they are never dropped.

Pause writes the placeholder rule to every bucket and reloads; resume rebuilds from cache without downloading.

## App flow

- `AppModel.start()` loads settings, rebuilds missing blockers (`onlyMissing`), reads blocker state with `getStateOfContentBlocker`, and starts automatic refresh.
- Settings changes are debounced (800 ms) and chained so only one rebuild runs at a time.
- Refresh: iOS uses `BGAppRefreshTask` (`com.eldartutnjic.Cordon.refresh`, earliest 12 h); macOS checks hourly while the app runs and updates lists older than 24 h.
- Overview shows an "Open Safari Extensions Settings" button and written, numbered steps until every blocker is on. The button uses `SFSafariApplication.showPreferencesForExtension` on macOS and `SFSafariSettings.openExtensionsSettings(forIdentifiers:)` on iOS 26.2 and later; on iOS 18 to 26.1 there is no public API, so only the steps show. Never use private `prefs:` / `App-prefs:` URLs (App Store guideline 2.5.1).

## Xcode project

`Cordon.xcodeproj` uses synchronized folders (objectVersion 77), so new files in `Cordon/` and `ContentBlocker/` are picked up automatically. The package is added as a local package reference; the scheme's test action runs `CordonCoreTests`. Code signing: team `89ZNTTCP5L`, automatic.

## Known compiler issue

Swift 6.3.2 in Release builds miscompiled a `withTaskGroup` that returned tuples containing `Result` (0 results, then "Pure virtual function called"). `BlockerUpdater` uses a small `DownloadResult` struct and `while let group.next()` instead. Keep that shape and test Release when touching it (`swift test -c release`).

## Next milestone: Safari Web Extension

Content blockers can't run scriptlets, procedural/extended CSS (`:has-text`, `:xpath`), or redirect rules. Those are counted as "Not supported in Safari" today. The next milestone adds a Safari Web Extension target (both platforms) that injects scriptlets and extended CSS from the same lists, using rules prepared by CordonCore and shared through the App Group.

## String Catalog

`Cordon/Resources/Localizable.xcstrings` (English) holds every UI string. Xcode updates it when you build in the IDE. From the command line, build both platforms and sync with the stringsdata from both, otherwise strings used on only one platform are removed:

```bash
xcrun xcstringstool sync Cordon/Resources/Localizable.xcstrings \
  $(ls <DerivedData>/Build/Intermediates.noindex/Cordon.build/{Debug,Debug-iphonesimulator}/Cordon.build/Objects-normal/arm64/*.stringsdata | sed 's/^/--stringsdata\n/')
```
