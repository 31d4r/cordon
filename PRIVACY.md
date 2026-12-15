# Privacy Policy for Cordon

Effective date: 15 December 2026

This privacy policy explains how the Cordon app for iOS and macOS handles information. Cordon is a free, open-source Safari content blocker.

## Who is responsible

Cordon is developed by Ing. Eldar Tutnjić BSc, Klagenfurt, Austria.

- Contact: [cordon@eldartutnjic.com](mailto:cordon@eldartutnjic.com)

## Summary

- Cordon does not collect personal data.
- Cordon has no analytics, no crash reporting and no tracking.
- Cordon has no accounts and no sign-in.
- Cordon never sees the websites you visit or what you do on them.
- Your settings, custom rules and allowlist stay on your device.
- The only network requests Cordon makes are downloads of public filter lists and, if you choose to use them, purchases handled by Apple.

## How content blocking works

Cordon turns public filter lists into rules for Safari's content blockers. Safari applies these rules on your device when a page loads. The content blocker extensions only hand the saved rules to Safari. They do not make network requests and, by design, they cannot see your browsing. No browsing data leaves your device through Cordon.

## Filter list downloads

To keep blocking up to date, Cordon downloads public filter lists over HTTPS from the servers of the list providers. Like any web request, a download sends your IP address to the server that hosts the list, and that server may log it under its own privacy policy. The request contains only the address of the list file and standard download headers, such as the ones used to check whether a list has changed. It contains no information about you or the sites you visit.

The lists come from these hosts:

- easylist.to (EasyList, EasyPrivacy, Fanboy's lists, EasyList Germany)
- easylist-downloads.adblockplus.org (regional lists)
- filters.adtidy.org (AdGuard lists)
- someonewhocares.org (Dan Pollock's hosts file)
- pgl.yoyo.org (Peter Lowe's list)
- secure.fanboy.co.nz and www.fanboy.co.nz (Fanboy's lists)
- malware-filter.gitlab.io (phishing and malicious URL lists)
- raw.githubusercontent.com (GitHub, hosting several regional and other lists)
- Regional list hosts: adblock.ee, stanev.org, www.void.gr and filters.hufilter.hu

Cordon downloads only the lists you have turned on. On a new install, the default lists are on, plus regional lists that match your device languages.

Updates happen when you open Cordon and the lists are more than about a day old, when you update manually, once an hour while Cordon is running on macOS, and on iOS through the system's background app refresh, if it is allowed. Automatic updates can be turned off in Settings. On the first launch, Cordon downloads the lists once.

## What is stored on your device

Cordon stores its data locally, in a shared storage area on your device that only Cordon and its Safari extensions use:

- Your settings: which filter lists are on and whether automatic updates are on
- Your custom rules
- Your allowlist of websites
- The downloaded filter lists and the compiled rules that Safari uses
- A report of the last update, such as its time and the number of rules
- Whether blocking is paused

Your language choice, if you pick one in Cordon, is stored in the app's own settings on your device.

None of this is sent to the developer. Deleting the app removes this data.

## In-app purchases

Cordon offers optional tips and an optional Supporter purchase. All purchases are processed by Apple through the App Store. Cordon never sees your payment details. The app only receives the result of a purchase from Apple, for example whether the Supporter purchase is owned, so it can show the thank-you line in Settings. Apple's handling of purchase data is described in Apple's privacy policy.

## No third parties, analytics or tracking

Cordon contains no third-party SDKs, no advertising SDKs and no analytics or crash reporting tools. It does not track you across apps or websites.

## Children

Cordon does not collect personal data from anyone, including children.

## Your rights

Under the General Data Protection Regulation (GDPR), you have the right to access, correct, delete or restrict the processing of your personal data, the right to data portability and the right to object to processing. Because Cordon does not collect or send personal data to the developer, the developer holds no personal data about you that could be accessed or deleted. The data stored on your device is under your control and is removed when you delete the app.

If you have questions, contact [cordon@eldartutnjic.com](mailto:cordon@eldartutnjic.com). You also have the right to lodge a complaint with a supervisory authority. In Austria, this is the Datenschutzbehörde: [https://www.dsb.gv.at](https://www.dsb.gv.at).

## Changes to this policy

If this policy changes, the new version will be published in the Cordon repository on GitHub with an updated effective date.
