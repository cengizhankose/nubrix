import Foundation

struct T3Server: Equatable, Sendable {
    let baseURL: URL
    let environmentID: String

    static let maxReplyBytes = 16 * 1024

    private struct Reply: Decodable {
        var running: Bool
        var port: Int?
        var environmentID: String?
    }

    enum Lookup: Equatable, Sendable {
        case running(T3Server)
        case notRunning
        case helperUnavailable
    }

    static func locate() async -> Lookup {
        await XPCHelperClient.shared.fetchT3Server()
    }

    static func decode(_ data: Data) -> T3Server? {
        guard data.count <= maxReplyBytes,
              let reply = try? JSONDecoder().decode(Reply.self, from: data),
              reply.running,
              let port = reply.port, (1...65_535).contains(port),
              let environmentID = reply.environmentID?.trimmingCharacters(in: .whitespacesAndNewlines),
              !environmentID.isEmpty, environmentID.count <= 128,
              let url = URL(string: "http://127.0.0.1:\(port)")
        else { return nil }
        return T3Server(baseURL: url, environmentID: environmentID)
    }
}
