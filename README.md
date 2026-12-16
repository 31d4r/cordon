# Cordon

<p align="center">
  <img src="images/cordon-appstore-assets/header-3840x1646.png" alt="Cordon, the minimalist ad blocker for Safari, shown on iPhone and iPad">
</p>

Cordon blocks ads, trackers and malicious sites in Safari on iPhone, iPad and Mac. It turns well-known public filter lists into Safari content blockers. Safari applies the rules on your device, so Cordon never sees the pages you visit.

> Cordon works in Safari and in apps that use Safari's content blockers. It does not filter other browsers or apps, and it doesn't use a VPN, a proxy or a certificate.

## Features

- Five Safari blockers: Ads, Privacy, Annoyances, Security, and Custom (regional lists and your own rules)
- Turn filter lists on or off by category; regional lists follow your device languages
- Write your own rules in Adblock Plus syntax
- Allowlist sites where you don't want blocking
- Pause all blocking with one switch
- Lists refresh automatically in the background
- No account, no analytics, no tracking

## Requirements

- iOS 18 or later, or macOS 15 (Sequoia) or later
- Safari
- To build: Xcode 26 or later

## Turn on Cordon

**iPhone and iPad:** open the Settings app, tap **Apps**, then **Safari**, then **Extensions**. Tap each Cordon blocker and turn on **Allow Extension**.

**Mac:** open Safari, choose **Safari > Settings > Extensions**, and turn on every Cordon blocker. Cordon's Overview has an **Open Safari Extensions Settings** button (on iOS 26.2 and later, and on Mac) and shows these steps until every blocker is on.

Open Cordon once after installing so it can download the filter lists.

## Build

1. Open `Cordon.xcodeproj` in Xcode.
2. Choose the **Cordon** scheme and an iPhone simulator, a device or **My Mac**.
3. Build and run (Cmd+R).

Running on a device needs a development team with the App Group `group.com.eldartutnjic.Cordon`.

Run the tests:

```bash
xcodebuild -project Cordon.xcodeproj -scheme Cordon \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -quiet test CODE_SIGNING_ALLOWED=NO
```

## Documentation

- [AGENTS.md](AGENTS.md): rules for contributors and coding agents
- [docs/architecture.md](docs/architecture.md): how it works
- [docs/filter-lists.md](docs/filter-lists.md): lists, supported syntax, limits
- [docs/testing.md](docs/testing.md): tests and manual checks

## Limits

Safari allows 150,000 rules per blocker. When the lists you choose are bigger, Cordon keeps the highest-priority rules and shows how many were left out. Some advanced filter rules (scriptlets, extended CSS, redirects) can't run in a content blocker; a Safari Web Extension for those is planned.

## Upgrading from the old Mac app

Cordon 0.0.x was a menu bar app with a local proxy and a root certificate. This version replaces it. If you used the old app, remove its certificate in Keychain Access (search for "Cordon Personal CA"), turn off any proxy it set in System Settings > Network, and delete `~/Library/Application Support/Cordon/`.
