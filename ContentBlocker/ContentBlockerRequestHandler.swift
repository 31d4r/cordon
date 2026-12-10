import CordonCore
import Foundation
import UniformTypeIdentifiers

/// Serves one bucket's compiled rules to Safari. The same source file is built into every
/// blocker target; the `CordonBucket` Info.plist key (from the `CORDON_BUCKET` build
/// setting) says which bucket this extension is.
final class ContentBlockerRequestHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let item = NSExtensionItem()
        item.attachments = [Self.ruleListAttachment()]
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }

    private static func ruleListAttachment() -> NSItemProvider {
        if let rawBucket = Bundle.main.object(forInfoDictionaryKey: "CordonBucket") as? String,
           let bucket = BlockerBucket(rawValue: rawBucket),
           let directories = CordonDirectories.appGroup(),
           let url = BlockerStore(directories: directories).activeRuleListURL(for: bucket),
           let provider = NSItemProvider(contentsOf: url) {
            return provider
        }
        // No shared container or nothing compiled yet: serve a rule that never matches.
        return NSItemProvider(item: BlockerStore.placeholderData as NSData, typeIdentifier: UTType.json.identifier)
    }
}
