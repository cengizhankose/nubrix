import Defaults
import Foundation

extension Defaults.Keys {
    static let claudeEnabled = Key<Bool>("claudeEnabled", default: false)
    static let claudeOpenSession = Key<Bool>("claudeOpenSession", default: true)
    static let t3Enabled = Key<Bool>("t3Enabled", default: false)
    static let t3OpenThread = Key<Bool>("t3OpenThread", default: true)
    static let mediaControlEnabled = Key<Bool>("mediaControlEnabled", default: true)
}
