import Foundation

struct T3ThreadRef: Equatable, Hashable {
    let threadID: String
    let environmentID: String
    let provider: String

    /// `t3code://threads/<environmentId>/<threadId>`; the T3 Code desktop app routes it to the thread.
    var appURL: URL? {
        guard Self.isURLSafe(threadID), Self.isURLSafe(environmentID) else { return nil }
        return URL(string: "t3code://threads/\(environmentID)/\(threadID)")
    }

    private static func isURLSafe(_ value: String) -> Bool {
        !value.isEmpty && value.unicodeScalars.allSatisfy {
            ("a"..."z").contains($0) || ("A"..."Z").contains($0) || ("0"..."9").contains($0)
                || $0 == "." || $0 == "_" || $0 == ":" || $0 == "-"
        }
    }
}

enum T3ConnectionStatus: Equatable {
    case off
    case notRunning
    case connecting
    case connected(threads: Int)
    case authFailed(String)
    case failed(String)
}

/// `GET /api/orchestration/shell`. Unknown keys are ignored, every field except a thread's
/// `id`/`status` is optional, and malformed list entries are dropped one by one.
struct T3ShellSnapshot: Decodable {
    let threads: [T3Thread]
    let projects: [T3Project]

    private enum CodingKeys: String, CodingKey { case threads, projects }

    init(threads: [T3Thread] = [], projects: [T3Project] = []) {
        self.threads = threads
        self.projects = projects
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        threads = (container.lenient([T3Lossy<T3Thread>].self, .threads) ?? []).compactMap(\.value)
        projects = (container.lenient([T3Lossy<T3Project>].self, .projects) ?? []).compactMap(\.value)
    }
}

struct T3Project: Decodable {
    let id: String
    let title: String?
    let workspaceRoot: String?

    private enum CodingKeys: String, CodingKey { case id, title, workspaceRoot }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = container.lenient(String.self, .title)
        workspaceRoot = container.lenient(String.self, .workspaceRoot)
    }
}

struct T3Thread: Decodable {
    let id: String
    let status: String
    let projectId: String?
    let title: String?
    let providerInstanceId: String?
    let modelSelection: T3ModelSelection?
    let branch: String?
    let worktreePath: String?
    let pendingRuntimeRequest: T3RuntimeRequest?
    let hasActionableProposedPlan: Bool?
    let blockedOnThreadWait: Bool?
    let lastError: String?
    let latestVisibleMessage: T3VisibleMessage?
    let lineage: T3Lineage?
    let archivedAt: String?
    let deletedAt: String?
    let settledAt: String?
    let snoozedUntil: String?
    let createdAt: String?
    let updatedAt: String?

    private enum CodingKeys: String, CodingKey {
        case id, status, projectId, title, providerInstanceId, modelSelection, branch, worktreePath,
             pendingRuntimeRequest, hasActionableProposedPlan, blockedOnThreadWait, lastError,
             latestVisibleMessage, lineage, archivedAt, deletedAt, settledAt, snoozedUntil, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        status = try container.decode(String.self, forKey: .status)
        projectId = container.lenient(String.self, .projectId)
        title = container.lenient(String.self, .title)
        providerInstanceId = container.lenient(String.self, .providerInstanceId)
        modelSelection = container.lenient(T3ModelSelection.self, .modelSelection)
        branch = container.lenient(String.self, .branch)
        worktreePath = container.lenient(String.self, .worktreePath)
        pendingRuntimeRequest = container.lenient(T3RuntimeRequest.self, .pendingRuntimeRequest)
        hasActionableProposedPlan = container.lenient(Bool.self, .hasActionableProposedPlan)
        blockedOnThreadWait = container.lenient(Bool.self, .blockedOnThreadWait)
        lastError = container.lenient(String.self, .lastError)
        latestVisibleMessage = container.lenient(T3VisibleMessage.self, .latestVisibleMessage)
        lineage = container.lenient(T3Lineage.self, .lineage)
        archivedAt = container.lenient(String.self, .archivedAt)
        deletedAt = container.lenient(String.self, .deletedAt)
        settledAt = container.lenient(String.self, .settledAt)
        snoozedUntil = container.lenient(String.self, .snoozedUntil)
        createdAt = container.lenient(String.self, .createdAt)
        updatedAt = container.lenient(String.self, .updatedAt)
    }
}

struct T3ModelSelection: Decodable {
    let instanceId: String?
    let model: String?
}

struct T3RuntimeRequest: Decodable {
    let kind: String?
    /// Absent means blocking.
    let blocking: Bool?
}

struct T3VisibleMessage: Decodable {
    let text: String?
}

struct T3Lineage: Decodable {
    let relationshipToParent: String?
    let sideChat: Bool?
    let workflowStep: Bool?
}

private struct T3Lossy<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

private extension KeyedDecodingContainer {
    /// Missing, null and mistyped values all read as nil, so one odd field never drops a thread.
    func lenient<T: Decodable>(_ type: T.Type, _ key: Key) -> T? {
        (try? decodeIfPresent(type, forKey: key)) ?? nil
    }
}
