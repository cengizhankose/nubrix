import Darwin
import Foundation

struct T3ServerReply: Codable, Equatable {
    var running: Bool
    var port: Int?
    var environmentID: String?

    func encoded() -> Data {
        (try? JSONEncoder().encode(self)) ?? Data(#"{"running":false}"#.utf8)
    }
}

struct T3TokenReply: Codable, Equatable {
    var token: String?
    var error: String?

    static func failure(_ error: String) -> T3TokenReply {
        T3TokenReply(token: nil, error: error)
    }

    func encoded() -> Data {
        (try? JSONEncoder().encode(self)) ?? Data(#"{"error":"malformed"}"#.utf8)
    }
}

/// Reads T3 Code's runtime files and issues its read-only token for the sandboxed app.
/// The token is never logged.
enum T3Probe {
    static let tokenArguments = ["auth", "session", "issue", "--scope", "orchestration:read", "--ttl", "30d",
                                 "--label", "Nubrix", "--token-only"]
    static let tokenTimeout: TimeInterval = 20
    static let tokenCap = 8192

    private struct Runtime: Decodable {
        let pid: Int32
        let port: Int
    }

    static func server() -> T3ServerReply {
        let stopped = T3ServerReply(running: false)
        guard let home = ClaudeExecutableLocator.realHome() else { return stopped }
        let userdata = URL(fileURLWithPath: home, isDirectory: true).appendingPathComponent(".t3/userdata", isDirectory: true)
        guard let data = try? Data(contentsOf: userdata.appendingPathComponent("server-runtime.json")),
              data.count <= 65_536,
              let runtime = try? JSONDecoder().decode(Runtime.self, from: data),
              runtime.pid > 0, (1...65_535).contains(runtime.port),
              kill(runtime.pid, 0) == 0 || errno == EPERM,
              let raw = try? String(contentsOf: userdata.appendingPathComponent("environment-id"), encoding: .utf8)
        else { return stopped }
        let environmentID = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !environmentID.isEmpty, environmentID.count <= 128 else { return stopped }
        return T3ServerReply(running: true, port: runtime.port, environmentID: environmentID)
    }

    static func issueToken() -> T3TokenReply {
        guard let home = ClaudeExecutableLocator.realHome() else { return .failure("cliMissing") }
        let cli = home + "/.t3/bin/t3"
        guard FileManager.default.isReadableFile(atPath: cli) else { return .failure("cliMissing") }
        let environment = [
            "HOME": home,
            "USER": NSUserName(),
            "LOGNAME": NSUserName(),
            "PATH": ClaudePlanUsageProbe.searchPath,
            "LANG": "en_US.UTF-8"
        ]
        let run = ClaudePlanUsageProbe.execute(executable: URL(fileURLWithPath: "/bin/sh"), arguments: [cli] + tokenArguments,
                                               environment: environment, directory: URL(fileURLWithPath: home, isDirectory: true),
                                               timeout: tokenTimeout, cap: tokenCap)
        guard run.launched else { return .failure("launch") }
        if run.timedOut { return .failure("timedOut") }
        guard !run.overflowed, let text = String(data: run.data, encoding: .utf8), let token = validated(text) else {
            return .failure("malformed")
        }
        return T3TokenReply(token: token, error: nil)
    }

    /// One trimmed line, 20…4096 characters, no whitespace.
    static func validated(_ output: String) -> String? {
        let token = output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (20...4096).contains(token.count),
              !token.unicodeScalars.contains(where: { CharacterSet.whitespacesAndNewlines.contains($0) })
        else { return nil }
        return token
    }
}
