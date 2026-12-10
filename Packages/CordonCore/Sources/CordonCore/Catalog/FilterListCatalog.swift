import Foundation

/// The built-in filter lists, ported from the old Cordon default configuration.
///
/// Order matters: within a bucket, earlier lists win when Safari's rule limit forces
/// Cordon to drop rules. That's why the small phishing list comes before URLhaus, which
/// alone is larger than one Safari blocker. AdGuard lists use AdGuard's Safari-optimized builds.
/// The Zen-specific lists from the old app are not included.
public enum FilterListCatalog {
    public static let all: [FilterList] = [
        list("easylist", "EasyList", .ads, "https://easylist.to/easylist/easylist.txt", isEnabledByDefault: true),
        list("adguard-base", "AdGuard Base", .ads, "https://filters.adtidy.org/extension/safari/filters/2.txt", isEnabledByDefault: true),
        list("dan-pollock-hosts", "Dan Pollock's hosts file", .ads, "https://someonewhocares.org/hosts/zero/hosts", isEnabledByDefault: true),
        list("peter-lowe", "Peter Lowe's Ad and tracking server list", .ads, "https://pgl.yoyo.org/adservers/serverlist.php?hostformat=hosts&showintro=0&mimetype=plaintext"),
        list("easyprivacy", "EasyPrivacy", .privacy, "https://easylist.to/easylist/easyprivacy.txt", isEnabledByDefault: true),
        list("adguard-tracking", "AdGuard Tracking Protection", .privacy, "https://filters.adtidy.org/extension/safari/filters/3.txt", isEnabledByDefault: true),
        list("dandelion-url-shortener", "DandelionSprout's URL Shortener", .privacy, "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/LegitimateURLShortener.txt"),
        list("easylist-cookie", "EasyList Cookie List", .annoyances, "https://secure.fanboy.co.nz/fanboy-cookiemonster.txt"),
        list("fanboy-social", "Fanboy's Social Blocking List", .annoyances, "https://easylist.to/easylist/fanboy-social.txt"),
        list("fanboy-annoyance", "Fanboy's Annoyance List", .annoyances, "https://easylist.to/easylist/fanboy-annoyance.txt"),
        list("adguard-annoyances", "AdGuard Annoyances", .annoyances, "https://filters.adtidy.org/extension/safari/filters/14.txt"),
        list("phishing-hosts", "Phishing URL Blocklist", .security, "https://malware-filter.gitlab.io/malware-filter/phishing-filter-hosts.txt", isEnabledByDefault: true),
        list("urlhaus", "Online Malicious URL Blocklist", .security, "https://malware-filter.gitlab.io/malware-filter/urlhaus-filter-online.txt", isEnabledByDefault: true),
        list("regional-al", "Adblock List for Albania and Kosovo", .regional, "https://raw.githubusercontent.com/AnXh3L0/blocklist/master/albanian-easylist-addition/Albania.txt", languages: ["sq"]),
        list("regional-ar", "Liste AR", .regional, "https://easylist-downloads.adblockplus.org/Liste_AR.txt", languages: ["ar"]),
        list("regional-bg", "Bulgarian Adblock List", .regional, "https://stanev.org/abp/adblock_bg.txt", languages: ["bg"]),
        list("regional-zh", "AdGuard Chinese", .regional, "https://filters.adtidy.org/extension/safari/filters/224.txt", languages: ["zh"]),
        list("regional-cs-sk", "EasyList Czech and Slovak", .regional, "https://raw.githubusercontent.com/tomasko126/easylistczechandslovak/master/filters.txt", languages: ["cs", "sk"]),
        list("regional-de", "EasyList Germany", .regional, "https://easylist.to/easylistgermany/easylistgermany.txt", languages: ["de"]),
        list("regional-et", "Eesti saitidele kohandatud filter", .regional, "https://adblock.ee/list.php", languages: ["et"]),
        list("regional-fi", "Adblock List for Finland", .regional, "https://raw.githubusercontent.com/finnish-easylist-addition/finnish-easylist-addition/gh-pages/Finland_adb.txt", languages: ["fi"]),
        list("regional-fr", "AdGuard French", .regional, "https://filters.adtidy.org/extension/safari/filters/16.txt", languages: ["fr"]),
        list("regional-el", "Greek AdBlock Filter", .regional, "https://www.void.gr/kargig/void-gr-filters.txt", languages: ["el"]),
        list("regional-sr-hr", "Dandelion Sprout's Serbo-Croatian filters", .regional, "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/SerboCroatianList.txt", languages: ["sr", "hr", "bs"]),
        list("regional-hu", "hufilter", .regional, "https://filters.hufilter.hu/hufilter-adguard.txt", languages: ["hu"]),
        list("regional-id", "ABPindo", .regional, "https://raw.githubusercontent.com/ABPindo/indonesianadblockrules/master/subscriptions/abpindo.txt", languages: ["id", "ms"]),
        list("regional-in", "IndianList", .regional, "https://easylist-downloads.adblockplus.org/indianlist.txt", languages: ["en-IN", "hi", "si-LK", "ta-LK"]),
        list("regional-fa", "PersianBlocker", .regional, "https://raw.githubusercontent.com/MasterKia/PersianBlocker/main/PersianBlocker.txt", languages: ["fa-IR"]),
        list("regional-is", "Adblock listi fyrir íslenskar vefsíður", .regional, "https://raw.githubusercontent.com/brave/adblock-lists/master/custom/is.txt", languages: ["is"]),
        list("regional-he", "EasyList Hebrew", .regional, "https://raw.githubusercontent.com/easylist/EasyListHebrew/master/EasyListHebrew.txt", languages: ["he"]),
        list("regional-it", "EasyList Italy", .regional, "https://easylist-downloads.adblockplus.org/easylistitaly.txt", languages: ["it"]),
        list("regional-ja", "AdGuard Japanese", .regional, "https://filters.adtidy.org/extension/safari/filters/7.txt", languages: ["ja"]),
        list("regional-ko", "Fanboy's Korean", .regional, "https://www.fanboy.co.nz/fanboy-korean.txt", languages: ["ko-KR"]),
        list("regional-lt", "EasyList Lithuania", .regional, "https://raw.githubusercontent.com/EasyList-Lithuania/easylist_lithuania/master/easylistlithuania.txt", languages: ["lt"]),
        list("regional-lv", "Latvian List", .regional, "https://raw.githubusercontent.com/Latvian-List/adblock-latvian/master/lists/latvian-list.txt", languages: ["lv"]),
        list("regional-mk", "Macedonian adBlock Filters", .regional, "https://raw.githubusercontent.com/DeepSpaceHarbor/Macedonian-adBlock-Filters/master/Filters", languages: ["mk"]),
        list("regional-nl", "EasyList Dutch", .regional, "https://easylist-downloads.adblockplus.org/easylistdutch.txt", languages: ["nl"]),
        list("regional-no", "Dandelion Sprout's Nordic filters", .regional, "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/NorwegianList.txt", languages: ["no", "nn-NO", "nb-NO", "da", "is"]),
        list("regional-pl", "Polish Adblock Filters", .regional, "https://raw.githubusercontent.com/MajkiIT/polish-ads-filter/master/polish-adblock-filters/adblock.txt", languages: ["pl"]),
        list("regional-ro", "ROad-Block Light", .regional, "https://raw.githubusercontent.com/tcptomato/ROad-Block/master/road-block-filters-light.txt", languages: ["ro"]),
        list("regional-ru", "RU AdList", .regional, "https://raw.githubusercontent.com/dimisa-RUAdList/RUAdListCDN/refs/heads/main/lists/ruadlist.ubo.min.txt", languages: ["ru", "uk", "uz-UZ", "kk-KZ"]),
        list("regional-es", "EasyList Spanish", .regional, "https://easylist-downloads.adblockplus.org/easylistspanish.txt", languages: ["es", "gn-AR"]),
        list("regional-es-pt", "AdGuard Spanish/Portuguese", .regional, "https://filters.adtidy.org/extension/safari/filters/9.txt", languages: ["es", "pt"]),
        list("regional-sl", "Slovenian List", .regional, "https://raw.githubusercontent.com/betterwebleon/slovenian-list/master/filters.txt", languages: ["sl"]),
        list("regional-sv", "Frellwit's Swedish Filter", .regional, "https://raw.githubusercontent.com/lassekongo83/Frellwits-filter-lists/master/Frellwits-Swedish-Filter.txt", languages: ["sv"]),
        list("regional-th", "EasyList Thailand", .regional, "https://raw.githubusercontent.com/easylist-thailand/easylist-thailand/master/subscription/easylist-thailand.txt", languages: ["th"]),
        list("regional-tr", "AdGuard Turkish", .regional, "https://filters.adtidy.org/extension/safari/filters/13.txt", languages: ["tr"]),
        list("regional-vi", "ABPVN List", .regional, "https://raw.githubusercontent.com/abpvn/abpvn/master/filter/abpvn_ublock.txt", languages: ["vi"]),
    ]

    public static func list(id: String) -> FilterList? {
        all.first { $0.id == id }
    }

    public static func lists(in category: FilterListCategory) -> [FilterList] {
        all.filter { $0.category == category }
    }

    /// Lists that are on for a new install: the defaults, plus regional lists matching
    /// one of `preferredLanguages` (for example `["de-AT", "en-US"]`).
    public static func defaultEnabledIDs(preferredLanguages: [String]) -> Set<String> {
        var ids = Set(all.filter(\.isEnabledByDefault).map(\.id))
        for list in all where list.category == .regional {
            if list.languages.contains(where: { matches(listLanguage: $0, preferredLanguages: preferredLanguages) }) {
                ids.insert(list.id)
            }
        }
        return ids
    }

    /// A list language without a region ("de") matches any region of that language.
    /// A list language with a region ("en-IN") needs the same language and region.
    static func matches(listLanguage: String, preferredLanguages: [String]) -> Bool {
        let wanted = Locale.Language(identifier: listLanguage)
        guard let wantedCode = wanted.languageCode else { return false }
        return preferredLanguages.contains { preferred in
            let language = Locale.Language(identifier: preferred)
            guard language.languageCode == wantedCode else { return false }
            guard let wantedRegion = wanted.region else { return true }
            return language.region == wantedRegion
        }
    }

    private static func list(
        _ id: String,
        _ name: String,
        _ category: FilterListCategory,
        _ urlString: String,
        isEnabledByDefault: Bool = false,
        languages: [String] = []
    ) -> FilterList {
        guard let url = URL(string: urlString) else {
            preconditionFailure("Invalid catalog URL for \(id)")
        }
        return FilterList(
            id: id,
            name: name,
            category: category,
            url: url,
            isEnabledByDefault: isEnabledByDefault,
            languages: languages
        )
    }
}
