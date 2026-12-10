# Filter lists

## Catalog

The catalog is in `Packages/CordonCore/Sources/CordonCore/Catalog/FilterListCatalog.swift`, ported from the old app's `default-config.json`.

| Category | Bucket | On by default |
|----------|--------|---------------|
| Ads | Ads | EasyList, AdGuard Base, Dan Pollock's hosts |
| Privacy | Privacy | EasyPrivacy, AdGuard Tracking Protection |
| Annoyances | Annoyances | none (EasyList Cookie, Fanboy Social, Fanboy Annoyance, AdGuard Annoyances are opt-in) |
| Security | Security | Phishing URL Blocklist, Online Malicious URL Blocklist (URLhaus) |
| Regional | Custom | Lists matching the device's preferred languages |

Changes from the old app:

- The Zen-specific lists were dropped.
- AdGuard lists use AdGuard's Safari builds (`filters.adtidy.org/extension/safari/...`).
- DandelionSprout's URL shortener list is off by default.
- Annoyances lists were added as a new category.

Before release, check each list's license and attribution terms; the Credits screen lists the publishers.

## Priority and limits

Safari allows 150,000 rules per content blocker; Cordon caps each bucket at 149,000. Within a bucket, lists earlier in the catalog win, then rules within a list keep their order. Exact duplicates are removed before counting. Rules over the limit are dropped and shown per bucket in the app.

Smoke test on 2026-12-10 with the defaults for German and Serbian plus all annoyances lists (Release, real downloads, all buckets compiled by WebKit):

| Bucket | Rules | Dropped |
|--------|------:|--------:|
| Ads | 110,375 | 0 |
| Privacy | 149,000 | 6,558 |
| Annoyances | 43,425 | 0 |
| Security | 149,000 | 70,625 |
| Custom | 4,078 | 0 |

URLhaus alone is larger than one blocker, so the phishing list is now ordered first. Splitting big lists across extra buckets is a next-milestone item. WebKit took about 3 to 6 s per bucket; the largest JSON was about 30 MB.

## Supported syntax

| Syntax | Safari output |
|--------|---------------|
| `\|\|example.com^` | `url-filter` anchored to the domain and its subdomains |
| `\|https://…`, `…\|`, `*`, `^` | Anchors, wildcard, separator (`[/:?=&]` or end) |
| `/regex/` | Counted as unsupported (ABP regex doesn't map safely to Safari's subset) |
| `$third-party`, `$~third-party` | `load-type` |
| `$script,image,…` and `$~type` | `resource-type` |
| `$domain=a.com\|~b.com` | `if-domain`, or `unless-domain` when there are only exclusions. Safari can't combine both, so with mixed lists the exclusions are ignored |
| `$important`, `$all` | Accepted; no Safari equivalent (ordering already favors exceptions) |
| `$match-case` | `url-filter-is-case-sensitive` |
| `$badfilter` | Removes the matching rule |
| `@@…` | `ignore-previous-rules`; `@@\|\|domain^$document` turns off every earlier rule on that site |
| `##selector`, `example.com##selector`, `#@#` | `css-display-none`, grouped 250 selectors per rule |
| hosts files (`0.0.0.0 host`) | Domain block rules |

Not supported in content blockers (counted, not approximated): scriptlets (`##+js`), extended CSS (`#?#`, `:has-text`, `:xpath`), `$redirect`, `$removeparam`, `$csp`, `$object`/`$webrtc`-only rules, other unknown options, HTML filtering (`$$`). These are the target of the Safari Web Extension milestone.

## User rules

- **Rules tab:** one ABP rule per line. Block rules go to the top of the Custom bucket; exceptions are added to every bucket.
- **Allowlist:** domains become `ignore-previous-rules` rules with `if-domain: ["*domain"]` at the end of every bucket.
- **Pause:** every bucket gets the placeholder rule; nothing is blocked until resumed.
