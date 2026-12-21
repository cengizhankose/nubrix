import Defaults
import XCTest
@testable import Nubrix

@MainActor
final class AgentSessionStoreT3Tests: XCTestCase {
    private var savedClaude = false
    private var savedT3 = false
    private var ledgerURL: URL!
    private var store: AgentSessionStore!

    override func setUp() async throws {
        savedClaude = Defaults[.claudeEnabled]
        savedT3 = Defaults[.t3Enabled]
        Defaults[.claudeEnabled] = true
        Defaults[.t3Enabled] = true
        ledgerURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("nubrix-test-ledger-\(UUID().uuidString).json")
        store = AgentSessionStore(ledgerURL: ledgerURL, processProbe: AgentProcessProbe { _ in .unknown })
    }

    override func tearDown() async throws {
        store.syncT3([])
        store.deactivate()
        store = nil
        Defaults[.claudeEnabled] = savedClaude
        Defaults[.t3Enabled] = savedT3
        try? FileManager.default.removeItem(at: ledgerURL)
    }

    private func thread(_ id: String, _ state: AgentSessionState, updatedAt: Date) -> AgentSession {
        AgentSession(id: "t3:" + id, cwd: "/tmp/\(id)", state: state, startedAt: updatedAt, updatedAt: updatedAt,
                     origin: .t3(T3ThreadRef(threadID: id, environmentID: "env", provider: "omp")), title: "Thread \(id)")
    }

    func testSyncT3ReplacesOnlyT3RowsAndKeepsRemovedRowsHidden() {
        let json = #"{"hook_event_name":"UserPromptSubmit","session_id":"claude-1","cwd":"/tmp/vlogkit"}"#
        store.apply(AgentHookEvent(json: Data(json.utf8))!)
        let t0 = Date(timeIntervalSince1970: 1000)

        store.syncT3([thread("a", .working, updatedAt: t0), thread("b", .done, updatedAt: t0)])
        XCTAssertEqual(Set(store.sessions.map(\.id)), ["claude-1", "t3:a", "t3:b"])
        XCTAssertEqual(store.session("t3:a")?.project, "Thread a")

        store.syncT3([thread("b", .failed, updatedAt: t0)])
        XCTAssertEqual(Set(store.sessions.map(\.id)), ["claude-1", "t3:b"])
        XCTAssertEqual(store.session("t3:b")?.state, .failed)

        store.remove("t3:b")
        store.syncT3([thread("b", .failed, updatedAt: t0)])
        XCTAssertNil(store.session("t3:b"), "removed row stays hidden while unchanged")
        let t1 = t0.addingTimeInterval(5)
        store.syncT3([thread("b", .working, updatedAt: t1)])
        XCTAssertEqual(store.session("t3:b")?.state, .working, "row returns once updatedAt changes")

        store.syncT3([])
        XCTAssertEqual(store.sessions.map(\.id), ["claude-1"])
        XCTAssertFalse(store.sessions.contains(where: \.isT3))
    }

    func testThreadsPastTheRowCapKeepTheirStateAndDoNotRaiseStaleAlerts() {
        let base = Date(timeIntervalSince1970: 1000)
        let done = (0..<13).map { thread("d\($0)", .done, updatedAt: base.addingTimeInterval(Double($0))) }
        store.syncT3(done)
        XCTAssertEqual(store.sessions.filter(\.isT3).count, T3ThreadMapper.maxRows)

        let working = thread("W", .working, updatedAt: base.addingTimeInterval(100))
        store.syncT3(done + [working])
        let shown = Set(store.sessions.filter(\.isT3).map(\.id))
        XCTAssertEqual(shown.count, T3ThreadMapper.maxRows)
        XCTAssertTrue(shown.contains("t3:W"))
        XCTAssertFalse(shown.contains("t3:d0"))

        store.syncT3(done + [thread("W", .done, updatedAt: base.addingTimeInterval(200))])
        XCTAssertEqual(store.banner?.sessionID, "t3:W")
        store.dismissBanner()

        store.syncT3(done)
        let afterArchive = Set(store.sessions.filter(\.isT3).map(\.id))
        XCTAssertTrue(afterArchive.contains("t3:d1"))
        XCTAssertFalse(afterArchive.contains("t3:W"))
        XCTAssertNil(store.banner)
    }
}
