import Foundation
import Security

struct T3StoredToken: Codable, Equatable, Sendable {
    let token: String
    let issuedAt: Date
}

struct T3TokenStore: Sendable {
    static let service = "dev.nubrix.t3"
    static let account = "orchestration-read"

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: Self.account,
        ]
    }

    func read() -> T3StoredToken? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        guard let stored = try? JSONDecoder().decode(T3StoredToken.self, from: data),
              T3TokenIssuer.validated(stored.token) == stored.token
        else { return nil }
        return stored
    }

    func save(_ stored: T3StoredToken) -> Bool {
        guard let data = try? JSONEncoder().encode(stored) else { return false }
        let update = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return true }
        guard update == errSecItemNotFound else { return false }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    func delete() {
        SecItemDelete(query as CFDictionary)
    }
}

enum T3TokenIssuer {
    static let maxReplyBytes = 16 * 1024
    static let lifetime: TimeInterval = 30 * 24 * 60 * 60
    static let renewalWindow: TimeInterval = 24 * 60 * 60

    static func isNearExpiry(issuedAt: Date, now: Date) -> Bool {
        now.timeIntervalSince(issuedAt) >= lifetime - renewalWindow
    }

    enum Failure: String, Error, Equatable {
        case cliMissing
        case timedOut
        case malformed
        case launch
        case helperUnavailable

        var message: String {
            switch self {
            case .cliMissing: return "T3 Code CLI not found at ~/.t3/bin/t3"
            case .timedOut: return "T3 Code did not issue a token in time."
            case .malformed: return "T3 Code could not issue a token."
            case .launch: return "Could not run the T3 Code CLI."
            case .helperUnavailable: return "The Nubrix helper is not available."
            }
        }
    }

    private struct Reply: Decodable {
        var token: String?
        var error: String?
    }

    static func issue() async -> Result<String, Failure> {
        await XPCHelperClient.shared.issueT3Token()
    }

    static func decode(_ data: Data) -> Result<String, Failure> {
        guard data.count <= maxReplyBytes, let reply = try? JSONDecoder().decode(Reply.self, from: data) else {
            return .failure(.malformed)
        }
        if let error = reply.error { return .failure(Failure(rawValue: error) ?? .malformed) }
        guard let token = reply.token.flatMap(validated) else { return .failure(.malformed) }
        return .success(token)
    }

    static func validated(_ output: String) -> String? {
        let token = output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (20...4096).contains(token.count),
              !token.unicodeScalars.contains(where: { CharacterSet.whitespacesAndNewlines.contains($0) })
        else { return nil }
        return token
    }
}
