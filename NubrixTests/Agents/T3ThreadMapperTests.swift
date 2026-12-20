import XCTest
@testable import Nubrix

final class T3ThreadMapperTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_797_768_000) // 2026-12-20T12:00:00Z
    private let environmentID = "env-1"

    private let fixture = """
    {
      "schemaVersion": 2,
      "snapshotSequence": 7,
      "unknownTopLevel": {"ignored": true},
      "projects": [
        {"id": "p1", "title": "nubrix", "workspaceRoot": "/Users/me/nubrix", "faviconPath": null},
        {"id": "p2", "title": null, "workspaceRoot": "/Users/me/plain"}
      ],
      "threads": [
        {"id": "blocking", "projectId": "p1", "title": "Fix login", "providerInstanceId": "omp",
         "modelSelection": {"instanceId": "omp", "model": "anthropic/claude-opus"}, "branch": "feat/login",
         "status": "running", "pendingRuntimeRequest": {"id": "r1", "kind": "command", "createdAt": "2026-12-20T11:59:00.000Z"},
         "createdAt": "2026-12-20T11:00:00.000Z", "updatedAt": "2026-12-20T11:59:30.250Z", "someNewField": [1, 2]},
        {"id": "nonblocking", "projectId": "p1", "title": "Write tests", "status": "completed",
         "pendingRuntimeRequest": {"id": "r2", "kind": "user_input", "blocking": false},
         "latestVisibleMessage": {"id": "m1", "role": "assistant", "text": "\\n   All tests pass\\nSecond line", "updatedAt": "2026-12-20T11:00:00Z"},
         "createdAt": "2026-12-20T10:00:00Z", "updatedAt": "2026-12-20T11:00:00Z"},
        {"id": "settled-done", "projectId": "p1", "status": "completed", "settledAt": "2026-12-20T11:30:00.000Z",
         "updatedAt": "2026-12-20T11:30:00.000Z"},
        {"id": "settled-running", "projectId": "p2", "title": "Long job", "status": "running", "blockedOnThreadWait": true,
         "worktreePath": "/Users/me/plain-wt", "settledAt": "2026-12-20T11:30:00.000Z", "updatedAt": "2026-12-20T11:40:00.000Z"},
        {"id": "subagent", "projectId": "p1", "status": "running", "updatedAt": "2026-12-20T11:50:00.000Z",
         "lineage": {"parentThreadId": "blocking", "relationshipToParent": "subagent", "rootThreadId": "blocking"}},
        {"id": "side-chat", "projectId": "p1", "status": "running", "updatedAt": "2026-12-20T11:50:00.000Z",
         "lineage": {"parentThreadId": "blocking", "relationshipToParent": "fork", "sideChat": true}},
        {"id": "snoozed", "projectId": "p1", "status": "waiting", "snoozedUntil": "2026-12-20T15:00:00.000Z",
         "updatedAt": "2026-12-20T11:50:00.000Z"},
        {"id": "old-done", "projectId": "p1", "status": "completed", "updatedAt": "2026-12-19T23:00:00.000Z"},
        {"id": "mystery", "status": "hibernating", "title": "Odd one", "updatedAt": "2026-12-20T09:00:00.000Z"},
        {"id": "broken", "projectId": "p1", "status": "failed", "lastError": "Provider crashed\\nstack trace",
         "hasActionableProposedPlan": "not-a-bool", "updatedAt": "2026-12-20T08:00:00.000Z"},
        {"id": 42, "status": "running"},
        "not even an object",
        {"title": "no id or status"}
      ]
    }
    """

    private func rows() throws -> [AgentSession] {
        let snapshot = try JSONDecoder().decode(T3ShellSnapshot.self, from: Data(fixture.utf8))
        return T3ThreadMapper.sessions(from: snapshot, environmentID: environmentID, now: now)
    }

    private func row(_ threadID: String, in rows: [AgentSession]) -> AgentSession? {
        rows.first { $0.id == "t3:" + threadID }
    }

    func testMalformedEntriesDoNotDropTheOthers() throws {
        let snapshot = try JSONDecoder().decode(T3ShellSnapshot.self, from: Data(fixture.utf8))
        XCTAssertEqual(snapshot.threads.map(\.id), [
            "blocking", "nonblocking", "settled-done", "settled-running", "subagent", "side-chat",
            "snoozed", "old-done", "mystery", "broken",
        ])
        XCTAssertEqual(snapshot.projects.count, 2)
    }

    func testVisibleRowsAndOrder() throws {
        XCTAssertEqual(try rows().map(\.id), [
            "t3:blocking", "t3:settled-running", "t3:broken", "t3:nonblocking", "t3:mystery",
        ])
    }

    func testBlockingRequestNeedsAttentionWithFormattedRow() throws {
        let session = try XCTUnwrap(row("blocking", in: rows()))
        XCTAssertEqual(session.state, .needsAttention)
        XCTAssertEqual(session.title, "Fix login")
        XCTAssertEqual(session.detail, "nubrix · Wants to run a command")
        XCTAssertEqual(session.cwd, "/Users/me/nubrix")
        XCTAssertEqual(session.branch, "feat/login")
        XCTAssertEqual(session.modelName, "anthropic/claude-opus")
        XCTAssertEqual(session.startedAt, T3ThreadMapper.date("2026-12-20T11:00:00Z"))
        XCTAssertEqual(session.updatedAt.timeIntervalSince1970, now.timeIntervalSince1970 - 29.75, accuracy: 0.001)
        XCTAssertEqual(session.origin, .t3(T3ThreadRef(threadID: "blocking", environmentID: environmentID, provider: "omp")))
    }

    func testNonBlockingRequestDoesNotNeedAttention() throws {
        let session = try XCTUnwrap(row("nonblocking", in: rows()))
        XCTAssertEqual(session.state, .done)
        XCTAssertEqual(session.detail, "nubrix · All tests pass")
    }

    func testSettledThreadsOnlyShownWhileActive() throws {
        let rows = try rows()
        XCTAssertNil(row("settled-done", in: rows))
        let running = try XCTUnwrap(row("settled-running", in: rows))
        XCTAssertEqual(running.state, .working)
        XCTAssertEqual(running.detail, "Waiting on other threads")
        XCTAssertEqual(running.cwd, "/Users/me/plain-wt")
    }

    func testHiddenThreads() throws {
        let rows = try rows()
        XCTAssertNil(row("subagent", in: rows))
        XCTAssertNil(row("side-chat", in: rows))
        XCTAssertNil(row("snoozed", in: rows))
        XCTAssertNil(row("old-done", in: rows))
    }

    func testUnknownStatusIsIdleAndFailureShowsError() throws {
        let rows = try rows()
        let mystery = try XCTUnwrap(row("mystery", in: rows))
        XCTAssertEqual(mystery.state, .idle)
        XCTAssertEqual(mystery.title, "Odd one")
        XCTAssertNil(mystery.detail)
        XCTAssertEqual(mystery.cwd, "")
        let broken = try XCTUnwrap(row("broken", in: rows))
        XCTAssertEqual(broken.state, .failed)
        XCTAssertEqual(broken.detail, "nubrix · Provider crashed")
        XCTAssertNil(broken.title)
    }

    func testRowsAreCapped() throws {
        let threads = (0..<20).map { "{\"id\": \"t\($0)\", \"status\": \"running\", \"updatedAt\": \"2026-12-20T11:00:00Z\"}" }
        let json = "{\"threads\": [\(threads.joined(separator: ","))]}"
        let snapshot = try JSONDecoder().decode(T3ShellSnapshot.self, from: Data(json.utf8))
        XCTAssertEqual(T3ThreadMapper.sessions(from: snapshot, environmentID: environmentID, now: now).count, T3ThreadMapper.maxRows)
    }

    func testAppURL() {
        XCTAssertEqual(T3ThreadRef(threadID: "abc-1", environmentID: "env-1", provider: "omp").appURL?.absoluteString,
                       "t3code://threads/env-1/abc-1")
        XCTAssertNil(T3ThreadRef(threadID: "a/b", environmentID: "env-1", provider: "omp").appURL)
    }
}
