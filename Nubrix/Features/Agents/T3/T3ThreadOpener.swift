import AppKit
import Defaults

enum T3ThreadOpener {
    static let bundleID = "com.t3tools.t3code"

    static var isAllowed: Bool {
        Defaults[.t3Enabled] && Defaults[.t3OpenThread]
    }

    /// Opens the thread in the T3 Code desktop app. The link is always handed to T3 itself,
    /// never to the default browser; without a link the app is only brought to the front.
    @MainActor
    static func open(_ ref: T3ThreadRef) {
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        guard let url = ref.appURL else {
            AgentAppActivator.activate(bundleID: bundleID)
            return
        }
        NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())
    }
}
